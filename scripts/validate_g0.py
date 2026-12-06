#!/usr/bin/env python3
"""Static G0 consistency check; it does not validate hardware or accounts."""
from __future__ import annotations

import json
import plistlib
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PIN = ROOT / "Dependencies" / "MetaWearablesDAT.pin.json"
STATUS = ROOT / "evidence" / "STATUS.md"
REPORT = ROOT / "docs" / "G0_ENVIRONMENT_AND_PINNING.md"
PACKAGE = ROOT / "Package.swift"
ADAPTER = ROOT / "App" / "MetaDATIOBenchAdapter.swift"
APP_ENTRY = ROOT / "App" / "SpatialSCANIOBenchApp.swift"
ENTITLEMENTS = ROOT / "App" / "SpatialSCANIOBench.entitlements"
XCODEGEN_BOOTSTRAP = ROOT / "scripts" / "bootstrap_xcodegen.sh"
DEVELOPER_CONFIG = ROOT / "Config" / "Developer.example.xcconfig"
RUNBOOK = ROOT / "docs" / "G1_PHYSICAL_MANUAL_RUNBOOK.md"
PROJECT = ROOT / "project.yml"
INFO_PLIST = ROOT / "App" / "Info.plist"
WORKFLOW = ROOT / ".github" / "workflows" / "macos-unsigned.yml"
SDK26_COMPAT_WORKFLOW = ROOT / ".github" / "workflows" / "macos-sdk26-compat.yml"


def main() -> None:
    pin = json.loads(PIN.read_text(encoding="utf-8"))
    assert pin["tag"] == "1.1.0"
    assert pin["commit"] == "2c772e03e6a2e74282ac6564c2424acf6e58d8f0"
    assert {"MWDATCore", "MWDATCamera", "MWDATMockDevice"}.issubset(pin["modules"])
    assert pin["publication_status"].startswith("blocked_")
    status = STATUS.read_text(encoding="utf-8")
    report = REPORT.read_text(encoding="utf-8")
    for required in ("G0 Environment | PARTIAL", "G1 I/O Bench | BLOCKED", "G7 Free beta | BLOCKED"):
        assert required in status
    for required in ("iPhone18,3", "27.2.1", "2c772e03e6a2e74282ac6564c2424acf6e58d8f0"):
        assert required in report
    package = PACKAGE.read_text(encoding="utf-8")
    adapter = ADAPTER.read_text(encoding="utf-8")
    runbook = RUNBOOK.read_text(encoding="utf-8")
    project = PROJECT.read_text(encoding="utf-8")
    info_plist = plistlib.loads(INFO_PLIST.read_bytes())
    entitlements = plistlib.loads(ENTITLEMENTS.read_bytes())
    app_entry = APP_ENTRY.read_text(encoding="utf-8")
    bootstrap = XCODEGEN_BOOTSTRAP.read_text(encoding="utf-8")
    developer_config = DEVELOPER_CONFIG.read_text(encoding="utf-8")
    workflow = WORKFLOW.read_text(encoding="utf-8")
    sdk26_compat_workflow = SDK26_COMPAT_WORKFLOW.read_text(encoding="utf-8")
    assert 'revision: "2c772e03e6a2e74282ac6564c2424acf6e58d8f0"' in package
    for required in ("configureIfNeeded()", "configureAtLaunch() -> Bool", "startRegistration()", "handleOpenURL", "metaWearablesAction", "AutoDeviceSelector(wearables:", "createSession(deviceSelector:", "checkPermissionStatus(.camera)", "requestPermission(.camera)", "addCamera(config:", ".photo.start()", ".photo.stop()", "capturePhoto(resolution: Self.datResolution", "PhotoResolution", "PhotoQuality", "statePublisher.listen", "photoDataPublisher.listen", "errorPublisher.listen", "ListenerTokenBag", "sessionStartTimeoutNanoseconds", "StartupGenerationGuard", "Task.sleep(nanoseconds:", "sessionStartTimedOut", "private var startupTask: Task<Void, Never>?", "startupTask?.cancel()", "isCurrentStartupTask", "isCurrentCamera", "installPhotoListeners(newCamera, session: session, attempt: attempt)", "private func finishTerminal(", "await finishTerminal(", "private func beginStartupTask() async", "case .stopped: emit(.preparing, .state, .photoStopped)"):
        assert required in adapter
    assert "stateStream()" not in adapter and "for await state in states" not in adapter
    for required in ("stationary", "wearer", "p50/p95/p99", "raw media", "input support is pending", "audio route/audibility", "small`/`medium`/`large`/`full", "each combination that the connected device actually supports"):
        assert required in runbook
    for required in ("SpatialSCANIOBench:", "path: App", "path: Sources/SpatialSCANCore", "Info.plist", "SpatialSCANIOBench.entitlements", "Developer.example.xcconfig", "MWDATCore", "MWDATCamera", "2c772e03e6a2e74282ac6564c2424acf6e58d8f0"):
        assert required in project
    assert 'SpatialSCANCore:\n    type: framework' in project
    assert 'PRODUCT_BUNDLE_IDENTIFIER: org.spatialscan.core\n        GENERATE_INFOPLIST_FILE: "YES"' in project
    assert "@main" in app_entry and "struct SpatialSCANIOBenchApp: App" in app_entry
    assert "IOBenchHomeView(model: model)" in app_entry and ".onOpenURL" in app_entry and "MetaDATCallback.isMetaWearablesAction" in app_entry
    assert info_plist["CFBundleURLTypes"][0]["CFBundleURLSchemes"] == ["$(META_APP_LINK_URL_SCHEME)"]
    mwdat = info_plist["MWDAT"]
    assert mwdat["AppLinkURLScheme"] == "$(META_APP_LINK_URL_SCHEME)://"
    assert mwdat["MetaAppID"] == "$(META_APP_ID)" and mwdat["TeamID"] == "$(DEVELOPMENT_TEAM)"
    assert info_plist["NSBluetoothAlwaysUsageDescription"] and info_plist["NSLocalNetworkUsageDescription"]
    assert info_plist["NSBonjourServices"] == ["_bonjour._tcp"]
    assert {"processing", "bluetooth-central", "bluetooth-peripheral"}.issubset(info_plist["UIBackgroundModes"])
    assert "audio" not in info_plist["UIBackgroundModes"] and "NSMicrophoneUsageDescription" not in info_plist
    assert entitlements["com.apple.developer.networking.HotspotConfiguration"] is True
    assert entitlements["com.apple.developer.networking.wifi-info"] is True
    assert "brew install xcodegen" not in workflow.lower()
    assert 'XCODEGEN_VERSION="2.43.0"' in bootstrap and "XCODEGEN_SHA256" in bootstrap and "vars.XCODEGEN_SHA256" in workflow
    for required in ("DEVELOPMENT_TEAM", "PRODUCT_BUNDLE_IDENTIFIER", "META_APP_ID = 0", "META_APP_LINK_URL_SCHEME"):
        assert required in developer_config
    gitignore = (ROOT / ".gitignore").read_text(encoding="utf-8")
    assert "Config/Developer.xcconfig" in gitignore
    assert "Config/Developer.xcconfig" not in project
    assert adapter.index("configureIfNeeded()") < adapter.index("startRegistration()") < adapter.index("checkPermissionStatus(.camera)") < adapter.index("createSession(deviceSelector:") < adapter.index("addCamera(config:")
    for required in ("actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683", "xcodebuild -project SpatialSCAN.xcodeproj", "ARCHS=arm64", "CODE_SIGNING_ALLOWED=NO", "Xcode 26.4+", "iOS 27 simulator SDK"):
        assert required in workflow
    forbidden = ("secrets.", "CODE_SIGN_IDENTITY", "PROVISIONING_PROFILE", "upload", "testflight", "fastlane", "MATCH_PASSWORD")
    combined = project + "\n" + INFO_PLIST.read_text(encoding="utf-8") + "\n" + workflow
    assert not any(token.lower() in combined.lower() for token in forbidden)
    for required in ("name: experimental-macos-sdk26-compat", "pull_request: {}", "workflow_dispatch:", "Xcode 26.4+", "26.5+ and below 27", "swift test --package-path .", "xcodebuild -project SpatialSCAN.xcodeproj", "ARCHS=arm64", "CODE_SIGNING_ALLOWED=NO", "vars.XCODEGEN_SHA256 != ''"):
        assert required in sdk26_compat_workflow
    assert "push:" not in sdk26_compat_workflow
    assert "int(sys.argv[1].split(\".\")[0]) < 27" in workflow
    assert "major >= 27" in sdk26_compat_workflow
    assert not any(token.lower() in sdk26_compat_workflow.lower() for token in forbidden)
    domain = (ROOT / "Sources" / "SpatialSCANCore" / "IOBenchDomain.swift").read_text(encoding="utf-8")
    view = (ROOT / "App" / "IOBenchHomeView.swift").read_text(encoding="utf-8")
    assert "LatencySessionAccumulator" in domain and "func stop()" in domain
    for required in ("BenchPhotoResolution", "BenchPhotoQuality", "PhotoCaptureConfiguration"):
        assert required in domain
    for required in ("Form {", "Picker(\"Resolution\"", "Picker(\"Quality\"", "Selected photo configuration", "UIAccessibility.post", "No completed photo requests in this run"):
        assert required in view
    assert "detailCode: String" not in domain
    assert "struct StartupGenerationGuard" in domain and "func invalidate()" in domain
    assert "case .stopped: emit(.stopped, .state, .photoStopped)" not in adapter
    assert "15 seconds" in status and "sessionStartTimedOut" in status and "does not claim to cancel DAT internals" in status
    assert "15-second" in runbook and "sessionStartTimedOut" in runbook and "does not assert cancellation of DAT internals" in runbook
    print("G0 static consistency PASS; no hardware, account, signing, or distribution gate passed.")


if __name__ == "__main__":
    main()
