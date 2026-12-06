import XCTest
@testable import SpatialSCANCore

final class IOBenchDomainTests: XCTestCase {
    func testOnlyOneCaptureCanBeInFlight() async {
        let coordinator = CaptureCoordinator(); await coordinator.startOrReconnect()
        guard case let .admitted(first) = await coordinator.beginCapture(observedNanoseconds: 10) else { return XCTFail() }
        let secondAdmission = await coordinator.beginCapture(observedNanoseconds: 11)
        XCTAssertEqual(secondAdmission, .rejectedBusy)
        let received = await coordinator.receive(ticket: first, observedNanoseconds: 20)
        XCTAssertNotNil(received)
    }
    func testTimestampsAreMonotonicEvenWhenClockInputRegresses() async {
        let coordinator = CaptureCoordinator(); await coordinator.startOrReconnect()
        guard case let .admitted(first) = await coordinator.beginCapture(observedNanoseconds: 100) else { return XCTFail() }
        guard let firstPair = await coordinator.receive(ticket: first, observedNanoseconds: 99) else { return XCTFail() }
        guard case let .admitted(second) = await coordinator.beginCapture(observedNanoseconds: 50) else { return XCTFail() }
        guard let secondPair = await coordinator.receive(ticket: second, observedNanoseconds: 51) else { return XCTFail() }
        XCTAssertGreaterThan(secondPair.captureNanoseconds, firstPair.captureNanoseconds); XCTAssertGreaterThan(secondPair.receiveNanoseconds, firstPair.receiveNanoseconds)
    }
    func testMonotonicArithmeticSaturatesAtUInt64MaxWithoutWrapping() async {
        XCTAssertEqual(MonotonicCounter.increment(.max), .max)
        XCTAssertEqual(MonotonicCounter.normalize(0, after: .max), .max)
        let coordinator = CaptureCoordinator(); await coordinator.startOrReconnect()
        guard case let .admitted(first) = await coordinator.beginCapture(observedNanoseconds: .max) else { return XCTFail() }
        guard let firstPair = await coordinator.receive(ticket: first, observedNanoseconds: .max) else { return XCTFail() }
        guard case let .admitted(second) = await coordinator.beginCapture(observedNanoseconds: 0) else { return XCTFail() }
        guard let secondPair = await coordinator.receive(ticket: second, observedNanoseconds: 0) else { return XCTFail() }
        XCTAssertEqual(firstPair.captureNanoseconds, .max)
        XCTAssertEqual(secondPair.captureNanoseconds, .max)
        XCTAssertEqual(secondPair.receiveNanoseconds, .max)
    }
    func testNearestRankLatencyPercentiles() { let result = LatencyAggregator.summarize(Array(1...100).map(UInt64.init))!; XCTAssertEqual(result.p50Nanoseconds, 50); XCTAssertEqual(result.p95Nanoseconds, 95); XCTAssertEqual(result.p99Nanoseconds, 99) }
    func testLatencySessionAccumulatorClearsSamplesOnStopAndNewRun() {
        var accumulator = LatencySessionAccumulator()
        accumulator.startSession(); accumulator.append(10); accumulator.append(100)
        XCTAssertEqual(accumulator.summary, LatencySummary(count: 2, p50Nanoseconds: 10, p95Nanoseconds: 100, p99Nanoseconds: 100))
        accumulator.stop()
        XCTAssertNil(accumulator.summary)
        accumulator.startSession(); accumulator.append(7)
        XCTAssertEqual(accumulator.summary, LatencySummary(count: 1, p50Nanoseconds: 7, p95Nanoseconds: 7, p99Nanoseconds: 7))
    }
    func testPhotoConfigurationExposesEachDocumentedChoice() {
        XCTAssertEqual(Set(BenchPhotoResolution.allCases.map(\.rawValue)), ["small", "medium", "large", "full"])
        XCTAssertEqual(Set(BenchPhotoQuality.allCases.map(\.rawValue)), ["low", "medium", "high"])
    }
    func testStopAndReconnectClearCaptureState() async {
        let coordinator = CaptureCoordinator(); await coordinator.startOrReconnect(); _ = await coordinator.beginCapture(observedNanoseconds: 1)
        let initial = await coordinator.snapshot()
        await coordinator.stop()
        let stopped = await coordinator.snapshot()
        XCTAssertEqual(stopped.phase, .stopped); XCTAssertFalse(stopped.captureInFlight)
        await coordinator.startOrReconnect()
        let reconnected = await coordinator.snapshot()
        XCTAssertEqual(reconnected.phase, .ready); XCTAssertFalse(reconnected.captureInFlight); XCTAssertGreaterThan(reconnected.epoch, initial.epoch)
    }
    func testLateCaptureFromStoppedRunCannotCompleteReplacementRun() async {
        let coordinator = CaptureCoordinator()
        await coordinator.startOrReconnect()
        guard case let .admitted(staleTicket) = await coordinator.beginCapture(observedNanoseconds: 1) else { return XCTFail() }
        await coordinator.stop()
        await coordinator.startOrReconnect()
        guard case let .admitted(currentTicket) = await coordinator.beginCapture(observedNanoseconds: 2) else { return XCTFail() }
        let staleReceiveResult = await coordinator.receive(ticket: staleTicket, observedNanoseconds: 3)
        XCTAssertNil(staleReceiveResult)
        let replacementSnapshot = await coordinator.snapshot()
        XCTAssertTrue(replacementSnapshot.captureInFlight)
        let currentReceiveResult = await coordinator.receive(ticket: currentTicket, observedNanoseconds: 4)
        XCTAssertNotNil(currentReceiveResult)
    }
    func testStartupGenerationInvalidatesLateCallbacks() {
        var guardState = StartupGenerationGuard()
        let first = guardState.begin()
        XCTAssertTrue(guardState.isCurrent(first))
        guardState.invalidate()
        XCTAssertFalse(guardState.isCurrent(first))
        let replacement = guardState.begin()
        XCTAssertTrue(guardState.isCurrent(replacement))
        XCTAssertNotEqual(first, replacement)
    }
    func testRunInvalidationRejectsQueuedPhotoCallback() async {
        var run = StartupGenerationGuard()
        let retiringRun = run.begin()
        let coordinator = CaptureCoordinator()
        await coordinator.startOrReconnect()
        guard case let .admitted(ticket) = await coordinator.beginCapture(observedNanoseconds: 1) else { return XCTFail() }

        run.invalidate()
        await coordinator.stop()

        XCTAssertFalse(run.isCurrent(retiringRun))
        let lateCompletion = await coordinator.receive(ticket: ticket, observedNanoseconds: 2)
        let postRetirementAdmission = await coordinator.beginCapture(observedNanoseconds: 3)
        XCTAssertNil(lateCompletion)
        XCTAssertEqual(postRetirementAdmission, .rejectedStopped)
    }
    func testDiagnosticEventHasOnlyAllowlistedScalarFields() throws {
        let event = DiagnosticEvent(kind: .captureReceived, monotonicNanoseconds: 42, latencyNanoseconds: 9, detailCode: .photoReceived)
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as! [String: Any]
        XCTAssertEqual(Set(object.keys), ["kind", "monotonicNanoseconds", "latencyNanoseconds", "detailCode"]); XCTAssertFalse(object.values.contains { $0 is [Any] || $0 is [String: Any] })
        XCTAssertEqual(object["detailCode"] as? String, DiagnosticEvent.DetailCode.photoReceived.rawValue)
        XCTAssertFalse(DiagnosticEvent.DetailCode.allCases.map(\.rawValue).contains("unbounded_user_or_vendor_text"))
    }
}
