import CoreLocation
import Foundation

// No CLLocationManager is created. Only the coordinates and distance calculation use Core Location.
final class TestZoneSource: ZoneSource {
    var authorized = true
    var received: ((CLLocation?) -> Void)?
    var authorizationChanged: (() -> Void)?
    var requests: [Bool] = []
    var stops = 0
    var now = Date(timeIntervalSince1970: 1_800_000_000)

    func request(mayPrompt: Bool) { requests.append(mayPrompt) }
    func stop() { stops += 1 }

    func authorize(_ value: Bool) {
        authorized = value
        authorizationChanged?()
    }

    func fix(latitude: Double = 0, longitude: Double = 0, accuracy: Double = 10,
             age: Double = 0) -> CLLocation {
        CLLocation(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                   altitude: 0, horizontalAccuracy: accuracy, verticalAccuracy: -1,
                   timestamp: now.addingTimeInterval(-age))
    }
}

typealias Capture = SafeZoneMonitor.CaptureResult

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

let zone = SafeZone(latitude: 0, longitude: 0, accuracy: 10)
let lockInside = SafeZone(latitude: 0, longitude: 0, accuracy: 10, lockInside: true)

func withMonitor(_ initial: SafeZone? = nil, stored: Data? = nil,
                 requestTimeout: TimeInterval = 30,
                 test: (SafeZoneMonitor, TestZoneSource, UserDefaults) throws -> Void) throws {
    let suite = "BLEUnlock.SafeZoneMonitor.Tests." + UUID().uuidString
    guard let prefs = UserDefaults(suiteName: suite) else { fatalError("Cannot create test suite") }
    defer { prefs.removePersistentDomain(forName: suite) }
    if let initial = initial { try SafeZoneStore.save(initial, to: prefs) }
    if let stored = stored { prefs.set(stored, forKey: "safeZone.v1") }
    let source = TestZoneSource()
    let monitor = SafeZoneMonitor(prefs: prefs, source: source, requestTimeout: requestTimeout,
                                  now: { source.now })
    check(source.requests.isEmpty, "Construction must not request a location")
    monitor.resume()
    try test(monitor, source, prefs)
}

try withMonitor { monitor, source, prefs in
    source.authorize(false)
    check(source.requests.isEmpty && monitor.status == .unconfigured, "No automatic request without a zone")
    check(!monitor.suppressesLock && monitor.location == nil, "Fresh installation locks normally")

    var completions: [Capture] = []
    var candidate: CLLocation?
    func capture() {
        monitor.useCurrentLocation { result in
            if case .located(let location) = result { candidate = location } else { candidate = nil }
            completions.append(result)
        }
    }
    capture()
    check(source.requests == [true], "Only user action may trigger a permission prompt")
    source.authorize(false)
    check(completions == [.denied] && candidate == nil, "Permission denied during capture")
    source.authorize(true)
    check(source.requests == [true], "Permission restoration alone cannot start tracking without a zone")

    capture()
    let beforeCancel = source.stops
    monitor.cancelCapture()
    source.received?(source.fix())
    check(source.stops > beforeCancel && completions == [.denied], "Discard callbacks after cancellation")
    check(monitor.location == nil && monitor.zone == nil, "Cancel leaves no candidate or saved zone")

    capture()
    source.received?(source.fix(accuracy: -1))
    check(completions.last == .unavailable && candidate == nil, "Invalid capture is not a usable center")
    capture()
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(candidate != nil && monitor.zone == nil && !monitor.suppressesLock, "Preview does not activate a zone")
    check(try SafeZoneStore.load(from: prefs) == nil, "Preview is not persisted")
    monitor.cancelCapture()
    check(monitor.location == nil && monitor.status == .unconfigured, "Closing the preview clears the location")

    capture()
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    guard let center = candidate else { fatalError("Missing synthetic center") }
    try monitor.save(SafeZone(latitude: center.coordinate.latitude, longitude: center.coordinate.longitude,
                              accuracy: center.horizontalAccuracy))
    check(try SafeZoneStore.load(from: prefs) == zone, "Persist only the confirmed center")
    check(source.requests.last == false, "Save requests a silent refresh")
    source.received?(source.fix())
    check(monitor.status == .inside && monitor.suppressesLock, "A confirmed center suppresses auto-lock by default")
}

try withMonitor(zone) { monitor, source, prefs in
    monitor.resume()
    check(source.requests == [false], "One silent request on startup")
    check(monitor.status == .checking && !monitor.suppressesLock, "Wait for a verified fix")
    source.received?(source.fix(accuracy: 200))
    check(monitor.status == .inside && monitor.distance == 0, "Accuracy circle touches the radius from inside")
    source.now.addTimeInterval(1)
    source.received?(source.fix(longitude: 0.002, accuracy: 40))
    check(monitor.status == .uncertain && !monitor.suppressesLock, "Accuracy circle overlaps the boundary")
    source.now.addTimeInterval(1)
    source.received?(source.fix(longitude: 0.002))
    check(monitor.status == .outside && !monitor.suppressesLock, "Confirmed outside")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    monitor.useCurrentLocation { _ in fatalError("Cancelled editor received a candidate") }
    monitor.cancelCapture()
    source.now.addTimeInterval(1)
    source.received?(source.fix(longitude: 0.01))
    check(monitor.zone == zone && monitor.status == .outside, "Cancelling the editor preserves active tracking")

    source.now.addTimeInterval(1)
    source.received?(source.fix())
    let count = source.requests.count
    try monitor.save(lockInside)
    check(!monitor.suppressesLock && monitor.location == nil, "Enabling locking discards the cached fix")
    source.received?(source.fix())
    source.authorize(true)
    check(source.requests.count == count && monitor.location == nil, "No tracking while locking is enabled")
    try monitor.save(zone)
    check(source.requests.count == count + 1 && source.requests.last == false, "Resume silent tracking")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.suppressesLock, "New measurement restores the exception")

    try monitor.save(nil)
    source.received?(source.fix())
    check(try SafeZoneStore.load(from: prefs) == nil, "Delete the persisted zone")
    check(monitor.zone == nil && monitor.location == nil && monitor.distance == nil, "Delete the in-memory location")
    check(monitor.status == .unconfigured && !monitor.suppressesLock, "Late callback cannot restore deleted zone")
}

try withMonitor(lockInside) { monitor, source, _ in
    check(source.requests.isEmpty && !monitor.suppressesLock, "No startup request when inside locking is enabled")
    monitor.suspend()
    monitor.resume()
    check(source.requests.isEmpty, "No wake request when tracking is unnecessary")
}

try withMonitor(zone) { monitor, source, _ in
    let unusable: [() -> CLLocation?] = [
        { nil }, { source.fix(accuracy: -1) }, { source.fix(accuracy: .nan) },
        { source.fix(latitude: 91) }, { source.fix(longitude: -181) },
        { source.fix(age: -1) }, { source.fix(age: 120) }
    ]
    for bad in unusable {
        source.now.addTimeInterval(1)
        source.received?(source.fix())
        check(monitor.suppressesLock, "Valid fix before failure")
        source.now.addTimeInterval(1)
        source.received?(bad())
        check(monitor.status == .unavailable && !monitor.suppressesLock && monitor.location == nil,
              "Unusable fix removes previous exception")
    }
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    source.now.addTimeInterval(119.99)
    check(monitor.suppressesLock, "Fresh until the expiry instant")
    source.now.addTimeInterval(0.01)
    check(monitor.status == .unavailable && !monitor.suppressesLock, "Expiry is enforced even before timer delivery")

    let beforeRevocation = source.fix()
    source.received?(beforeRevocation)
    source.now.addTimeInterval(5)
    source.authorize(false)
    check(monitor.status == .denied && !monitor.suppressesLock && monitor.location == nil, "Permission revoked")
    source.received?(source.fix())
    check(monitor.status == .denied && !monitor.suppressesLock, "Ignore callbacks while unauthorized")
    source.authorize(true)
    check(source.requests == [false, false] && monitor.status == .checking, "Permission restored without a new prompt")
    source.received?(beforeRevocation)
    check(monitor.status == .unavailable && !monitor.suppressesLock, "Reject cached location from before revocation")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.suppressesLock, "Fresh location after permission restoration")
}

try withMonitor(zone) { monitor, source, _ in
    let earlierCenter = source.fix()
    source.received?(earlierCenter)
    source.now.addTimeInterval(2)
    source.received?(source.fix(longitude: 0.01))
    check(monitor.status == .outside, "Latest location confirms departure")
    source.received?(earlierCenter)
    check(monitor.status == .unavailable && !monitor.suppressesLock, "An older fix cannot reverse a departure")
    source.received?(earlierCenter)
    check(monitor.location == nil && !monitor.suppressesLock, "A rejected fix cannot lower the timestamp cutoff")
    source.now.addTimeInterval(2)
    source.received?(source.fix())
    check(monitor.suppressesLock, "A genuinely newer center measurement can confirm reentry")
}

try withMonitor(zone) { monitor, source, _ in
    let old = source.fix()
    source.received?(old)
    var results: [Capture] = []
    monitor.useCurrentLocation { results.append($0) }
    monitor.suspend()
    check(results == [.unavailable] && !monitor.suppressesLock, "Sleep cancels capture and suspends exception")
    source.received?(source.fix())
    let requests = source.requests
    monitor.useCurrentLocation { results.append($0) }
    check(source.requests == requests && results == [.unavailable, .unavailable], "No requests during sleep")
    check(monitor.location == nil, "No location retained during sleep")

    source.now.addTimeInterval(15)
    monitor.resume()
    check(source.requests == requests + [false] && !monitor.suppressesLock, "Wake triggers one silent refresh")
    source.received?(old)
    check(monitor.location == nil && !monitor.suppressesLock, "A recent pre-sleep fix is invalid on wake")
    source.received?(source.fix(age: 1))
    check(!monitor.suppressesLock, "A fix from the sleep interval is invalid")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.suppressesLock, "Post-wake measurement restores the exception")
}

try withMonitor(stored: Data("invalid".utf8)) { monitor, source, _ in
    check(source.requests.isEmpty && monitor.invalidRecord && monitor.status == .invalid, "Malformed data is visible")
    check(!monitor.suppressesLock, "Corrupt data cannot suppress locking")
    try monitor.save(zone)
    check(!monitor.invalidRecord && monitor.status == .checking, "Saving a new zone repairs malformed data")
    source.received?(source.fix())
    check(monitor.suppressesLock, "Repaired zone works after a fresh fix")
}

try withMonitor(zone) { monitor, source, _ in
    var changes = 0
    var editorChanges = 0
    monitor.changed = { changes += 1 }
    monitor.editorChanged = { editorChanges += 1 }
    // The real run-loop timer must notify both observers even without a subsequent fix.
    source.received?(source.fix(age: 119.9))
    check(monitor.suppressesLock, "Recent enough for a short-lived exception")
    let count = changes
    let editorCount = editorChanges
    let deadline = Date().addingTimeInterval(1)
    while monitor.location != nil && Date() < deadline {
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }
    check(monitor.location == nil && monitor.status == .unavailable && !monitor.suppressesLock, "Expiry clears the fix")
    check(changes > count && editorChanges > editorCount, "Expiry reaches lock and editor observers")
}

try withMonitor(zone) { monitor, source, _ in
    // Use a fixed synthetic clock and redeliver a cached fix faster than its remaining lifetime.
    let repeated = source.fix(age: 119.9)
    source.received?(repeated)
    let deadline = Date().addingTimeInterval(1)
    while monitor.location != nil && Date() < deadline {
        source.received?(repeated)
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }
    check(monitor.status == .unavailable && !monitor.suppressesLock,
          "Duplicates never extend the original expiry timer")
    source.received?(repeated)
    check(monitor.location == nil, "A duplicate cannot revive an expired fix")
}

// Let real request timers run while keeping the age of every synthetic fix constant.
let shortTimeout: TimeInterval = 0.02
func passRequestDeadline() {
    RunLoop.main.run(until: Date().addingTimeInterval(4 * shortTimeout))
}

for authorized in [false, true] {
    try withMonitor(requestTimeout: shortTimeout) { monitor, source, prefs in
        source.authorized = authorized
        var results: [Capture] = []
        var candidate: CLLocation?
        func capture() {
            monitor.useCurrentLocation { result in
                if case .located(let sample) = result { candidate = sample } else { candidate = nil }
                results.append(result)
            }
        }
        let previousStops = source.stops
        capture()
        check(source.requests == [true] && results.isEmpty, "Explicit request waits for a permission or location reply")
        passRequestDeadline()
        check(results == [.timedOut] && candidate == nil, "An unanswered request must finish without a candidate")
        check(source.stops > previousStops, "Timeout stops the pending source")
        let timeoutStops = source.stops
        source.authorize(true)
        source.received?(source.fix())
        check(results == [.timedOut] && candidate == nil && monitor.location == nil, "Ignore late permission and fix")
        check(source.requests == [true], "A timed-out permission request cannot restart itself")
        check(try SafeZoneStore.load(from: prefs) == nil, "Timeout must not create a saved center")

        capture()
        check(source.requests == [true, true], "The next user request can start")
        source.now.addTimeInterval(1)
        let fresh = source.fix()
        source.received?(fresh)
        check(results == [.timedOut, .located(fresh)] && candidate != nil, "A fresh request succeeds after timeout")
        passRequestDeadline()
        check(results.count == 2 && source.stops == timeoutStops && monitor.location != nil,
              "Successful completion invalidates its timer")
    }
}

try withMonitor(requestTimeout: shortTimeout) { monitor, source, _ in
    var results: [Capture] = []
    source.authorized = false
    monitor.useCurrentLocation { results.append($0) }
    source.authorize(false)
    passRequestDeadline()
    check(results == [.denied] && source.requests == [true], "Explicit denial cannot turn into a timeout")

    monitor.useCurrentLocation { results.append($0) }
    monitor.cancelCapture()
    let stops = source.stops
    source.authorize(true)
    source.received?(source.fix())
    passRequestDeadline()
    check(results == [.denied] && source.stops == stops, "Cancelled capture has no late completion or pending timer")
    check(monitor.location == nil && !monitor.suppressesLock, "Cancelled draft receives no location")

    source.authorized = false
    monitor.useCurrentLocation { results.append($0) }
    source.authorize(true)
    check(source.requests.suffix(2) == [true, false], "Granting access resumes the request without a second prompt")
    source.now.addTimeInterval(1)
    let fresh = source.fix()
    source.received?(fresh)
    passRequestDeadline()
    check(results == [.denied, .located(fresh)], "Permission and fix complete a single user request")
}

try withMonitor(zone, requestTimeout: shortTimeout) { monitor, source, _ in
    var updates = 0
    monitor.changed = { updates += 1 }
    check(source.requests == [false], "Refresh of a saved zone must be silent")
    passRequestDeadline()
    check(source.stops > 0 && monitor.status == .timedOut, "Silent request has its own deadline")
    // MacZoneSource drops its manager on stop, so it cannot report authorization at this point.
    source.authorized = false
    check(monitor.status == .timedOut, "The stopped source must not turn a timeout into a denial")
    source.authorized = true
    check(updates > 0 && !monitor.suppressesLock, "A silent timeout publishes the lock decision")
    check(source.requests == [false], "Do not prompt or loop after a silent timeout")

    var results: [Capture] = []
    monitor.useCurrentLocation { results.append($0) }
    check(source.requests.last == true, "Explicit retry is allowed while tracking")
    source.now.addTimeInterval(1)
    let earlierFix = source.fix()
    source.received?(earlierFix)
    check(results == [.located(earlierFix)] && monitor.suppressesLock, "Tracking recovers after a successful retry")
    monitor.useCurrentLocation { results.append($0) }
    source.now.addTimeInterval(15)
    passRequestDeadline()
    check(results == [.located(earlierFix), .timedOut], "Tracking does not leave the editor waiting indefinitely")
    check(monitor.location == nil && !monitor.suppressesLock, "Timeout revokes even a recently confirmed exception")
    check(monitor.zone == zone, "A timed-out edit does not remove the saved zone")

    // A new manager can return the previous center from cache, even within the two-minute age limit.
    monitor.useCurrentLocation { results.append($0) }
    source.received?(earlierFix)
    check(results.last == .unavailable && monitor.location == nil && !monitor.suppressesLock,
          "A pre-timeout location cannot reinstate the lock exception on retry")
    source.now.addTimeInterval(1)
    monitor.useCurrentLocation { results.append($0) }
    let newFix = source.fix()
    source.received?(newFix)
    check(results.last == .located(newFix) && monitor.suppressesLock, "Only fresh evidence restores the exception")
}

try withMonitor(zone, requestTimeout: shortTimeout) { monitor, source, _ in
    var results: [Capture] = []
    monitor.useCurrentLocation { results.append($0) }
    monitor.suspend()
    let stops = source.stops
    source.received?(source.fix())
    passRequestDeadline()
    check(results == [.unavailable] && source.stops == stops, "Sleep cancels the request and its timer exactly once")
    check(monitor.location == nil && !monitor.suppressesLock, "Ignore late callbacks during sleep")
    monitor.resume()
    check(source.requests.last == false, "Resume requests a silent fix")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    passRequestDeadline()
    check(monitor.suppressesLock && monitor.status == .inside, "Successful silent refresh cancels the deadline")
}

let combined = SafeZone(latitude: 0, longitude: 0, accuracy: 10, keepUnlocked: true, keepDisplayAwake: true)
func checkNoAccess(_ monitor: SafeZoneMonitor, _ reason: String) {
    check(!monitor.keepsUnlocked && !monitor.canUnlockHere && !monitor.keepsDisplayAwake
          && monitor.keepAwakeSeconds == 0, reason)
}

for initial in [nil, zone, lockInside] as [SafeZone?] {
    try withMonitor(initial) { monitor, source, _ in
        source.received?(source.fix())
        let requests = source.requests
        monitor.refreshForUnlock()
        check(source.requests == requests, "Do not request a location to unlock without explicit opt-in")
        checkNoAccess(monitor, "Default and lock-inside settings cannot grant access")
        if initial == zone {
            check(monitor.suppressesLock, "The original lock exception remains independent of session access")
        }
    }
}

let previousZone = Data(#"{"latitude":0,"longitude":0,"accuracy":10,"radius":200,"lockInside":false,"keepUnlocked":true}"#.utf8)
try withMonitor(stored: previousZone) { monitor, source, prefs in
    source.received?(source.fix())
    check(monitor.keepsUnlocked && monitor.canUnlockHere, "Keep the existing session opt-in")
    check(!monitor.keepsDisplayAwake && monitor.keepAwakeSeconds == 0, "No implicit display wake for old records")
    check(prefs.data(forKey: "safeZone.v1") == previousZone, "Activation leaves the old record intact")
}

for unlock in [false, true] {
    for display in [false, true] {
        let setting = SafeZone(latitude: 0, longitude: 0, accuracy: 10,
                               keepUnlocked: unlock, keepDisplayAwake: display)
        try withMonitor(setting) { monitor, source, _ in
            checkNoAccess(monitor, "Both opt-ins require a verified measurement")
            source.received?(source.fix(age: 3))
            check(monitor.suppressesLock, "All four configurations preserve the lock exception")
            check(monitor.keepsUnlocked == unlock && monitor.canUnlockHere == unlock,
                  "Only the session opt-in permits unlock")
            check(monitor.keepsDisplayAwake == display && monitor.keepAwakeSeconds == (display ? 117 : 0),
                  "Only the display opt-in enables a bounded assertion")
            source.now.addTimeInterval(8)
            check(monitor.keepsUnlocked == unlock && !monitor.canUnlockHere, "Older evidence cannot open a session")
            check(monitor.keepsDisplayAwake == display && monitor.keepAwakeSeconds == (display ? 109 : 0),
                  "Display lifetime is independent of the ten-second window")
            let requests = source.requests
            monitor.refreshForUnlock()
            check(source.requests == (unlock ? requests + [false] : requests), "Display preference cannot trigger unlock refresh")
            source.received?(source.fix(longitude: 0.01))
            checkNoAccess(monitor, "Leaving the zone revokes both opt-ins")
        }
    }
}

try withMonitor(combined) { monitor, source, _ in
    source.received?(source.fix())
    try monitor.save(SafeZone(latitude: 0, longitude: 0, accuracy: 10, keepDisplayAwake: true))
    check(!monitor.keepsUnlocked && !monitor.canUnlockHere && monitor.keepsDisplayAwake,
          "Disabling session access leaves display wake intact")
    try monitor.save(SafeZone(latitude: 0, longitude: 0, accuracy: 10, keepUnlocked: true))
    check(monitor.keepsUnlocked && monitor.canUnlockHere && !monitor.keepsDisplayAwake && monitor.keepAwakeSeconds == 0,
          "Disabling display wake removes its assertion without revoking approved session access")
}

try withMonitor(combined) { monitor, source, _ in
    checkNoAccess(monitor, "The saved setting alone is not proof of proximity")
    monitor.refreshForUnlock()
    check(source.requests == [false], "Reuse an outstanding startup request without prompting")
    source.received?(source.fix())
    check(monitor.keepsUnlocked && monitor.suppressesLock && monitor.canUnlockHere, "Fresh evidence at center")
    check(monitor.keepAwakeSeconds == 120, "Never extend sleep prevention beyond the sample lifetime")
    source.now.addTimeInterval(10)
    check(monitor.canUnlockHere && monitor.keepAwakeSeconds == 110, "Ten-second unlock boundary is inclusive")
    source.now.addTimeInterval(0.25)
    check(!monitor.canUnlockHere && monitor.keepsUnlocked && monitor.keepAwakeSeconds == 109.75,
          "Keeping a session awake does not grant permission to open it")
    monitor.refreshForUnlock()
    monitor.refreshForUnlock()
    check(source.requests == [false, false], "Repeated lock events share one silent request")
    source.now.addTimeInterval(2)
    source.received?(source.fix(age: 11))
    check(monitor.keepsUnlocked && !monitor.canUnlockHere, "A cached reply cannot authorize opening a session")
    monitor.refreshForUnlock()
    source.received?(source.fix())
    check(monitor.canUnlockHere && monitor.keepAwakeSeconds == 120, "Fresh evidence restores access")
    source.now.addTimeInterval(119.75)
    check(monitor.keepAwakeSeconds == 0.25 && !monitor.canUnlockHere, "Fractional remaining time is never rounded up")
    source.now.addTimeInterval(0.25)
    checkNoAccess(monitor, "A stale sample must not keep the system awake even before timer delivery")
    source.received?(source.fix())
    source.now.addTimeInterval(-1)
    checkNoAccess(monitor, "Backward clock adjustments invalidate a now-future fix")
}

try withMonitor(combined) { monitor, source, _ in
    let invalid: [() -> CLLocation?] = [
        { nil }, { source.fix(accuracy: -1) }, { source.fix(accuracy: .nan) },
        { source.fix(latitude: 91) }, { source.fix(age: -1) }, { source.fix(age: 120) },
        { source.fix(longitude: 0.002, accuracy: 40) }, { source.fix(longitude: 0.01) }
    ]
    for fix in invalid {
        source.now.addTimeInterval(1)
        source.received?(source.fix())
        check(monitor.canUnlockHere, "Fresh evidence before invalidation")
        source.now.addTimeInterval(1)
        source.received?(fix())
        checkNoAccess(monitor, "Outside, uncertain, expired, or malformed evidence revokes access")
    }
    let requests = source.requests
    monitor.refreshForUnlock()
    monitor.refreshForUnlock()
    check(source.requests == requests + [false], "Even outside the zone, one silent fix can confirm reentry")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.canUnlockHere, "A new fix confirms reentry")
    let old = source.fix()
    source.now.addTimeInterval(1)
    source.authorize(false)
    checkNoAccess(monitor, "Revocation takes effect immediately")
    monitor.refreshForUnlock()
    check(!source.requests.contains(true), "A lock event must not prompt for permission")
    source.received?(source.fix())
    checkNoAccess(monitor, "Ignore fixes while unauthorized")
    source.authorize(true)
    source.received?(old)
    checkNoAccess(monitor, "Reject pre-revocation evidence")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.canUnlockHere, "Authorization and a new fix restore access")

    let beforeSleep = source.fix()
    monitor.suspend()
    checkNoAccess(monitor, "System sleep cancels all zone privileges")
    let beforeResume = source.requests
    monitor.refreshForUnlock()
    check(beforeResume == source.requests, "No silent request during system sleep")
    source.now.addTimeInterval(2)
    monitor.resume()
    checkNoAccess(monitor, "Wake must not reuse a previous measurement")
    source.received?(beforeSleep)
    checkNoAccess(monitor, "Even a two-second-old sample from before sleep is invalid")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.canUnlockHere, "A post-wake sample restores access")
    try monitor.save(zone)
    checkNoAccess(monitor, "Removing opt-in revokes access immediately")
}

try withMonitor(combined, requestTimeout: shortTimeout) { monitor, source, _ in
    source.received?(source.fix())
    var results: [Capture] = []
    monitor.useCurrentLocation { results.append($0) }
    monitor.refreshForUnlock()
    check(source.requests == [false, true], "An unlock refresh must not preempt editor capture")
    let fresh = source.fix()
    source.received?(fresh)
    check(results == [.located(fresh)] && monitor.canUnlockHere, "Editor capture completes once")
    monitor.refreshForUnlock()
    passRequestDeadline()
    check(monitor.status == .timedOut, "An unanswered unlock refresh also has a deadline")
    checkNoAccess(monitor, "Timeout revokes the earlier fix even if its age is within bounds")
}

try withMonitor(combined) { monitor, source, _ in
    let cached = source.fix()
    source.received?(cached)
    source.now.addTimeInterval(2)
    monitor.refreshForUnlock()
    source.received?(nil)
    checkNoAccess(monitor, "Every request failure revokes prior authorization")
    check(!monitor.suppressesLock, "Failure restores normal locking immediately")
    monitor.refreshForUnlock()
    source.received?(cached)
    checkNoAccess(monitor, "A fresh-looking pre-error cache cannot unlock")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.canUnlockHere, "Only a post-error measurement can restore access")
}

for outsideFirst in [true, false] {
    try withMonitor(combined) { monitor, source, _ in
        let center = source.fix()
        let outside = source.fix(longitude: 0.01)
        source.received?(outsideFirst ? outside : center)
        source.received?(outsideFirst ? center : outside)
        checkNoAccess(monitor, "Equal timestamps with inconsistent locations revoke access in either order")
        check(monitor.status == .unavailable && !monitor.suppressesLock, "Do not choose between conflicting fixes")
        source.received?(center)
        checkNoAccess(monitor, "Replaying either side of a conflict cannot resolve it")
        source.now.addTimeInterval(1)
        source.received?(source.fix())
        check(monitor.canUnlockHere, "A newer fix resolves the conflict")
        source.received?(source.fix(accuracy: 300))
        checkNoAccess(monitor, "Conflicting accuracy at one timestamp cannot authorize access")
    }
}

try withMonitor(combined) { monitor, source, _ in
    source.received?(source.fix())
    source.now.addTimeInterval(1)
    source.authorize(false)
    source.now.addTimeInterval(1)
    let unauthorized = source.fix()
    source.now.addTimeInterval(1)
    source.authorize(true)
    source.received?(unauthorized)
    checkNoAccess(monitor, "A cached fix from the revoked interval is not new evidence")
    source.now.addTimeInterval(1)
    source.received?(source.fix())
    check(monitor.canUnlockHere(after: 0.5), "Fresh authorized evidence covers the submission delay")
}

try withMonitor(combined) { monitor, source, _ in
    let sample = source.fix()
    source.received?(sample)
    source.now.addTimeInterval(9.5)
    check(monitor.canUnlockHere(after: 0.5), "A submission at exactly ten seconds is valid")
    source.now.addTimeInterval(0.3)
    source.received?(sample)
    check(monitor.canUnlockHere && !monitor.canUnlockHere(after: 0.5),
          "Repeating a 9.8-second sample cannot make it valid after the delay")
    monitor.refreshForUnlock()
    monitor.refreshForUnlock()
    check(source.requests == [false, false], "Coalesce refreshes while waiting for a newer fix")
    source.received?(source.fix())
    check(monitor.canUnlockHere(after: 0.5), "A genuinely new fix covers the delay")
}

try withMonitor(combined) { monitor, source, prefs in
    var results: [Capture] = []
    for age in [119.9, 10.01] {
        monitor.useCurrentLocation { results.append($0) }
        source.received?(source.fix(age: age))
        check(results.last == .unavailable && monitor.location == nil, "Decline a stale center candidate")
        checkNoAccess(monitor, "A stale center candidate must not activate an exception")
        source.now.addTimeInterval(20)
    }
    monitor.useCurrentLocation { results.append($0) }
    let outside = source.fix(longitude: 0.01, age: 10)
    source.received?(outside)
    check(results.last == .located(outside) && monitor.status == .outside,
          "A fresh candidate outside the saved zone is a capture, not an inside confirmation")
    check(try SafeZoneStore.load(from: prefs) == combined, "Capturing a new center never overwrites the saved zone")
}

print("SafeZoneMonitor: \(checks) checks passed (synthetic location source)")
