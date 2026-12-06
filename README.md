# SpatialSCAN

Local-first iPhone visual-awareness research application for a paired Ray-Ban Meta Gen 2 device. This repository begins at Gate G0 of the supplied SpatialSCAN implementation kit. It is not an installable iOS application yet.

## Safety and product boundary

SpatialSCAN is experimental visual awareness. It is not navigation, collision avoidance, or a replacement for established mobility aids. No raw media persistence, telemetry upload, custom wake phrase, or continuous microphone pipeline is enabled by this baseline.

## Evidence status

Read [evidence/STATUS.md](evidence/STATUS.md) before relying on any capability. The only completed checks are local, static, or trusted-USB facts documented there. In particular, no physical Meta DAT capture, audio coexistence, signing, TestFlight, or external distribution has been validated.

## Reproduce G0 validation

```bash
python3 scripts/validate_g0.py
```

## Source pins

The Meta Wearables DAT dependency is pinned in [Dependencies/MetaWearablesDAT.pin.json](Dependencies/MetaWearablesDAT.pin.json). It is not yet wired into an app target. Apple APIs, model weights, and licensing remain separate validation gates.
