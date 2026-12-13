#!/usr/bin/env python3
"""Compile selected production methods with inert platform stubs, not a full app host."""

from pathlib import Path
import re
import sys


root = Path(__file__).resolve().parents[2]
app_methods = [
    "beginMonitoring", "cancelWakeAttempts", "startWakeAttempts", "requestDisplayWake", "fakeKeyStrokes",
    "cancelPendingUnlock", "canSubmitUnlock", "tryUnlockScreen", "scheduleUnlock",
    "applyDeviceRule", "presenceUncertain", "updatePresence", "onDisplayWake",
    "onDisplaySleep", "onSystemSleep", "onSystemWake", "onUnlock",
    "toggleWakeOnProximity", "toggleWakeWithoutUnlocking", "setUnlockRSSI",
    "lockNow", "checkAccessibility", "onLock", "setLockRSSI",
    "safeZoneChanged", "handleDeparture", "requestLock", "failLockRequest",
    "cancelLockRequest", "confirmLock", "confirmUnlock", "cancelVerification",
    "awaitUnlockConfirmation", "abandonZoneAttempt", "toggleLaunchAtLogin", "loadRadioSettings",
    "resolveDeferredDeparture", "attemptZoneUnlock", "zoneUnlockAllowed",
    "sessionResigned", "sessionActivated", "resumeSessionMonitoring",
    "updateZoneIdleTimer", "scheduleZoneIdleCheck", "shouldPreserveScreensaver",
    "onScreensaverStart", "onScreensaverStop",
]
configurations = {
    "AppRuntime": ("AppDelegate.swift", app_methods),
    "BLESampling": ("BLE.swift", []),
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
if suite == "BLESampling":
    # Keep timer ownership, aggregate transitions and reconnect handling in the test.
    production = source[source.index("protocol BLEDelegate:"):]
    output.write_text("import Foundation\n\n" + production)
else:
    output.write_text(f"import Foundation\n\nextension {suite} {{\n" + "\n".join(methods) + "}\n")
