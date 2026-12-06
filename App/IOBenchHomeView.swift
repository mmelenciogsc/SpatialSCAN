import SwiftUI
import UIKit
import SpatialSCANCore

@available(iOS 17.2, *)
@MainActor final class IOBenchViewModel: ObservableObject {
    @Published private(set) var state: IOBenchControllerUpdate.Status = .stopped
    @Published private(set) var latencyText = "No completed photo requests"
    @Published private(set) var statusText = "Bench stopped"
    @Published var selectedResolution: BenchPhotoResolution = .medium
    @Published var selectedQuality: BenchPhotoQuality = .medium
    private let controller: any IOBenchControlling

    init(controller: any IOBenchControlling = MetaDATIOBenchAdapter()) {
        self.controller = controller
        controller.onUpdate = { [weak self] update in self?.apply(update) }
        Task { await controller.initialize() }
    }
    func start() { Task { await controller.start() } }
    func handleOpenURL(_ url: URL) {
        guard MetaDATCallback.isMetaWearablesAction(url) else { return }
        Task { await controller.handleOpenURL(url) }
    }
    func capture() {
        let configuration = PhotoCaptureConfiguration(resolution: selectedResolution, quality: selectedQuality)
        Task { await controller.requestPhoto(configuration: configuration) }
    }
    func stop() { Task { await controller.stop() } }
    private func apply(_ update: IOBenchControllerUpdate) {
        state = update.status
        latencyText = update.summary.map { "\($0.count) photos in this run; p50 \($0.p50Nanoseconds) ns, p95 \($0.p95Nanoseconds) ns, p99 \($0.p99Nanoseconds) ns" } ?? "No completed photo requests in this run"
        statusText = switch update.event?.detailCode {
        case .configurationFailed: "Bench configuration could not start. Check the approved build setup before trying again."
        case .permissionDenied: "Camera permission was not granted."
        case .registrationRequired: "Registration is required before the manual photo bench can start."
        case .photoCaptureFailure, .photoSessionSetupFailed, .photoNotReady, .photoBusy, .photoServiceUnavailable, .photoPermissionDenied, .photoDeviceHealthCritical, .photoDeviceDisconnected: "Photo request did not complete; record the displayed result in the physical runbook."
        case .none: "Bench \(update.status.rawValue)."
        default: "Bench \(update.status.rawValue)."
        }
        UIAccessibility.post(notification: .announcement, argument: statusText)
    }
}

@available(iOS 17.2, *)
struct IOBenchHomeView: View {
    @ObservedObject var model: IOBenchViewModel
    var body: some View {
        Form {
            Section {
                Text("SpatialSCAN I/O Bench").font(.title2).accessibilityAddTraits(.isHeader)
                Text(model.statusText)
                    .accessibilityLabel("Bench status")
                    .accessibilityValue(model.statusText)
            }
            Section("Manual photo configuration") {
                Picker("Resolution", selection: $model.selectedResolution) {
                    ForEach(BenchPhotoResolution.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Picker("Quality", selection: $model.selectedQuality) {
                    ForEach(BenchPhotoQuality.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Text("Selected: \(model.selectedResolution.rawValue), \(model.selectedQuality.rawValue)")
                    .accessibilityLabel("Selected photo configuration")
                    .accessibilityValue("\(model.selectedResolution.rawValue) resolution, \(model.selectedQuality.rawValue) quality")
            }
            Section("Manual controls") {
                Button("Start stationary photo test", action: model.start).accessibilityHint("Requests camera permission and prepares manual photo mode; it does not capture continuously.")
                Button("Capture one photo", action: model.capture).disabled(model.state != .ready).accessibilityHint("Sends one request with the selected resolution and quality. Allows exactly one outstanding request.")
                Button("Stop and clear this run", role: .destructive, action: model.stop).accessibilityHint("Stops the photo bench and clears all latency samples for this run.")
            }
            Section("Run status") {
                Text(model.latencyText).accessibilityLabel("Photo latency summary").accessibilityValue(model.latencyText)
                Text("Audio route/audibility is a manual probe only. Physical audio and input support are pending.").font(.footnote)
            }
        }
    }
}
