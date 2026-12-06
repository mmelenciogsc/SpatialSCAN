# G1 stationary physical I/O Bench runbook

This is a manual test plan, not evidence of a completed device test. Run it only from an authorized signed build and approved Meta channel. Keep the wearer stationary, seated or standing with a sighted assistant, using established mobility aids; do not walk or make safety/navigation claims.

## Before every row

1. Record date/time, build hash, exact DAT pin (`1.1.0`, `2c772e03e6a2e74282ac6564c2424acf6e58d8f0`), iPhone/iOS, glasses firmware, authorized channel, audio route, thermal/battery state, and tester/wearer roles. Do not record account IDs or raw media.
2. The wearer confirms camera LED/shutter feedback. Separately record the current iPhone audio route and whether an approved, manually initiated audibility probe is physically audible. A software callback is not audible confirmation.
3. Record one row per attempt: test ID, requested resolution/quality, start/capture/receive monotonic times, latency, native state/error, wearer feedback, PASS/FAIL/BLOCKED, and next action. Registration, app-link, and permission waits are owned by the controller task: stopping cancels that task and invalidates the run, but does not assert cancellation of DAT internals. DAT session startup separately has a source-defined 15-second wait for its documented started-state callback; timeout stops that attempt and records `sessionStartTimedOut`. Photo callbacks from a non-current camera/session/run are ignored. Diagnostics may contain only allowlisted scalar events; raw photo/audio/metadata are not retained.

## Required matrix

`PhotoState.stopped` is a closed photo-feature diagnostic, not evidence that the app/session run stopped. Record it and begin a fresh run with Start before attempting another capture.

- Use the app's explicit `small`/`medium`/`large`/`full` resolution and `low`/`medium`/`high` quality selectors. Test each combination that the connected device actually supports; a Photo error records that row as unavailable or failed and does not establish support for another combination. For every supported `PhotoResolution` × `PhotoQuality`, complete at least 30 single captures. Start `Camera.photo`, wait for documented started state, request exactly one `capturePhoto(resolution:quality:)`, wait for receive/error, then stop. Report p50/p95/p99 capture-to-receive latency for that run and actual cadence; do not infer a supported FPS.
- Run 10 start/capture/stop burst cycles. During idle, transfer, and stopped states, record only the selected audio route and the result of an approved manual audibility probe. Record interruption/route change and whether audibility returns; do not assume restoration or DAT audio support.
- Disconnect/route-loss once during idle and once during transfer. Stop, reconnect through the authorized native flow, reacquire a fresh session and repeat one capture. Record whether stale state was cleared; do not claim automatic recovery.
- While stationary, obtain wearer confirmation for the approved audio route/audibility probe only. Do not run or report physical input gestures: input support is pending and this app has no input callbacks. UI controls are the only implemented controls.
- Check lock screen at 15, 30, and 60 minutes; incoming interruption; Wi-Fi versus cellular reachability; battery, memory, and thermal observations. Record observed behavior only.

## Gate decision

G1 remains BLOCKED unless the exact signed-build records above exist with controlled wearer feedback. Physical audio support and all physical input behavior remain pending even if the photo rows pass. A failed or unavailable combination is reported as unavailable; snapshot-only is explicitly distinct from any continuous mode. Stopping clears the displayed latency samples, so each newly started run reports only its own p50/p95/p99 values.
