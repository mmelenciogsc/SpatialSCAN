# SpatialSCAN gate ledger

Last updated: 2026-12-07 Asia/Manila.

| Gate | Status | Provenance | Evidence and next action |
|---|---|---|---|
| G0 Environment | PARTIAL | LOCAL_STATIC, TRUSTED_USB, USER_ATTESTATION | Kit integrity and offline checks pass; Meta DAT is pinned to 1.1.0 / `2c772e0`. iPhone USB trust was verified. User supplied Apple Team `YNLDRQM489`; Ubuntu lacks Swift/Xcode. App Store Connect, Meta WDC, model-license, and target-Xcode validation remain unresolved. See `docs/G0_ENVIRONMENT_AND_PINNING.md`. |
| G1 I/O Bench | BLOCKED | NONE | Requires an actual signed app installed through an authorized development or approved beta route and controlled wearer feedback. No photo, stream, audio, input, voice, lock-screen, thermal, or reconnect result exists. |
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

## Current implementation-lane limitation

On 2026-12-07, the required coding delegation lane was unavailable: the local coder endpoint at `127.0.0.1:8022` was not listening, and a bounded retry through the requested OpenAI `gpt-5.6-sol` Codex lane failed before output with an Azure deployment HTTP 404. No app source was generated from that failed run. This is an orchestration limitation, not evidence about Meta DAT, the iPhone, Apple signing, or the glasses. Recheck the lane before starting the implementation packet.

No raw images, audio, location, identity data, account secrets, or device identifier are retained in this repository.
