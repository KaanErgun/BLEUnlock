var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

let zone = SafeZone(latitude: 0, longitude: 0, accuracy: 25)
let enabled = SafeZone(latitude: 0, longitude: 0, accuracy: 25, lockInside: true)
let automatic = SafeZone(latitude: 0, longitude: 0, accuracy: 25, keepUnlocked: true)
let conflict = SafeZone(latitude: 0, longitude: 0, accuracy: 25, lockInside: true, keepUnlocked: true)
check(!zone.keepUnlocked && !enabled.keepUnlocked, "Keeping a session unlocked requires an explicit opt-in")
check(!zone.keepDisplayAwake && !automatic.keepDisplayAwake, "Neither defaults nor unlocking opt into display wake")
check(automatic.isValid && !conflict.isValid, "Locking inside and keeping unlocked are mutually exclusive")
check(zone.isValid && zone.radius == 200 && !zone.lockInside, "Defaults for a new zone")
check(enabled.isValid && enabled.lockInside, "Allow locking inside a zone")
check(automatic.requiresUnlockConfirmation(replacing: nil), "First location unlock requires consent")
check(automatic.requiresUnlockConfirmation(replacing: zone), "Enabling location unlock requires consent")
check(automatic.requiresUnlockConfirmation(replacing: conflict), "Never infer consent from an invalid record")
check(!zone.requiresUnlockConfirmation(replacing: automatic), "Revoking access needs no confirmation")
let both = SafeZone(latitude: 0, longitude: 0, accuracy: 25, keepUnlocked: true, keepDisplayAwake: true)
check(!both.requiresUnlockConfirmation(replacing: automatic), "Display-only changes keep prior consent")
for changed in [SafeZone(latitude: 1, longitude: 0, accuracy: 25, keepUnlocked: true),
                SafeZone(latitude: 0, longitude: 1, accuracy: 25, keepUnlocked: true),
                SafeZone(latitude: 0, longitude: 0, accuracy: 25, radius: 250, keepUnlocked: true)] {
    check(changed.requiresUnlockConfirmation(replacing: automatic), "Moving or resizing requires new consent")
}
for latitude: Double in [-90, 90] {
    for longitude: Double in [-180, 180] {
        for radius: Double in [50, 2000] {
            for accuracy in [0, radius] {
                check(SafeZone(latitude: latitude, longitude: longitude, accuracy: accuracy,
                               radius: radius).isValid, "Inclusive zone limits")
            }
        }
    }
}

let nonfinite: [Double] = [.nan, .infinity, -.infinity]
let badZones = (nonfinite + [-90.01, 90.01]).map { SafeZone(latitude: $0, longitude: 0, accuracy: 0) }
    + (nonfinite + [-180.01, 180.01]).map { SafeZone(latitude: 0, longitude: $0, accuracy: 0) }
    + (nonfinite + [-0.01, 200.01]).map { SafeZone(latitude: 0, longitude: 0, accuracy: $0) }
    + (nonfinite + [49.99, 2000.01]).map { SafeZone(latitude: 0, longitude: 0, accuracy: 0, radius: $0) }
for invalid in badZones {
    check(!invalid.isValid, "Reject malformed zone")
    check(SafeZonePolicy.status(zone: invalid, distance: 0, accuracy: 0, timestamp: 0, now: 0) == .invalid,
          "Distinguish corrupt configuration from bad measurements")
    check(!SafeZonePolicy.suppressesLock(zone: invalid, status: .inside), "Invalid zone overrides cached status")
}

let dates: [(Double, Double, Bool)] = [
    (1_800_000_000, 1_800_000_000, true),
    (1_800_000_000, 1_800_000_119.999, true),
    (1_800_000_000, 1_800_000_120, false),
    (1_800_000_000, 1_800_000_121, false),
    (1_800_000_000.001, 1_800_000_000, false),
    (-Double.greatestFiniteMagnitude, Double.greatestFiniteMagnitude, false)
]
check(SafeZonePolicy.maxAge == 120, "Freshness window")
for (timestamp, now, valid) in dates {
    check(SafeZonePolicy.fresh(timestamp: timestamp, now: now) == valid, "Freshness boundary")
    check(SafeZonePolicy.status(zone: zone, distance: 0, accuracy: 0, timestamp: timestamp, now: now)
          == (valid ? .inside : .unavailable), "Expired or future location cannot suppress locking")
}
for value in nonfinite {
    check(!SafeZonePolicy.fresh(timestamp: value, now: 0), "Nonfinite timestamp")
    check(!SafeZonePolicy.fresh(timestamp: 0, now: value), "Nonfinite clock")
}

for (age, delay, allowed) in [
    (0.0, 0.0, true), (10.0, 0.0, true), (10.001, 0.0, false), (9.5, 0.5, true),
    (9.8, 0.5, false), (0.0, 10.0, true), (0.0, 10.01, false),
    (-0.01, 0.5, false), (0.5, -0.01, false)
] {
    check(SafeZonePolicy.freshForAction(age: age, after: delay) == allowed, "Action freshness includes delivery delay")
}
for invalid in nonfinite {
    check(!SafeZonePolicy.freshForAction(age: invalid), "Reject nonfinite age for center and unlock")
    check(!SafeZonePolicy.freshForAction(age: 0, after: invalid), "Reject nonfinite unlock delay")
}

let readings: [(Double, Double, ZoneStatus)] = [
    (0, 0, .inside), (200, 0, .inside), (200.01, 0, .outside),
    (0, 200, .inside), (0, 201, .uncertain),
    (180, 20, .inside), (180.01, 20, .uncertain),
    (200, 20, .uncertain), (220, 20, .uncertain), (220.01, 20, .outside),
    (500, 299, .outside), (500, 300, .uncertain)
]
for (distance, accuracy, expected) in readings {
    for setting in [zone, enabled] {
        check(SafeZonePolicy.status(zone: setting, distance: distance, accuracy: accuracy,
                                    timestamp: 0, now: 30) == expected, "Compare the complete accuracy circle")
    }
}
for value in nonfinite + [-0.01] {
    check(SafeZonePolicy.status(zone: zone, distance: value, accuracy: 0, timestamp: 0, now: 0) == .unavailable,
          "Invalid distance")
    check(SafeZonePolicy.status(zone: zone, distance: 0, accuracy: value, timestamp: 0, now: 0) == .unavailable,
          "Invalid horizontal accuracy")
}
let statuses: [ZoneStatus] = [.unconfigured, .checking, .denied, .unavailable, .timedOut,
                              .uncertain, .inside, .outside, .invalid]
for status in statuses {
    check(!SafeZonePolicy.suppressesLock(zone: nil, status: status), "No zone configured")
    check(!SafeZonePolicy.keepsUnlocked(zone: nil, status: status), "No implicit access to a session")
    check(!SafeZonePolicy.keepsDisplayAwake(zone: nil, status: status), "No implicit display assertion")
}

for lock in [false, true] {
    for unlock in [false, true] {
        for display in [false, true] {
            let setting = SafeZone(latitude: 0, longitude: 0, accuracy: 25, lockInside: lock,
                                   keepUnlocked: unlock, keepDisplayAwake: display)
            check(setting.isValid == (!lock || (!unlock && !display)), "Only lock-inside conflicts with opt-ins")
            for status in statuses {
                let inside = !lock && status == .inside
                check(SafeZonePolicy.suppressesLock(zone: setting, status: status) == inside,
                      "Only confirmed presence in an eligible zone suppresses locking")
                check(SafeZonePolicy.keepsUnlocked(zone: setting, status: status) == (inside && unlock),
                      "Display preference cannot grant or revoke session access")
                check(SafeZonePolicy.keepsDisplayAwake(zone: setting, status: status) == (inside && display),
                      "Session preference cannot grant or revoke display wake")
            }
        }
    }
}
print("SafeZone: \(checks) checks passed")
