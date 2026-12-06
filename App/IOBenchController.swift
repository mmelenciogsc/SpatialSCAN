import Foundation
import SpatialSCANCore

/// App-facing scalar state. It intentionally carries no image bytes, EXIF, device IDs, or error strings.
struct IOBenchControllerUpdate: Sendable, Equatable {
    enum Status: String, Sendable, Equatable { case stopped, preparing, ready, capturing, registrationRequired, failed }
    let status: Status
    let event: DiagnosticEvent?
    let summary: LatencySummary?
}

@MainActor
protocol IOBenchControlling: AnyObject {
    var onUpdate: (@MainActor @Sendable (IOBenchControllerUpdate) -> Void)? { get set }
    func initialize() async
    func start() async
    func handleOpenURL(_ url: URL) async
    func requestPhoto(configuration: PhotoCaptureConfiguration) async
    func stop() async
}

@MainActor
final class UnavailableIOBenchController: IOBenchControlling {
    private let failureCode: DiagnosticEvent.DetailCode
    var onUpdate: (@MainActor @Sendable (IOBenchControllerUpdate) -> Void)?
    init(failureCode: DiagnosticEvent.DetailCode = .configurationFailed) { self.failureCode = failureCode }
    func initialize() async { emitFailure() }
    func start() async { emitFailure() }
    func handleOpenURL(_: URL) async {}
    func requestPhoto(configuration _: PhotoCaptureConfiguration) async { emitFailure() }
    func stop() async { onUpdate?(IOBenchControllerUpdate(status: .stopped, event: nil, summary: nil)) }
    private func emitFailure() {
        onUpdate?(IOBenchControllerUpdate(status: .failed, event: DiagnosticEvent(kind: .error, monotonicNanoseconds: DispatchTime.now().uptimeNanoseconds, detailCode: failureCode), summary: nil))
    }
}
