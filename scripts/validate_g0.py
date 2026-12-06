#!/usr/bin/env python3
"""Static G0 consistency check; it does not validate hardware or accounts."""
from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PIN = ROOT / "Dependencies" / "MetaWearablesDAT.pin.json"
STATUS = ROOT / "evidence" / "STATUS.md"
REPORT = ROOT / "docs" / "G0_ENVIRONMENT_AND_PINNING.md"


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
    print("G0 static consistency PASS; no hardware, account, signing, or distribution gate passed.")


if __name__ == "__main__":
    main()
