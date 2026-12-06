# XcodeGen 2.43.0 release-asset integrity record

## Scope

This record supplies the non-secret `XCODEGEN_SHA256` pin used solely by the unsigned CI build bootstrap. It does not authenticate Apple, Meta, an iOS build, or an application release.

## Asset

- Upstream repository: `yonaskolb/XcodeGen`
- Release tag: `2.43.0`
- Asset: `xcodegen.zip`
- Download URL: `https://github.com/yonaskolb/XcodeGen/releases/download/2.43.0/xcodegen.zip`
- SHA-256: `a4847ed77d3341a4d24049bc4424a3babca4c94ff1dcaaee923eaca2b32c678f`
- Retrieved: 2026-12-07 Asia/Manila over HTTPS from the upstream GitHub Release URL.

## Verification boundary

The release API exposed no upstream-published digest for this asset. The SHA-256 above was calculated from the retrieved release asset and is a repository trust anchor: CI verifies the bytes it downloads match this value before executing XcodeGen. It MUST NOT be described as an upstream-published or independently attested checksum.

Changing the asset, URL, or digest requires a documented review and a new CI validation run.
