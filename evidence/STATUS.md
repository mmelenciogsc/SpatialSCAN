# SpatialSCAN gate ledger

Last updated: 2026-12-07 Asia/Manila.

| Gate | Status | Provenance | Evidence and next action |
|---|---|---|---|
| G0 Environment | PARTIAL | LOCAL_STATIC, TRUSTED_USB, USER_ATTESTATION | Kit integrity and offline checks pass; Meta DAT is pinned to 1.1.0 / `2c772e0`. iPhone USB trust was verified. User supplied Apple Team `YNLDRQM489`; Ubuntu lacks Swift/Xcode. App Store Connect, Meta WDC, model-license, and target-Xcode validation remain unresolved. See `docs/G0_ENVIRONMENT_AND_PINNING.md`. |
| G1 I/O Bench | BLOCKED | SOURCE_STATIC | An XcodeGen app definition now links the SwiftUI `@main` entry, App sources, documented DAT Bluetooth LE/Wi-Fi Info.plist keys, Wi-Fi entitlements, the exact Meta DAT 1.1.0 revision, a manual one-photo-at-a-time controller/adapter, and portable domain tests. The source UI selects each documented resolution/quality, displays its selection, reports bounded configuration/photo errors, clears latency samples at stop, and has source-level Dynamic Type/VoiceOver support. Registration, app-link, and permission awaits are controller-owned Swift tasks: stop cancels the task and invalidates the generation, so late completions cannot change app state; this does not claim to cancel DAT internals. Session startup source separately waits at most 15 seconds for the existing DAT started-state callback, with timeout recorded as `sessionStartTimedOut`. Photo callbacks are source-gated to the current camera/session/run, so queued callbacks from a stopped or replaced run are ignored. These are not physical configuration, cancellation, timeout, compatibility, VoiceOver, or device results. Runtime Local Network/Hotspot/Wi-Fi capability, Developer Mode, registration/channel approval, and physical authorization remain required. No macOS Xcode compile, signed install, physical photo, audio support, input, voice, lock-screen, thermal, or reconnect result exists. Audio route/audibility remains a manual procedure; physical input support is pending and has no callbacks. |
| G2 Model parity | NOT_RUN | NONE | No authorized weights were downloaded or exported; no Core ML parity measurement exists. |
| G3 Perception | NOT_RUN | NONE | No camera acquisition or labeled replay fixture is integrated. |
| G4 Geometry | NOT_RUN | NONE | No calibrated capture mode, physical measurement, or range evidence exists. |
| G5 Runtime | NOT_RUN | NONE | Only the supplied portable synthetic policy test passed outside this repository; no app runtime exists. |
| G6 Accessibility | NOT_RUN | NONE | VoiceOver interaction must be assessed on the signed physical build with a target user. |
| G7 Free beta | BLOCKED | NONE | Experimental Meta DAT features, Apple/TestFlight authorization, model rights, privacy/support materials, and vendor-channel approvals require proof. No repository was published or remote workflow configured. |

## Commands run

- `bash /home/marx/driveB/SpatialSCAN_Codex_Kit_20261207/SpatialSCAN_Codex_Kit/scripts/check_kit.sh` — JSON/synthetic diagnostics passed; Swift skipped because unavailable.
- `bash /home/marx/driveB/SpatialSCAN_Codex_Kit_20261207/SpatialSCAN_Codex_Kit/scripts/preflight.sh` — read-only tool preflight; no physical claims.
- `python3 scripts/validate_g0.py` — static pin and ledger consistency check.
- G1 source-static validation only: `python3 scripts/validate_g0.py`; Ubuntu has no Swift/Xcode, so no Swift test or iOS compile was run. The primary checked-in macOS workflow validates Xcode 26.4+ and iOS 27 simulator SDK, requires an explicitly supplied approved release-asset SHA-256 before downloading pinned XcodeGen 2.43.0, then runs unsigned `xcodebuild ... CODE_SIGNING_ALLOWED=NO build`; it has not run yet.
- An unrun `experimental-macos-sdk26-compat` workflow is intentionally separate and triggers only for pull requests or manual dispatch. It is bounded to Xcode 26.4+ with iOS Simulator SDK 26.5+ but below 27, always runs the portable Swift tests, and runs XcodeGen/project generation plus the same unsigned simulator build only if the non-secret `XCODEGEN_SHA256` variable is supplied. This is a workflow-design experiment, not SDK 26 compatibility evidence; it does not alter or relax the primary iOS 27 lane.

## Current implementation-lane limitation

On 2026-12-07, the required coding delegation lane was unavailable: the local coder endpoint at `127.0.0.1:8022` was not listening, and a bounded retry through the requested OpenAI `gpt-5.6-sol` Codex lane failed before output with an Azure deployment HTTP 404. No app source was generated from that failed run. This is an orchestration limitation, not evidence about Meta DAT, the iPhone, Apple signing, or the glasses. Recheck the lane before starting the implementation packet.

No raw images, audio, photo metadata, location, identity data, account secrets, or device identifier are retained in this repository. `MWDAT > Analytics > OptOut` is set, disabling DAT analytics and crash reporting according to the pinned 1.1.0 documentation.
