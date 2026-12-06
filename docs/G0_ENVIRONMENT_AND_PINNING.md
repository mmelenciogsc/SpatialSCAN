# G0 environment and dependency pinning

Date: 2026-12-07 Asia/Manila.

## Verified local facts

- Host: Ubuntu 24.04.4 LTS, Linux 7.0.0-43-generic, x86_64.
- The supplied kit was safely extracted at `/home/marx/driveB/SpatialSCAN_Codex_Kit_20261207/SpatialSCAN_Codex_Kit`. Its 37 archived entries had one root directory, no traversal paths, no symlinks, and all supplied SHA-256 checks passed.
- `bash scripts/check_kit.sh` passed its JSON and synthetic-diagnostic assertions. The portable Swift test was skipped because `swift` is absent.
- `bash scripts/preflight.sh` confirmed Git, GitHub CLI, Python, Codex, USB tooling, and an Apple USB device. It correctly did not verify signing, accounts, pairing, or hardware capability.
- The connected and trusted phone identifies as `iPhone18,3`, iOS `27.2.1`, build `24B156`; `idevicepair validate` returned success. USB trust is not iOS development signing, Meta authorization, Developer Mode proof, or an install capability.
- GitHub CLI is authenticated for the user account, with repository/workflow scopes observed. No token value was read, copied, or recorded.
- The user supplied Apple Developer Team identifier `YNLDRQM489`. This is a non-secret build identity value, not proof that the current environment has certificate, profile, App Store Connect, or TestFlight authority.
- This Ubuntu host has no Xcode, `xcodebuild`, Swift, or iOS deployment build toolchain. It cannot compile, sign, archive, or install a native iOS application.

## Meta DAT pin

The official Meta Wearables DAT iOS repository was inspected at release `1.1.0`, commit `2c772e03e6a2e74282ac6564c2424acf6e58d8f0`. The pinned package has `MWDATCore`, `MWDATCamera`, `MWDATInputs`, `MWDATMotion`, `MWDATSpeech`, and `MWDATMockDevice` modules. Its official AGENTS file requires Xcode 26.4+, Swift 6.3+, and iOS 17.2+ for its current sample path.

The official 1.1.0 changelog marks standalone photo capture, camera audio streaming, inputs, motion, speech, and voice invocation as experimental. It states that experimental features may be built and tested but apps using them cannot be published. Accordingly, this baseline does not claim that TestFlight distribution is currently possible using those capabilities.

## Official sources checked

- Meta DAT repository, AGENTS, package manifest, changelog, and binary Swift interfaces: `https://github.com/meta/meta-wearables-dat-ios`.
- Apple Foundation Models multimodal prompting, Vision, Core ML, AVFoundation documentation endpoints returned HTTP 200. Exact symbols must be revalidated in the target Xcode/iOS SDK before adapter code is authored.
- Ultralytics YOLO26, semantic segmentation, Core ML export, and license documentation endpoints returned HTTP 200. No checkpoint was downloaded and no model license has been accepted or cleared for distribution.

## Required human and account checkpoints

1. Confirm the App Store Connect/TestFlight role intended for Team `YNLDRQM489` and the app identifier to register. Do not provide credentials in chat or source.
2. Confirm the Meta Wearables Developer Center registration, approved test channel, app identifier, and whether the required experimental capabilities are allowed for this app and glasses firmware.
3. Authorize either a macOS development-signing route or a protected GitHub Actions signing environment. This repository has not created secrets, a remote repository, a workflow run, or a TestFlight upload.
4. After a signed I/O Bench exists, perform the controlled stationary physical G1 matrix with the wearer. No walking or safety claim is allowed.

## Gate decision

G0 is **PARTIAL**. Local discovery, source pinning, kit integrity, and trusted-USB facts are recorded. Apple/Meta account authorization, Xcode availability, model rights, release-channel permission, and physical capability verification remain unresolved. G1 through G7 cannot pass on the current evidence.
