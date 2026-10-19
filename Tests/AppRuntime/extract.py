#!/usr/bin/env python3
"""Compile selected production methods with inert platform stubs, not a full app host."""

from pathlib import Path
import re
import sys


root = Path(__file__).resolve().parents[2]
app_methods = [
    "cancelWakeAttempts", "startWakeAttempts", "requestDisplayWake", "fakeKeyStrokes",
    "updatePresence", "onDisplayWake", "onSystemSleep", "onUnlock",
    "toggleWakeOnProximity", "setUnlockRSSI", "lockNow", "checkAccessibility",
]
configurations = {
    "AppRuntime": ("AppDelegate.swift", app_methods),
    "BLESampling": ("BLE.swift", [
        "startActiveRSSIPolling",
        r"centralManager\(_ central: CBCentralManager,\s+didConnect",
        r"peripheral\(_ peripheral: CBPeripheral, didReadRSSI",
    ]),
}
suite = sys.argv[1]
filename, patterns = configurations[suite]
source = (root / "BLEUnlock" / filename).read_text()
methods = []
for pattern in patterns:
    matches = re.findall(rf"^    (?:@objc )?func {pattern}\b.*?^    }}\n", source, re.M | re.S)
    if len(matches) != 1:
        raise RuntimeError(f"Expected exactly one complete {filename}: {pattern} method")
    methods.append(matches[0].replace("@objc ", "", 1))

output = root / f"build/check/tests/{suite}Methods.swift"
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text(f"import Foundation\n\nextension {suite} {{\n" + "\n".join(methods) + "}\n")
