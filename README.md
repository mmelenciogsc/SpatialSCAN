# SpatialSCAN

Local-first iPhone visual-awareness research application for a paired Ray-Ban Meta Gen 2 device. This repository begins at Gate G0 of the supplied SpatialSCAN implementation kit. It includes a reproducible unsigned iOS app definition and a source-level G1 photo bench. The experimental SDK 26 compatibility workflow has compiled the unsigned simulator app on GitHub-hosted macOS; no signed, device, glasses, or runtime result is implied.

## Safety and product boundary

SpatialSCAN is experimental visual awareness. It is not navigation, collision avoidance, or a replacement for established mobility aids. No raw media persistence, telemetry upload, custom wake phrase, or continuous microphone pipeline is enabled by this baseline.

## Evidence status

Read [evidence/STATUS.md](evidence/STATUS.md) before relying on any capability. Completed checks include local/static/trusted-USB facts and the bounded GitHub-hosted SDK 26 compatibility build documented there. In particular, no physical Meta DAT capture, audio coexistence, signing, device or glasses run, TestFlight, or external distribution has been validated.

## Reproduce G0 validation

```bash
python3 scripts/validate_g0.py
```

## Source pins and reproducible app build

The Meta Wearables DAT dependency is pinned in [Dependencies/MetaWearablesDAT.pin.json](Dependencies/MetaWearablesDAT.pin.json) and `project.yml` pins the same exact revision for the `SpatialSCANIOBench` target. XcodeGen is pinned to 2.43.0; its upstream release did not publish a checksum, so the bootstrap refuses to download until an approved release-asset SHA-256 is supplied. It never falls back to Homebrew or a floating/latest version. On a future macOS runner with Xcode 26.4+ and the iOS 27 SDK, generate then compile without signing:

```bash
XCODEGEN_SHA256=<approved-release-asset-sha256> scripts/bootstrap_xcodegen.sh
# Use the emitted XcodeGen path to run: xcodegen generate --spec project.yml
xcodebuild -project SpatialSCAN.xcodeproj -scheme SpatialSCANIOBench \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build
```

The primary macOS workflow performs that command after validating the installed Xcode version and iOS 27 simulator SDK. `ARCHS=arm64` matches the Apple Silicon GitHub-hosted runner and prevents generic simulator builds from attempting an unavailable x86_64 slice. It uses an immutable `actions/checkout` commit SHA (annotated with its verified v4.2.2 release tag), contains no signing, upload, secrets, or distribution step. It reads a non-secret `XCODEGEN_SHA256` repository variable; until an approved release-asset digest is available and set, it deliberately fails rather than installing a floating tool.

`experimental-macos-sdk26-compat` is a separate pull-request/manual-only compatibility probe. [GitHub Actions run 47708257607](https://github.com/mmelenciogsc/SpatialSCAN/actions/runs/47708257607), dispatched on 2026-12-06, succeeded on a GitHub-hosted macOS runner at commit `e12aadacee0a9e0fe970bda5066fa5c78a4caf75`: Xcode 26.6 with iOS Simulator SDK 26.5, portable Swift tests, XcodeGen project generation, the unsigned simulator-app compile, and static G0/G1 validation all passed. This is narrow build compatibility evidence only. It is not a replacement for, or a pass of, the primary iOS 27 workflow; it establishes no signing, device, glasses, runtime, or physical result.

## G1 source skeleton

`Package.swift` exposes a portable pure-Swift domain target and tests capture admission, saturating monotonic timestamps, session-scoped latency aggregation, documented photo configuration choices, and closed diagnostic codes. The Xcode target includes `App/` and `Sources/SpatialSCANCore`, connects the SwiftUI view model through a testable controller protocol, and uses the confirmed DAT 1.1.0 photo/session APIs. The manual UI exposes every documented `PhotoResolution` and `PhotoQuality` option, displays its selected configuration, and passes it to the one-shot photo request. A Photo error is recorded as an error; it does not claim that another device/configuration combination is supported. The controller discards `PhotoCaptureData.imageData`, metadata, and vendor error text; only allowlisted scalar status, timestamps, and latency aggregates reach diagnostics.

Controller-terminal failures and stopped-session outcomes retire controller-owned startup/session/camera state before their update is emitted; replacement start or app-link flows retire the old state before permission. DAT 1.1.0 documents `PhotoState.stopped` separately from `DeviceSessionState`: this adapter records it as the closed nonterminal `photoStopped` diagnostic rather than falsely treating it as an app-run stop.

The implemented surface is photo only. It is a manual one-request-at-a-time bench, not continuous capture. Registration, app-link handling, and camera-permission awaits run in a controller-owned Swift task; `stop` cancels that task and invalidates its generation, so a late completion cannot create a session or emit a new state. DAT cancellation remains cooperative: this source does not claim to cancel an in-flight vendor operation internally. Session startup has a separate source-defined 15-second limit while waiting for the existing DAT started-state callback; timeout is reported as the closed `sessionStartTimedOut` code. Photo state/data/error callbacks are accepted only while their exact camera and session/run are current, so queued callbacks from a stopped or replaced run are ignored. Stopping clears latency samples, and a fresh run reports only its own p50/p95/p99. The UI uses a Dynamic Type-friendly Form and bounded VoiceOver status announcements; this is source-level accessibility support, not physical VoiceOver proof. The UI and [controlled physical procedure](docs/G1_PHYSICAL_MANUAL_RUNBOOK.md) cover an audio route/audibility probe procedure only; physical audio support and inputs are pending, and there are no input callbacks. The target declares the documented Bluetooth LE/Wi-Fi setup, but Local Network permission, Hotspot Configuration, Wi-Fi access, Developer Mode, registration, and the Meta release channel still require physical/device authorization at runtime. No audio background mode or microphone purpose string is declared. `MWDAT > Analytics > OptOut` is enabled, which also disables DAT crash reporting in 1.1.0.
