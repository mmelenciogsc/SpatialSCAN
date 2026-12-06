import Foundation

/// Pure domain state; it deliberately contains no image, audio, metadata, or vendor object.
public enum BenchPhase: String, Sendable, Equatable { case stopped, ready, capturing, reconnecting }
public struct CaptureTicket: Sendable, Equatable { public let id: UInt64; public let captureNanoseconds: UInt64 }
public struct TimestampPair: Sendable, Equatable { public let captureNanoseconds: UInt64; public let receiveNanoseconds: UInt64 }
public enum CaptureAdmission: Sendable, Equatable { case admitted(CaptureTicket), rejectedBusy, rejectedStopped }

/// Monotonic run identity for an asynchronous startup attempt. Calling `invalidate()`
/// makes every previously returned attempt stale, so a late callback cannot revive a
/// stopped or replaced run. This is pure domain state and intentionally knows nothing
/// about DAT sessions or their payloads.
public struct StartupAttempt: Sendable, Equatable { public let generation: UInt64 }
public struct StartupGenerationGuard: Sendable {
    private var generation: UInt64 = 0
    public init() {}
    @discardableResult public mutating func begin() -> StartupAttempt {
        generation = MonotonicCounter.increment(generation)
        return StartupAttempt(generation: generation)
    }
    public mutating func invalidate() { generation = MonotonicCounter.increment(generation) }
    public func isCurrent(_ attempt: StartupAttempt) -> Bool { attempt.generation == generation }
}

/// Sole owner of the one-photo-at-a-time rule and per-session timestamps.
public actor CaptureCoordinator {
    private var phase: BenchPhase = .stopped
    private var inFlight: CaptureTicket?
    private var nextID: UInt64 = 1
    private var lastCapture: UInt64 = 0
    private var lastReceive: UInt64 = 0
    private var sessionEpoch: UInt64 = 0
    public init() {}
    public func startOrReconnect() { sessionEpoch = MonotonicCounter.increment(sessionEpoch); phase = .ready; inFlight = nil; lastCapture = 0; lastReceive = 0 }
    public func stop() { phase = .stopped; inFlight = nil; lastCapture = 0; lastReceive = 0 }
    public func beginCapture(observedNanoseconds: UInt64) -> CaptureAdmission {
        guard phase != .stopped else { return .rejectedStopped }
        guard inFlight == nil else { return .rejectedBusy }
        let ticket = CaptureTicket(id: nextID, captureNanoseconds: normalize(observedNanoseconds, after: lastCapture))
        nextID = MonotonicCounter.increment(nextID); lastCapture = ticket.captureNanoseconds; inFlight = ticket; phase = .capturing
        return .admitted(ticket)
    }
    public func receive(ticket: CaptureTicket, observedNanoseconds: UInt64) -> TimestampPair? {
        guard inFlight == ticket else { return nil }
        let receive = normalize(max(observedNanoseconds, ticket.captureNanoseconds), after: lastReceive)
        lastReceive = receive; inFlight = nil; phase = .ready
        return TimestampPair(captureNanoseconds: ticket.captureNanoseconds, receiveNanoseconds: receive)
    }
    /// Ends the pending request after a vendor error without retaining vendor payloads.
    @discardableResult public func failPendingCapture() -> Bool {
        guard inFlight != nil else { return false }
        inFlight = nil; phase = .ready
        return true
    }
    public func snapshot() -> (phase: BenchPhase, epoch: UInt64, captureInFlight: Bool) { (phase, sessionEpoch, inFlight != nil) }
    private func normalize(_ value: UInt64, after prior: UInt64) -> UInt64 { MonotonicCounter.normalize(value, after: prior) }
}

/// Saturating monotonic arithmetic. At UInt64.max a later distinct value is impossible,
/// so it remains max instead of wrapping to zero.
public enum MonotonicCounter {
    public static func increment(_ value: UInt64) -> UInt64 { value == .max ? .max : value + 1 }
    public static func normalize(_ value: UInt64, after prior: UInt64) -> UInt64 { value > prior ? value : increment(prior) }
}

public struct LatencySummary: Sendable, Equatable { public let count: Int; public let p50Nanoseconds: UInt64; public let p95Nanoseconds: UInt64; public let p99Nanoseconds: UInt64 }
public enum LatencyAggregator {
    /// Nearest-rank percentiles: index ceil(p*n)-1, suitable for the small physical matrix.
    public static func summarize(_ samplesNanoseconds: [UInt64]) -> LatencySummary? {
        guard !samplesNanoseconds.isEmpty else { return nil }; let ordered = samplesNanoseconds.sorted()
        func percentile(_ p: Double) -> UInt64 { ordered[max(0, Int((p * Double(ordered.count)).rounded(.up)) - 1)] }
        return LatencySummary(count: ordered.count, p50Nanoseconds: percentile(0.50), p95Nanoseconds: percentile(0.95), p99Nanoseconds: percentile(0.99))
    }
}

/// Pure, per-run latency storage. Starting or stopping a run always discards prior samples.
/// This makes the visible percentile summary unambiguously scoped to the active bench session.
public struct LatencySessionAccumulator: Sendable, Equatable {
    private var samplesNanoseconds: [UInt64] = []
    public init() {}
    public var summary: LatencySummary? { LatencyAggregator.summarize(samplesNanoseconds) }
    public mutating func startSession() { samplesNanoseconds.removeAll(keepingCapacity: true) }
    public mutating func stop() { samplesNanoseconds.removeAll(keepingCapacity: false) }
    public mutating func append(_ latencyNanoseconds: UInt64) { samplesNanoseconds.append(latencyNanoseconds) }
}

/// App-neutral, documented manual-photo settings. The adapter maps these one-for-one to DAT enums.
public enum BenchPhotoResolution: String, CaseIterable, Sendable, Equatable, Codable { case small, medium, large, full }
public enum BenchPhotoQuality: String, CaseIterable, Sendable, Equatable, Codable { case low, medium, high }
public struct PhotoCaptureConfiguration: Sendable, Equatable, Codable {
    public let resolution: BenchPhotoResolution
    public let quality: BenchPhotoQuality
    public init(resolution: BenchPhotoResolution = .medium, quality: BenchPhotoQuality = .medium) {
        self.resolution = resolution
        self.quality = quality
    }
}

/// Allowlisted diagnostic payload; raw media cannot be represented here.
public struct DiagnosticEvent: Sendable, Equatable, Codable {
    public enum Kind: String, Sendable, Codable { case state, captureRequested, captureReceived, captureRejected, reconnect, error }
    /// Closed codes only: neither raw media, metadata, IDs, nor vendor error text fit here.
    public enum DetailCode: String, Sendable, Codable, CaseIterable {
        case configured, registrationRequired, permissionGranted, permissionDenied
        case configurationFailed, sessionStarting, sessionStarted, sessionStopped, sessionError, sessionStartTimedOut
        case photoStarting, photoStarted, photoStopped, photoRequested, photoReceived
        case photoNotReady, photoCaptureFailure, photoSessionSetupFailed, photoBusy
        case photoServiceUnavailable, photoPermissionDenied, photoDeviceHealthCritical, photoDeviceDisconnected
        case unknownVendorError
    }
    public let kind: Kind; public let monotonicNanoseconds: UInt64; public let latencyNanoseconds: UInt64?; public let detailCode: DetailCode
    public init(kind: Kind, monotonicNanoseconds: UInt64, latencyNanoseconds: UInt64? = nil, detailCode: DetailCode) { self.kind = kind; self.monotonicNanoseconds = monotonicNanoseconds; self.latencyNanoseconds = latencyNanoseconds; self.detailCode = detailCode }
}
