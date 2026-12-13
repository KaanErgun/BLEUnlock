import Foundation

// Only the platform boundary is stubbed; AppRuntimeMethods.swift contains production method bodies.
struct TestLogger {
    func info(_ message: String) {}
    func error(_ message: String) {}
}
let lockLogger = TestLogger()
let unlockLogger = TestLogger()
var wakeRequests = 0
func wakeDisplay() -> Int { wakeRequests += 1; return 0 }
func checkUpdate() {}
var postEventAccessGranted = false
var postEventPreflights = 0
var postEventRequests = 0
func CGPreflightPostEventAccess() -> Bool {
    postEventPreflights += 1
    return postEventAccessGranted
}
@discardableResult
func CGRequestPostEventAccess() -> Bool {
    postEventRequests += 1
    return postEventAccessGranted
}

final class TestPreferences {
    var values: [String: Any] = ["wakeOnProximity": true]
    func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    func set(_ value: Any, forKey key: String) { values[key] = value }
}
final class TestBLE {
    let UNLOCK_DISABLED = 1
    let LOCK_DISABLED = -100
    var presence = true
    var unlockRSSI = -40
    var lockRSSI = -70
}
final class NSMenuItem {
    enum State { case on, off }
    var state = State.on
    var tag = 0
}
final class TestApplication {
    enum Policy { case regular }
    func setActivationPolicy(_ policy: Policy) {}
}
let NSApp = TestApplication()
final class NSUserNotificationCenter {
    static let `default` = NSUserNotificationCenter()
    func removeDeliveredNotification(_ notification: Int) {}
}

struct PostedEvent {
    let key: Int
    let down: Bool
    let text: [UInt16]
}
var postedEvents: [PostedEvent] = []
var eventSourceAvailable = true
var eventCreationFailureAt: Int?
var eventCreations = 0
final class CGEventSource {
    enum State { case hidSystemState }
    init?(stateID: State) { if !eventSourceAvailable { return nil } }
}
final class CGEvent {
    enum Tap { case cghidEventTap }
    let key: Int
    let down: Bool
    var text: [UInt16] = []
    init?(keyboardEventSource: CGEventSource, virtualKey: Int, keyDown: Bool) {
        eventCreations += 1
        if eventCreations == eventCreationFailureAt { return nil }
        key = virtualKey
        down = keyDown
    }
    func keyboardSetUnicodeString(stringLength: Int, unicodeString: UnsafePointer<UInt16>) {
        text = Array(UnsafeBufferPointer(start: unicodeString, count: stringLength))
    }
    func post(tap: Tap) { postedEvents.append(PostedEvent(key: key, down: down, text: text)) }
}

final class AppRuntime {
    var panelChanged: (() -> Void)?
    var wakeTimer: Timer?
    var wakeAttempts = 0
    var displaySleep = true
    var systemSleep = false
    var manualLock = false
    var unlockedAt = 0.0
    var userNotification: Int?
    var lockAnswers: [Bool] = []
    var defaultLocked = true
    var lockQueries = 0
    var unlockCalls = 0
    var lockCalls = 0
    let prefs = TestPreferences()
    let ble = TestBLE()
    func isScreenLocked() -> Bool {
        lockQueries += 1
        return lockAnswers.isEmpty ? defaultLocked : lockAnswers.removeFirst()
    }
    func tryUnlockScreen() { unlockCalls += 1 }
    func pauseNowPlaying() {}
    func playNowPlaying() {}
    func lockOrSaveScreen() { lockCalls += 1 }
    func notifyUser(_ reason: String) {}
    func runScript(_ reason: String) {}
}

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}
func startedApp() -> AppRuntime {
    wakeRequests = 0
    let app = AppRuntime()
    app.startWakeAttempts()
    check(wakeRequests == 1 && app.wakeAttempts == 1, "wake immediately")
    check(app.wakeTimer?.isValid == true, "wake retry timer exists")
    return app
}

do {
    let app = startedApp()
    let timer = app.wakeTimer!
    check(timer.timeInterval == 5, "five-second retry interval")
    timer.fire()
    check(wakeRequests == 2 && app.wakeAttempts == 2, "first retry")
    check(timer.isValid, "one retry remains")
    timer.fire()
    check(wakeRequests == 3, "three total wake requests")
    check(app.wakeTimer == nil && !timer.isValid && app.wakeAttempts == 0, "retry budget cancels timer")
    timer.fire()
    check(wakeRequests == 3, "invalidated timer cannot retry")
}
do {
    let app = startedApp()
    let oldTimer = app.wakeTimer!
    app.startWakeAttempts()
    check(!oldTimer.isValid && app.wakeTimer !== oldTimer, "replacement invalidates old timer")
    oldTimer.fire()
    check(wakeRequests == 2 && app.wakeAttempts == 1, "replacement has one independent request")
    app.cancelWakeAttempts()
}

let blockers: [(String, (AppRuntime) -> Void)] = [
    ("display awake", { $0.displaySleep = false }),
    ("system asleep", { $0.systemSleep = true }),
    ("manual lock", { $0.manualLock = true }),
    ("absent", { $0.ble.presence = false }),
    ("unlock disabled", { $0.ble.unlockRSSI = $0.ble.UNLOCK_DISABLED }),
    ("wake disabled", { $0.prefs.set(false, forKey: "wakeOnProximity") }),
]
for (name, block) in blockers {
    wakeRequests = 0
    let app = AppRuntime()
    block(app)
    app.startWakeAttempts()
    check(wakeRequests == 0 && app.wakeTimer == nil, "initial wake blocked: \(name)")

    let retryApp = startedApp()
    let timer = retryApp.wakeTimer!
    block(retryApp)
    timer.fire()
    check(wakeRequests == 1 && retryApp.wakeTimer == nil && !timer.isValid, "retry blocked: \(name)")
}

let cancellations: [(String, (AppRuntime) -> Void)] = [
    ("presence lost", { $0.ble.presence = false; $0.updatePresence(presence: false, reason: "test") }),
    ("display woke", { $0.onDisplayWake() }),
    ("system sleep", { $0.onSystemSleep() }),
    ("unlock notification", { $0.onUnlock() }),
    ("wake toggle", { $0.toggleWakeOnProximity(NSMenuItem()) }),
    ("unlock disabled", { app in
        let item = NSMenuItem()
        item.tag = app.ble.UNLOCK_DISABLED
        app.setUnlockRSSI(item)
    }),
    ("manual lock", { $0.defaultLocked = false; $0.lockNow() }),
    ("manual lock already locked", { $0.lockNow() }),
]
for (name, cancel) in cancellations {
    let app = startedApp()
    let timer = app.wakeTimer!
    cancel(app)
    check(app.wakeTimer == nil && !timer.isValid && app.wakeAttempts == 0, "lifecycle cancellation: \(name)")
    timer.fire()
    check(wakeRequests == 1, "no wake after lifecycle cancellation: \(name)")
}
do {
    wakeRequests = 0
    let app = AppRuntime()
    app.updatePresence(presence: true, reason: "test")
    check(wakeRequests == 1 && app.unlockCalls == 1, "presence arrival starts wake and unlock paths")
    app.onDisplayWake()
    check(!app.displaySleep && app.unlockCalls == 2, "display wake retries unlock after cancellation")
}

func keyApp(_ lockAnswers: [Bool]) -> AppRuntime {
    postedEvents = []
    eventSourceAvailable = true
    eventCreationFailureAt = nil
    eventCreations = 0
    let app = AppRuntime()
    app.lockAnswers = lockAnswers
    return app
}
let syntheticText = String(repeating: "x", count: 21)
for (answers, expectedEvents, label) in [
    ([false], 0, "before first chunk"),
    ([true, false], 2, "between chunks"),
    ([true, true, false], 4, "before Return"),
] {
    let app = keyApp(answers)
    check(!app.fakeKeyStrokes(syntheticText), "typing aborts \(label)")
    check(postedEvents.count == expectedEvents, "only authorized chunks posted \(label)")
    check(postedEvents.allSatisfy { $0.key == 49 }, "no Return after unlock \(label)")
    check(app.lockQueries == answers.count, "lock queried at boundary \(label)")
}
do {
    let app = keyApp([true, true, true])
    check(app.fakeKeyStrokes(syntheticText), "typing succeeds while locked")
    check(postedEvents.count == 6, "two Unicode event pairs and Return pair")
    check(postedEvents.filter { $0.down && $0.key == 49 }.flatMap { $0.text } == Array(syntheticText.utf16),
          "synthetic Unicode payload preserved")
    check(postedEvents.map { $0.down } == [true, false, true, false, true, false], "balanced key events")
    check(postedEvents.suffix(2).allSatisfy { $0.key == 52 }, "existing Return key preserved")
}
do {
    let app = keyApp([])
    eventSourceAvailable = false
    check(!app.fakeKeyStrokes(syntheticText) && postedEvents.isEmpty, "event source failure aborts")
}
for creation in [1, 2, 5, 6] {
    let app = keyApp([])
    eventCreationFailureAt = creation
    check(!app.fakeKeyStrokes(syntheticText), "event allocation failure aborts: \(creation)")
    check(postedEvents.count == (creation < 3 ? 0 : 4), "failed event pair is never partially posted")
}

for (label, unlockEnabled, wakeOnly, accessGranted, expectedPreflights, expectedRequests) in [
    ("unlock disabled", false, false, false, 0, 0),
    ("wake only", true, true, false, 0, 0),
    ("access already granted", true, false, true, 1, 0),
    ("access required", true, false, false, 1, 1),
] {
    let app = keyApp([])
    if !unlockEnabled { app.ble.unlockRSSI = app.ble.UNLOCK_DISABLED }
    app.prefs.set(wakeOnly, forKey: "wakeWithoutUnlocking")
    postEventAccessGranted = accessGranted
    postEventPreflights = 0
    postEventRequests = 0
    app.checkAccessibility()
    check(postEventPreflights == expectedPreflights, "access preflight: \(label)")
    check(postEventRequests == expectedRequests, "access request: \(label)")
    check(postedEvents.isEmpty && eventCreations == 0, "permission check never synthesizes keys: \(label)")
}
print("AppRuntime: \(checks) checks passed (extracted production methods; platform stubs)")
