import Foundation
import SpatialSCANCore
import MWDATCore
import MWDATCamera

/// Production Meta DAT 1.1.0 controller. Photo payload and metadata are deliberately ignored.
@MainActor
enum MetaDATBootstrap {
    private static var configured = false

    static func configureAtLaunch() -> Bool {
        do { try configureIfNeeded(); return true }
        catch { return false }
    }

    static func configureIfNeeded() throws {
        guard !configured else { return }
        try Wearables.configure()
        configured = true
    }
}

enum MetaDATCallback {
    static func isMetaWearablesAction(_ url: URL) -> Bool {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .contains(where: { $0.name == "metaWearablesAction" }) == true
    }
}

@available(iOS 17.2, *)
@MainActor
final class MetaDATIOBenchAdapter: IOBenchControlling {
    var onUpdate: (@MainActor @Sendable (IOBenchControllerUpdate) -> Void)?

    /// Injection permits a DAT mock in an app-target test; production is acquired only after configure().
    private var wearables: (any WearablesInterface)?
    private let listenerTokens = ListenerTokenBag()
    private let captureCoordinator = CaptureCoordinator()
    private var session: DeviceSession?
    private var camera: Camera?
    private var pendingTicket: CaptureTicket?
    private var latencySession = LatencySessionAccumulator()
    /// A startup waits at most 15 seconds for DAT's existing session-state callback.
    /// `stop()` invalidates this generation before teardown, so late states are ignored.
    private static let sessionStartTimeoutNanoseconds: UInt64 = 15_000_000_000
    private var startupGeneration = StartupGenerationGuard()
    /// Owns registration, app-link, and permission awaits. Cancellation is cooperative:
    /// it stops this controller flow and rejects late results, not DAT internals.
    private var startupTask: Task<Void, Never>?
    private var startupTaskAttempt: StartupAttempt?
    private var pendingStartup: StartupAttempt?
    private var startupTimeoutTask: Task<Void, Never>?

    init(wearables: (any WearablesInterface)? = nil) { self.wearables = wearables }

    func initialize() async {}

    func start() async {
        let attempt = await beginStartupTask()
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.runStart(attempt: attempt)
        }
        startupTask = task
        await task.value
        finishStartupTask(attempt)
    }

    private func runStart(attempt: StartupAttempt) async {
        guard isCurrentStartupTask(attempt) else { return }
        emit(.preparing, .state, .configured)
        do {
            try MetaDATBootstrap.configureIfNeeded()
            guard isCurrentStartupTask(attempt) else { return }
            let activeWearables = wearables ?? Wearables.shared
            wearables = activeWearables
            if activeWearables.registrationState != .registered {
                try await activeWearables.startRegistration()
                guard isCurrentStartupTask(attempt) else { return }
                emit(.registrationRequired, .state, .registrationRequired)
                return
            }
            try await requestPermissionThenStartSession(using: activeWearables, attempt: attempt)
        } catch {
            // Do not serialize localizedDescription: it may contain unbounded/vendor data.
            if isCurrentStartupTask(attempt) { await finishTerminal(.failed, .error, .unknownVendorError) }
        }
    }

    func handleOpenURL(_ url: URL) async {
        guard MetaDATCallback.isMetaWearablesAction(url) else { return }
        let attempt = await beginStartupTask()
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.runHandleOpenURL(url, attempt: attempt)
        }
        startupTask = task
        await task.value
        finishStartupTask(attempt)
    }

    private func runHandleOpenURL(_ url: URL, attempt: StartupAttempt) async {
        guard isCurrentStartupTask(attempt) else { return }
        do {
            guard let activeWearables = wearables else { await finishTerminal(.failed, .error, .unknownVendorError); return }
            guard try await activeWearables.handleUrl(url), activeWearables.registrationState == .registered else {
                guard isCurrentStartupTask(attempt) else { return }
                emit(.registrationRequired, .state, .registrationRequired); return
            }
            try await requestPermissionThenStartSession(using: activeWearables, attempt: attempt)
        } catch {
            if isCurrentStartupTask(attempt) { await finishTerminal(.failed, .error, .unknownVendorError) }
        }
    }

    func requestPhoto(configuration: PhotoCaptureConfiguration) async {
        guard let camera else { await finishTerminal(.failed, .captureRejected, .photoNotReady); return }
        switch await captureCoordinator.beginCapture(observedNanoseconds: now()) {
        case .admitted(let ticket):
            pendingTicket = ticket
            emit(.capturing, .captureRequested, .photoRequested)
            camera.photo.capturePhoto(resolution: Self.datResolution(for: configuration.resolution), quality: Self.datQuality(for: configuration.quality))
        case .rejectedBusy: emit(.capturing, .captureRejected, .photoBusy)
        case .rejectedStopped: await finishTerminal(.failed, .captureRejected, .photoNotReady)
        }
    }

    func stop() async {
        await finishTerminal(.stopped, .state, .sessionStopped)
    }

    /// Official DAT order: configure, complete registration callback, permission, session, then camera.
    private func requestPermissionThenStartSession(using wearables: any WearablesInterface, attempt: StartupAttempt) async throws {
        let permission = try await wearables.checkPermissionStatus(.camera)
        guard isCurrentStartupTask(attempt) else { return }
        let resolvedPermission = permission == .granted ? permission : try await wearables.requestPermission(.camera)
        guard isCurrentStartupTask(attempt) else { return }
        guard resolvedPermission == .granted else { await finishTerminal(.failed, .error, .permissionDenied); return }
        emit(.preparing, .state, .permissionGranted)
        try await createAndStartSession(using: wearables, attempt: attempt)
    }

    private func createAndStartSession(using wearables: any WearablesInterface, attempt: StartupAttempt) async throws {
        guard isCurrentStartupTask(attempt) else { return }
        await tearDownSession()
        guard isCurrentStartupTask(attempt) else { return }
        let selector = AutoDeviceSelector(wearables: wearables)
        let newSession = try wearables.createSession(deviceSelector: selector)
        session = newSession
        pendingStartup = attempt
        installSessionListeners(newSession, attempt: attempt)
        emit(.preparing, .state, .sessionStarting)
        try newSession.start()
        guard isCurrentStartup(attempt, session: newSession) else { return }
        armSessionStartTimeout(for: newSession, attempt: attempt)
    }

    private func tearDownSession() async {
        // Drop controller ownership before asking DAT to stop. A stop can synchronously or
        // asynchronously publish terminal state, which must fail the identity gates below.
        let retiringCamera = camera
        let retiringSession = session
        startupTimeoutTask?.cancel()
        startupTimeoutTask = nil
        pendingStartup = nil
        pendingTicket = nil
        camera = nil
        session = nil
        listenerTokens.clear()
        await captureCoordinator.stop()
        latencySession.stop()
        retiringCamera?.photo.stop(); retiringCamera?.stop(); retiringSession?.stop()
    }

    /// Retires the complete controller-owned run before any terminal update is emitted.
    /// DAT cancellation is cooperative, so queued vendor callbacks are rejected by the
    /// generation and object-identity gates after this returns.
    private func retireRun() async {
        startupGeneration.invalidate()
        startupTask?.cancel()
        startupTask = nil
        startupTaskAttempt = nil
        await tearDownSession()
    }

    /// Every app-terminal update retires controller ownership first. Ownership is cleared before
    /// DAT stop calls, so synchronous or queued callbacks fail the identity gates and cannot emit twice.
    private func finishTerminal(_ status: IOBenchControllerUpdate.Status, _ kind: DiagnosticEvent.Kind, _ code: DiagnosticEvent.DetailCode) async {
        await retireRun()
        emit(status, kind, code)
    }

    private func installSessionListeners(_ session: DeviceSession, attempt: StartupAttempt) {
        session.statePublisher.listen { [weak self] state in
            Task { @MainActor [weak self] in await self?.onSessionState(state, session: session, attempt: attempt) }
        }.store(in: listenerTokens)
        session.errorPublisher.listen { [weak self] _ in
            Task { @MainActor [weak self] in await self?.finishSessionError(session: session, attempt: attempt) }
        }.store(in: listenerTokens)
    }

    private func installPhotoListeners(_ camera: Camera, session: DeviceSession, attempt: StartupAttempt) {
        camera.photo.statePublisher.listen { [weak self] state in
            Task { @MainActor [weak self] in self?.onPhotoState(state, camera: camera, session: session, attempt: attempt) }
        }.store(in: listenerTokens)
        camera.photo.photoDataPublisher.listen { [weak self] _ in
            // The PhotoCaptureData argument (imageData/metadata/timestamp) is never read or retained.
            Task { @MainActor [weak self] in await self?.receivePhoto(camera: camera, session: session, attempt: attempt) }
        }.store(in: listenerTokens)
        camera.photo.errorPublisher.listen { [weak self] error in
            Task { @MainActor [weak self] in await self?.finishError(Self.code(for: error), camera: camera, session: session, attempt: attempt) }
        }.store(in: listenerTokens)
    }

    private func onSessionState(_ state: DeviceSessionState, session: DeviceSession, attempt: StartupAttempt) async {
        switch state {
        case .started:
            guard isCurrentStartup(attempt, session: session) else { return }
            startupTimeoutTask?.cancel()
            startupTimeoutTask = nil
            emit(.preparing, .state, .sessionStarted)
            do {
                guard let newCamera = try session.addCamera(config: StreamConfiguration()) else {
                    await finishSessionError(session: session, attempt: attempt); return
                }
                guard isCurrentStartup(attempt, session: session) else { return }
                camera = newCamera
                installPhotoListeners(newCamera, session: session, attempt: attempt)
                await captureCoordinator.startOrReconnect()
                guard isCurrentStartup(attempt, session: session) else { return }
                latencySession.startSession()
                newCamera.photo.start()
                pendingStartup = nil
                emit(.preparing, .state, .photoStarting)
            } catch { await finishSessionError(session: session, attempt: attempt) }
        case .stopped:
            guard isCurrentSession(attempt, session: session) else { return }
            await finishTerminal(.stopped, .state, .sessionStopped)
        default: break
        }
    }

    private func armSessionStartTimeout(for session: DeviceSession, attempt: StartupAttempt) {
        startupTimeoutTask?.cancel()
        startupTimeoutTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(nanoseconds: Self.sessionStartTimeoutNanoseconds) }
            catch { return }
            guard !Task.isCancelled else { return }
            await self?.finishSessionStartTimeout(session: session, attempt: attempt)
        }
    }

    private func finishSessionStartTimeout(session: DeviceSession, attempt: StartupAttempt) async {
        guard isCurrentStartup(attempt, session: session) else { return }
        await finishTerminal(.failed, .error, .sessionStartTimedOut)
    }

    private func finishSessionError(session: DeviceSession, attempt: StartupAttempt) async {
        guard isCurrentSession(attempt, session: session) else { return }
        await finishTerminal(.failed, .error, .sessionError)
    }

    private func isCurrentStartup(_ attempt: StartupAttempt, session candidate: DeviceSession) -> Bool {
        startupGeneration.isCurrent(attempt) && pendingStartup == attempt && session === candidate
    }

    private func isCurrentSession(_ attempt: StartupAttempt, session candidate: DeviceSession) -> Bool {
        startupGeneration.isCurrent(attempt) && session === candidate
    }
    /// Replacement startup never reuses an existing camera/session while awaiting permission.
    private func beginStartupTask() async -> StartupAttempt {
        await retireRun()
        let attempt = startupGeneration.begin()
        startupTaskAttempt = attempt
        return attempt
    }
    private func finishStartupTask(_ attempt: StartupAttempt) {
        guard startupTaskAttempt == attempt else { return }
        startupTask = nil
        startupTaskAttempt = nil
    }
    private func isCurrentStartupTask(_ attempt: StartupAttempt) -> Bool {
        !Task.isCancelled && startupGeneration.isCurrent(attempt) && startupTaskAttempt == attempt
    }
    /// Rejects callbacks queued by a stopped or replaced camera/session/run.
    private func isCurrentCamera(_ candidate: Camera, session candidateSession: DeviceSession, attempt: StartupAttempt) -> Bool {
        isCurrentSession(attempt, session: candidateSession) && camera === candidate
    }
    private func onPhotoState(_ state: PhotoState, camera: Camera, session: DeviceSession, attempt: StartupAttempt) {
        guard isCurrentCamera(camera, session: session, attempt: attempt) else { return }
        switch state {
        case .started: emit(.ready, .state, .photoStarted)
        // DAT documents this as PhotoState, not DeviceSessionState: retain the app run and use
        // the closed diagnostic code instead of falsely declaring it terminal.
        case .stopped: emit(.preparing, .state, .photoStopped)
        default: break
        }
    }
    private func receivePhoto(camera: Camera, session: DeviceSession, attempt: StartupAttempt) async {
        guard isCurrentCamera(camera, session: session, attempt: attempt) else { return }
        guard let ticket = pendingTicket, let pair = await captureCoordinator.receive(ticket: ticket, observedNanoseconds: now()) else { return }
        guard isCurrentCamera(camera, session: session, attempt: attempt) else { return }
        pendingTicket = nil
        let latency = pair.receiveNanoseconds - pair.captureNanoseconds
        latencySession.append(latency)
        emit(.ready, .captureReceived, .photoReceived, latency: latency)
    }
    private func finishError(_ code: DiagnosticEvent.DetailCode, camera: Camera, session: DeviceSession, attempt: StartupAttempt) async {
        guard isCurrentCamera(camera, session: session, attempt: attempt) else { return }
        pendingTicket = nil
        _ = await captureCoordinator.failPendingCapture()
        emit(.ready, .error, code)
    }
    private func emit(_ status: IOBenchControllerUpdate.Status, _ kind: DiagnosticEvent.Kind, _ code: DiagnosticEvent.DetailCode, latency: UInt64? = nil) {
        let event = DiagnosticEvent(kind: kind, monotonicNanoseconds: now(), latencyNanoseconds: latency, detailCode: code)
        onUpdate?(IOBenchControllerUpdate(status: status, event: event, summary: latencySession.summary))
    }
    private func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
    private static func code(for error: PhotoError) -> DiagnosticEvent.DetailCode {
        switch error {
        case .notReady: .photoNotReady
        case .captureFailure: .photoCaptureFailure
        case .sessionSetupFailed: .photoSessionSetupFailed
        case .busy: .photoBusy
        case .serviceUnavailable: .photoServiceUnavailable
        case .permissionDenied: .photoPermissionDenied
        case .deviceHealthCritical: .photoDeviceHealthCritical
        case .deviceDisconnected: .photoDeviceDisconnected
        @unknown default: .unknownVendorError
        }
    }
    private static func datResolution(for value: BenchPhotoResolution) -> PhotoResolution {
        switch value {
        case .small: return .small
        case .medium: return .medium
        case .large: return .large
        case .full: return .full
        }
    }
    private static func datQuality(for value: BenchPhotoQuality) -> PhotoQuality {
        switch value {
        case .low: return .low
        case .medium: return .medium
        case .high: return .high
        }
    }
}
