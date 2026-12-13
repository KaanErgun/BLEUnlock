import Foundation

// Only the platform boundary is stubbed; AppRuntimeMethods.swift contains production method bodies.
struct TestLogger {
    func info(_ message: String) {}
    func error(_ message: String) {}
}
extension String.StringInterpolation {
    enum Privacy { case `public` }
    mutating func appendInterpolation(_ value: String, privacy: Privacy) {}
}
let lockLogger = TestLogger()
let unlockLogger = TestLogger()
var wakeRequests = 0
var idleSeconds = 0.0
var displaySleepAllowed = true
var sleepRequests = 0
func zoneInputIdleSeconds() -> Double { idleSeconds }
func zoneDisplaySleepAllowed() -> Bool { displaySleepAllowed }
func requestZoneDisplaySleep() { sleepRequests += 1 }
var zoneDisplayCalls: [Double] = []
@discardableResult
func setZoneDisplayAwake(_ seconds: Double) -> Bool {
    zoneDisplayCalls.append(seconds)
    return true
}
func wakeDisplay() -> Int { wakeRequests += 1; return 0 }
func checkUpdate() {}
func sleepDisplay() { sleepRequests += 1 }
func t(_ key: String) -> String { key }
var postEventAccessGranted = true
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
    func object(forKey key: String) -> Any? { values[key] }
    func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    func set(_ value: Any, forKey key: String) { values[key] = value }
}
final class TestBLE {
    let UNLOCK_DISABLED = 1
    let LOCK_DISABLED = -100
    var state: ProximityState = .near
    var lastDecision: ProximityState = .unknown
    var presence: Bool {
        get { state == .near }
        set { state = newValue ? .near : .away }
    }
    var eligible = true
    var canUnlock: Bool { presence && eligible }
    var signalTimeout = 60.0
    var proximityTimeout = 5.0
    var thresholdRSSI = -70
    var unlockRSSI = -40
    var lockRSSI = -70
    var rule: DeviceRule?
    var thresholds: [String: DeviceThresholds] = [:]
    var starts = 0
    var suspensions = 0
    var resumes = 0
    func startMonitoring(_ rule: DeviceRule?, thresholds: [String: DeviceThresholds] = [:]) {
        self.rule = rule
        self.thresholds = thresholds
        starts += 1
        state = .unknown
        lastDecision = .unknown
    }
    func suspendMonitoring() {
        suspensions += 1
        state = .unknown
        lastDecision = .unknown
    }
    func resumeMonitoring() { resumes += 1 }
}
final class TestSafeZone {
    var suppressesLock = false
    var keepsDisplayAwake = false
    var remainingSeconds = 0.0
    var keepAwakeSeconds: Double { keepsDisplayAwake ? remainingSeconds : 0 }
    var keepsUnlocked = false
    var canUnlockHere = false
    var expiresBeforeSubmission = false
    func canUnlockHere(after delay: TimeInterval) -> Bool {
        canUnlockHere && !(expiresBeforeSubmission && delay >= 0.5)
    }
    var changed: (() -> Void)?
    var editorChanged: (() -> Void)?
    var refreshes = 0
    var suspensions = 0
    var resumes = 0
    func refreshForUnlock() { refreshes += 1 }
    func suspend() {
        suspensions += 1
        suppressesLock = false
        keepsUnlocked = false
        canUnlockHere = false
        keepsDisplayAwake = false
        remainingSeconds = 0
        changed?()
        editorChanged?()
    }
    func resume() { resumes += 1 }
}
final class NSMenu { var items: [NSMenuItem] = [] }
final class NSMenuItem {
    enum State { case on, off }
    var state = State.on
    var tag = 0
    var submenu: NSMenu?
    var isHidden = false
}
final class TestApplication {
    enum Policy { case regular, accessory }
    var policy: Policy = .accessory
    func setActivationPolicy(_ policy: Policy) { self.policy = policy }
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
    init?(keyboardEventSource: CGEventSource?, virtualKey: Int, keyDown: Bool) {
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
    var pendingUnlock: Timer?
    var zoneActive = false
    var zoneDisplayActive = false
    var zoneIdleTimer: Timer?
    var zoneSleepRequested = false
    var attemptedUnlock = false
    var credentialTimeout: Timer?
    var readingCredential: Bool { credentialTimeout != nil }
    var waitingBLEArrival = false
    var lockCycleActive = false
    var pendingLock: Timer?
    var pendingLockReason: String?
    var unlockVerification: Timer?
    var pendingUsesZone = false
    var zoneWakeRequested = false
    var sessionInactive = false
    var sessionActive = true
    func isCurrentConsoleSession() -> Bool { sessionActive }
    var systemWakeTimer: Timer?
    var ruleNames: [String: String] = [:]
    var lastRSSI: Int?
    var invalidRule = false
    var monitoredIDs: [UUID] { (ble.rule?.identifiers ?? []).compactMap(UUID.init(uuidString:)) }
    var deviceDict: [UUID: NSMenuItem] = [:]
    let mainMenu = NSMenu()
    let deviceMenu = NSMenu()
    var inScreensaver = false
    var wakeTimer: Timer?
    var wakeAttempts = 0
    var displaySleep = true
    var screenActive = true
    func hasAwakeDisplay() -> Bool { screenActive }
    func loadDeviceRule() { ble.eligible = true }
    var systemSleep = false
    var manualLock = false
    var userNotification: Int?
    var lockAnswers: [Bool] = []
    var defaultLocked = true
    var lockQueries = 0
    var passwordReads = 0
    var duringRead: ((AppRuntime) -> Void)?
    var syntheticPassword: String? = "fixture"
    var nowPlayingWasPlaying = false
    var playbackCalls = 0
    var scripts: [String] = []
    var lockCalls = 0
    var pauseCalls = 0
    var notifications: [String] = []
    var deferredDeparture: String?
    let safeZone = TestSafeZone()
    let prefs = TestPreferences()
    let ble = TestBLE()
    init() {
        safeZone.changed = { [weak self] in self?.safeZoneChanged() }
    }
    func isScreenLocked() -> Bool {
        lockQueries += 1
        return lockAnswers.isEmpty ? defaultLocked : lockAnswers.removeFirst()
    }
    func readingsChanged() {
        if deferredDeparture != nil { resolveDeferredDeparture() }
        panelChanged?()
    }
    var holdRead = false
    var pendingRead: ((String?) -> Void)?
    func readPassword(_ completion: @escaping (String?) -> Void) {
        passwordReads += 1
        duringRead?(self)
        if holdRead { pendingRead = completion } else { completion(syntheticPassword) }
    }
    var failures: [String] = []
    func reportFailure(_ message: String) { failures.append(message) }
    var loginAllowed = true
    func setLoginItem(_ enabled: Bool) -> Bool { loginAllowed }
    func pauseNowPlaying() { pauseCalls += 1 }
    func playNowPlaying() { playbackCalls += 1 }
    var lockAccepted = true
    func lockOrSaveScreen() -> Bool { lockCalls += 1; return lockAccepted }
    func notifyUser(_ reason: String) { notifications.append(reason) }
    func runScript(_ reason: String) { scripts.append(reason) }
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
    ("inside zone without display opt-in", { $0.safeZone.suppressesLock = true }),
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
    ("presence uncertain", { $0.presenceUncertain() }),
    ("display woke", { $0.onDisplayWake() }),
    ("system sleep", { $0.onSystemSleep() }),
    ("unlock notification", { $0.defaultLocked = false; $0.onUnlock() }),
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
    check(wakeRequests == 1 && app.pendingUnlock == nil, "wake before attempting to unlock")
    app.onDisplayWake()
    check(!app.displaySleep && app.pendingUnlock != nil, "display wake schedules unlock")
    app.cancelPendingUnlock()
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

// Fire the production one-shot timer directly. No real key events or Keychain calls.
func pendingApp() -> (AppRuntime, Timer) {
    let app = keyApp([])
    app.displaySleep = false
    app.tryUnlockScreen()
    guard let timer = app.pendingUnlock, timer.isValid else { fatalError("missing unlock timer") }
    return (app, timer)
}
func checkNoSubmission(_ app: AppRuntime, _ label: String) {
    check(postedEvents.isEmpty && eventCreations == 0, "no input: \(label)")
    check(app.unlockVerification == nil && !app.scripts.contains("unlocked"),
          "no unlock side effects: \(label)")
}

do {
    let earliest = Date().addingTimeInterval(0.499)
    let (app, timer) = pendingApp()
    check(timer.fireDate >= earliest && timer.fireDate <= Date().addingTimeInterval(0.501),
          "half-second submission delay")
    app.tryUnlockScreen()
    check(app.pendingUnlock === timer && app.passwordReads == 0, "one pending attempt, no early read")
    timer.fire()
    check(app.pendingUnlock == nil && !timer.isValid, "completed attempt releases timer")
    check(app.passwordReads == 1 && postedEvents.count == 4, "one read, text and Return pairs")
    check(postedEvents[0].text == Array("fixture".utf16) && postedEvents[2].key == 52, "synthetic input")
    check(app.unlockVerification != nil && app.scripts.isEmpty && app.playbackCalls == 0, "await confirmation")
    app.defaultLocked = false
    app.onUnlock()
    app.onUnlock()
    check(app.unlockVerification == nil && app.playbackCalls == 1 && app.scripts == ["unlocked"],
          "one set of unlock side effects")
    timer.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "no second submission")
}

let replacement = DeviceRuleStore.Configuration(rule: .all([
    .device(UUID().uuidString), .device(UUID().uuidString)
]), names: [:])
let unlockCancellations: [(String, (AppRuntime) -> Void)] = [
    ("left", { $0.ble.presence = false; $0.updatePresence(presence: false, reason: "away") }),
    ("lost certainty", { $0.ble.presence = false; $0.presenceUncertain() }),
    ("changed rule", { $0.applyDeviceRule(replacement) }),
    ("manual lock", { $0.defaultLocked = false; $0.lockNow(); $0.defaultLocked = true }),
    ("already locked", { $0.lockNow() }),
    ("display sleep", { $0.onDisplaySleep() }),
    ("system sleep", { $0.onSystemSleep() }),
    ("external unlock", { $0.defaultLocked = false; $0.onUnlock() }),
    ("session resigned", { $0.sessionResigned() }),
    ("wake only", { $0.toggleWakeWithoutUnlocking(NSMenuItem()) }),
    ("threshold changed", { app in
        let item = NSMenuItem()
        item.tag = -45
        app.setUnlockRSSI(item)
    }),
    ("unlock disabled", { app in
        let item = NSMenuItem()
        item.tag = app.ble.UNLOCK_DISABLED
        app.setUnlockRSSI(item)
    }),
]
for (label, cancel) in unlockCancellations {
    let (app, timer) = pendingApp()
    cancel(app)
    check(!timer.isValid && app.pendingUnlock == nil, "pending attempt cancelled: \(label)")
    timer.fire()
    check(app.passwordReads == 0, "cancel before read: \(label)")
    checkNoSubmission(app, label)
}

// A calibration can change without replacing the selected devices or the rule tree.
do {
    let (app, attempt) = pendingApp()
    let id = replacement.rule.identifiers[0]
    app.ble.rule = replacement.rule
    app.lastRSSI = -42
    let values = [id: DeviceThresholds(lock: -83, unlock: -65)]
    let updated = DeviceRuleStore.Configuration(rule: replacement.rule, names: [:], thresholds: values)
    app.applyDeviceRule(updated)
    check(app.ble.thresholds == values && app.ble.starts == 1, "forward thresholds for an unchanged rule")
    check(app.lastRSSI == nil && !attempt.isValid, "invalidate old evidence and pending submission")
    attempt.fire()
    checkNoSubmission(app, "threshold change before submission")
    app.lastRSSI = -68
    app.applyDeviceRule(.init(rule: replacement.rule, names: [id: "Watch"], thresholds: values))
    check(app.ble.starts == 1 && app.lastRSSI == -68, "renaming preserves calibration and samples")
    app.applyDeviceRule(replacement)
    check(app.ble.starts == 2 && app.ble.thresholds.isEmpty, "restore the global defaults")
    app.applyDeviceRule(updated)
    app.applyDeviceRule(nil)
    check(app.ble.rule == nil && app.ble.thresholds.isEmpty, "removing a rule drops its overrides")
}
do {
    let (app, attempt) = pendingApp()
    app.ble.rule = replacement.rule
    app.duringRead = { app in
        let id = replacement.rule.identifiers[0]
        app.applyDeviceRule(.init(rule: replacement.rule, names: [:],
                                  thresholds: [id: DeviceThresholds(lock: -77, unlock: -45)]))
    }
    attempt.fire()
    check(app.passwordReads == 1 && app.pendingUnlock == nil, "recalibration while reading a credential")
    checkNoSubmission(app, "threshold change during submission")
}

// State can also change without a notification or while a keychain prompt runs a nested event loop.
let submissionBlockers: [(String, (AppRuntime) -> Void)] = [
    ("absent", { $0.ble.presence = false }),
    ("manual lock", { $0.manualLock = true }),
    ("display sleep", { $0.displaySleep = true }),
    ("system sleep", { $0.systemSleep = true }),
    ("wake only", { $0.prefs.set(true, forKey: "wakeWithoutUnlocking") }),
    ("disabled", { $0.ble.unlockRSSI = $0.ble.UNLOCK_DISABLED }),
    ("already unlocked", { $0.defaultLocked = false }),
    ("different console user", { $0.sessionActive = false }),
]
for (label, change) in submissionBlockers {
    let (app, timer) = pendingApp()
    change(app)
    timer.fire()
    check(app.passwordReads == 0 && app.pendingUnlock == nil, "recheck before read: \(label)")
    checkNoSubmission(app, label)

    let (nested, nestedTimer) = pendingApp()
    nested.duringRead = change
    nestedTimer.fire()
    check(nested.passwordReads == 1 && nested.pendingUnlock == nil, "recheck after read: \(label)")
    checkNoSubmission(nested, label)
}
do {
    let (app, old) = pendingApp()
    app.duringRead = { app in
        app.applyDeviceRule(replacement)
        app.ble.presence = true
        app.updatePresence(presence: true, reason: "close")
    }
    old.fire()
    checkNoSubmission(app, "rule replaced during read, new rule already matches")
    guard let fresh = app.pendingUnlock else { fatalError("old attempt cleared its replacement") }
    check(fresh !== old && fresh.isValid && app.passwordReads == 1, "independent new timer")
    app.duringRead = nil
    fresh.fire()
    check(app.passwordReads == 2 && postedEvents.count == 4, "only the new attempt submits")
}
do {
    let (app, timer) = pendingApp()
    app.syntheticPassword = nil
    timer.fire()
    check(app.pendingUnlock == nil && app.passwordReads == 1, "missing credential releases timer")
    checkNoSubmission(app, "missing credential")
}
do {
    let (app, _) = pendingApp()
    app.onSystemSleep()
    check(app.systemSleep && app.ble.suspensions == 1 && NSApp.policy == .regular, "suspend monitoring")
    app.onSystemWake()
    let stale = app.systemWakeTimer!
    app.onSystemSleep()
    stale.fire()
    check(!stale.isValid && app.systemSleep && app.ble.resumes == 0, "sleep cancels stale wake")
    check(app.safeZone.suspensions == 2 && app.safeZone.resumes == 0, "stale wake cannot resume location monitoring")
    app.onSystemWake()
    let obsolete = app.systemWakeTimer!
    app.onSystemWake()
    check(!obsolete.isValid, "second wake replaces pending wake")
    app.systemWakeTimer!.fire()
    check(!app.systemSleep && app.ble.resumes == 1 && NSApp.policy == .accessory, "resume once")
    check(app.safeZone.resumes == 1, "location monitoring resumes once")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "resume awaits fresh presence")
    checkNoSubmission(app, "no pre-sleep authorization")
}

// Keep the screen unlocked after a stubbed lock request so duplicate effects cannot
// be hidden by a change in the simulated OS lock state.
func zoneApp(inside: Bool) -> AppRuntime {
    wakeRequests = 0
    idleSeconds = 0
    displaySleepAllowed = true
    sleepRequests = 0
    zoneDisplayCalls = []
    let app = keyApp([])
    app.defaultLocked = false
    app.displaySleep = false
    app.safeZone.suppressesLock = inside
    return app
}

func depart(_ app: AppRuntime, reason: String = "away") {
    app.ble.state = .away
    app.ble.lastDecision = .away
    app.updatePresence(presence: false, reason: reason)
}

func checkLockEffects(_ app: AppRuntime, _ reasons: [String], _ label: String) {
    if app.pendingLock != nil {
        check(app.scripts.isEmpty && app.notifications.isEmpty && app.pauseCalls == 0, "pending is silent")
        app.defaultLocked = true
        app.onLock()
        app.onLock()
    }
    check(app.lockCalls == reasons.count && app.pauseCalls == reasons.count, "lock and media pause: \(label)")
    check(app.notifications == reasons && app.scripts == reasons, "notification and script reasons: \(label)")
}

for reason in ["away", "lost"] {
    let normal = zoneApp(inside: false)
    depart(normal, reason: reason)
    check(normal.deferredDeparture == nil, "ordinary departure is not deferred")
    checkLockEffects(normal, [reason], "no verified exception")
    normal.safeZone.suppressesLock = true
    normal.safeZoneChanged()
    normal.safeZone.suppressesLock = false
    normal.safeZoneChanged()
    checkLockEffects(normal, [reason], "zone transitions do not replay an ordinary lock")

    let app = zoneApp(inside: true)
    depart(app, reason: reason)
    app.safeZoneChanged()
    check(app.deferredDeparture == reason, "inside zone retains the departure reason")
    checkLockEffects(app, [], "inside zone")
    app.safeZone.suppressesLock = false
    app.safeZoneChanged()
    app.safeZoneChanged()
    app.readingsChanged()
    check(app.deferredDeparture == nil, "release consumes the departure")
    checkLockEffects(app, [reason], "release applies the original reason exactly once")
}

do {
    let app = zoneApp(inside: true)
    depart(app, reason: "lost")
    app.ble.state = .unknown
    app.presenceUncertain()
    app.safeZone.suppressesLock = false
    app.safeZoneChanged()
    check(app.deferredDeparture == "lost", "uncertainty waits for a definitive BLE result")
    checkLockEffects(app, [], "zone exit while uncertain")
    // BLE deduplicates away -> unknown -> away, so there is no new updatePresence call.
    app.ble.state = .away
    app.readingsChanged()
    app.readingsChanged()
    checkLockEffects(app, ["lost"], "reconfirmed departure after zone exit")
}

do {
    let app = zoneApp(inside: true)
    depart(app)
    app.ble.state = .unknown
    app.presenceUncertain()
    app.safeZone.suppressesLock = false
    app.safeZoneChanged()
    app.ble.state = .near
    app.readingsChanged()
    check(app.deferredDeparture == nil, "arrival during uncertainty cancels the pending lock")
    app.safeZoneChanged()
    checkLockEffects(app, [], "recovery after zone exit")
}

do {
    let app = zoneApp(inside: true)
    depart(app)
    // The lock notification can lag behind a user or system lock.
    app.defaultLocked = true
    app.safeZone.suppressesLock = false
    app.safeZoneChanged()
    app.defaultLocked = false
    app.safeZoneChanged()
    check(app.deferredDeparture == nil, "consume a departure that is already locked at release")
    checkLockEffects(app, [], "screen locked before release")
}

do {
    let (app, timer) = pendingApp()
    app.safeZone.suppressesLock = true
    depart(app)
    timer.fire()
    check(!timer.isValid && app.pendingUnlock == nil && app.passwordReads == 0,
          "a zone exception cannot preserve a pending unlock after departure")
    checkNoSubmission(app, "departure inside a safe zone")
}

let deferredCancellations: [(String, (AppRuntime) -> Void)] = [
    ("sleep", { $0.onSystemSleep() }),
    ("explicit lock", { app in
        app.lockNow()
        check(app.manualLock && app.lockCalls == 1, "manual lock proceeds despite the pending departure")
    }),
    ("system lock", { $0.defaultLocked = true; $0.onLock() }),
    ("system unlock", { $0.onUnlock() }),
    ("rule replacement", { $0.applyDeviceRule(replacement) }),
    ("lock disabled", { app in
        let item = NSMenuItem()
        item.tag = app.ble.LOCK_DISABLED
        app.setLockRSSI(item)
    }),
    ("return with unlock disabled", { app in
        app.ble.unlockRSSI = app.ble.UNLOCK_DISABLED
        app.ble.state = .near
        app.updatePresence(presence: true, reason: "close")
    }),
]
for (label, cancel) in deferredCancellations {
    let app = zoneApp(inside: true)
    depart(app)
    cancel(app)
    check(app.deferredDeparture == nil, "drop pending departure: \(label)")
    let lockCalls = app.lockCalls
    app.safeZone.suppressesLock = false
    app.safeZoneChanged()
    check(app.lockCalls == lockCalls, "no deferred lock after cancellation: \(label)")
    check(app.notifications.isEmpty && app.scripts.isEmpty, "no departure side effects: \(label)")
}

for inside in [false, true] {
    let app = zoneApp(inside: inside)
    app.ble.lockRSSI = app.ble.LOCK_DISABLED
    depart(app)
    check(app.deferredDeparture == nil, "disabled locking never queues a departure")
    checkLockEffects(app, [], "disabled locking")
    app.lockNow()
    check(app.manualLock && app.lockCalls == 1 && app.pauseCalls == 0, "pending manual lock")
    app.defaultLocked = true
    app.onLock()
    check(app.manualLock && app.lockCalls == 1 && app.pauseCalls == 1, "manual lock bypasses both automatic guards")
    check(app.notifications.isEmpty && app.scripts.isEmpty, "manual lock has no automatic departure events")

    let locked = zoneApp(inside: inside)
    locked.defaultLocked = true
    depart(locked)
    check(locked.deferredDeparture == nil, "an already locked screen needs no deferral")
    checkLockEffects(locked, [], "already locked")
}

for sleeping in [true, false] {
    let app = zoneApp(inside: false)
    app.defaultLocked = true
    app.displaySleep = sleeping
    for inside in [true, false, true] {
        app.safeZone.suppressesLock = inside
        app.safeZoneChanged()
    }
    check(wakeRequests == 0 && app.wakeTimer == nil, "location does not wake the display")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "location does not attempt to unlock")
    checkNoSubmission(app, "location-only changes")
}

// Explicit zone access is separate from the default lock exception above.
func zoneAccessApp(_ state: ProximityState = .away, keepDisplayAwake: Bool = false) -> AppRuntime {
    let app = zoneApp(inside: true)
    app.defaultLocked = true
    app.manualLock = true
    app.ble.state = state
    app.safeZone.keepsUnlocked = true
    app.safeZone.canUnlockHere = true
    app.safeZone.keepsDisplayAwake = keepDisplayAwake
    app.safeZone.remainingSeconds = 116.75
    return app
}

func pendingZoneAttempt(_ state: ProximityState = .away, keepDisplayAwake: Bool = false) -> (AppRuntime, Timer) {
    let app = zoneAccessApp(state, keepDisplayAwake: keepDisplayAwake)
    app.safeZoneChanged()
    guard let timer = app.pendingUnlock, timer.isValid, app.pendingUsesZone else {
        fatalError("Expected a pending zone attempt without BLE proximity")
    }
    return (app, timer)
}

func revokeZone(_ app: AppRuntime) {
    app.safeZone.canUnlockHere = false
    app.safeZone.keepsUnlocked = false
    app.safeZone.keepsDisplayAwake = false
    app.safeZone.remainingSeconds = 0
    app.safeZone.suppressesLock = false
}

// Fire the production one-shot timers directly, without waiting or changing the host display.
func idleTimer(_ app: AppRuntime, after delay: TimeInterval, _ label: String) -> Timer {
    guard let timer = app.zoneIdleTimer, timer.isValid else { fatalError("No idle timer: \(label)") }
    check(abs(timer.fireDate.timeIntervalSinceNow - delay) < 1, "Idle deadline: \(label)")
    return timer
}

for enableUnlock in [false, true] {
    for state in [ProximityState.near, .away, .unknown] {
        let app = zoneApp(inside: true)
        app.ble.state = state
        app.safeZone.keepsUnlocked = enableUnlock
        app.safeZone.canUnlockHere = enableUnlock
        // Idle time accumulated before entry must not turn the display off immediately.
        idleSeconds = 180
        app.safeZoneChanged()
        let first = idleTimer(app, after: 120, "entry with pre-existing idle time")
        let deadline = first.fireDate
        app.safeZone.canUnlockHere = false
        app.safeZoneChanged()
        app.safeZoneChanged()
        check(app.zoneIdleTimer === first && first.fireDate == deadline && sleepRequests == 0,
              "New fixes and expiry of unlock evidence must not postpone display sleep")
        idleSeconds = 42.5
        first.fire()
        let remaining = idleTimer(app, after: 77.5, "recent input")
        check(!first.isValid && sleepRequests == 0, "Recent input postpones display sleep")
        app.safeZoneChanged()
        check(app.zoneIdleTimer === remaining, "Location refresh retains the remaining delay")
        idleSeconds = 120
        remaining.fire()
        remaining.fire()
        check(sleepRequests == 1 && wakeRequests == 0, "Request display sleep once at the two-minute boundary")
        checkLockEffects(app, [], "display sleep does not lock or pause media")
        checkNoSubmission(app, "display sleep while the desktop is open")
        app.onDisplaySleep()
        app.safeZoneChanged()
        check(app.zoneIdleTimer == nil && sleepRequests == 1, "A sleeping display has no idle timer")
        app.onDisplayWake()
        let next = idleTimer(app, after: 120, "wake resets the full idle interval")
        check(next !== remaining && sleepRequests == 1, "Pre-wake idle time cannot immediately put the display back to sleep")
        app.onDisplaySleep()
    }
}

do {
    let app = zoneApp(inside: true)
    app.safeZoneChanged()
    let first = idleTimer(app, after: 120, "another application prevents sleep")
    idleSeconds = 150
    displaySleepAllowed = false
    first.fire()
    let retry = idleTimer(app, after: 15, "sleep veto")
    check(sleepRequests == 0, "Respect the display sleep veto and retry later")
    displaySleepAllowed = true
    idleSeconds = 10
    retry.fire()
    let next = idleTimer(app, after: 110, "input while sleep was blocked")
    check(sleepRequests == 0, "Recheck the last input after a sleep veto")
    idleSeconds = 130
    next.fire()
    check(sleepRequests == 1, "Allow sleep when idle and no longer blocked")
    app.onDisplaySleep()
}

for invalid in [Double.nan, .infinity, -1] {
    let app = zoneApp(inside: true)
    app.safeZoneChanged()
    idleSeconds = invalid
    app.zoneIdleTimer?.fire()
    let retry = idleTimer(app, after: 15, "invalid idle measurement")
    check(sleepRequests == 0 && !app.zoneSleepRequested, "Never sleep on an invalid idle measurement")
    idleSeconds = 0
    retry.fire()
    _ = idleTimer(app, after: 120, "input resumed")
    app.onDisplaySleep()
}

// Lock and BLE notifications may arrive before macOS acknowledges display sleep.
for result in ["sleep", "wake", "timeout"] {
    let (app, pending) = pendingZoneAttempt()
    app.manualLock = false
    idleSeconds = 120
    app.zoneIdleTimer?.fire()
    let timeout = idleTimer(app, after: 5, "waiting for display sleep")
    check(!pending.isValid && app.zoneSleepRequested && sleepRequests == 1,
          "A display sleep request revokes the pending attempt")
    pending.fire()
    app.onLock()
    app.safeZoneChanged()
    app.safeZoneChanged()
    app.ble.presence = true
    app.updatePresence(presence: true, reason: "close")
    app.onScreensaverStart()
    app.onScreensaverStop()
    check(app.zoneIdleTimer === timeout && app.zoneSleepRequested && sleepRequests == 1,
          "Intervening notifications cannot restart the sleep request or extend its timeout")
    check(app.passwordReads == 0 && app.pendingUnlock == nil && wakeRequests == 0,
          "Do not undo a pending display sleep through BLE, a new fix or a screensaver stop")
    checkNoSubmission(app, "waiting for the sleep notification")
    switch result {
    case "sleep":
        app.onDisplaySleep()
        check(!app.zoneSleepRequested && app.zoneIdleTimer == nil, "Display sleep consumes the request")
        timeout.fire()
        check(app.pendingUnlock == nil && wakeRequests == 0, "A stale timeout cannot wake a sleeping display")
        app.onDisplayWake()
    case "wake":
        app.onDisplayWake()
    default:
        timeout.fire()
        check(!app.zoneSleepRequested && sleepRequests == 1, "A missing sleep notification cannot block unlock indefinitely")
        app.onLock()
    }
    check(!timeout.isValid && !app.zoneSleepRequested && app.pendingUsesZone && app.pendingUnlock?.isValid == true,
          "Re-evaluate valid zone access after display wake or timeout: \(result)")
    _ = idleTimer(app, after: 120, "new idle period after \(result)")
    app.cancelPendingUnlock()
    app.onDisplaySleep()
}

let idleCancellations: [(String, (AppRuntime) -> Void)] = [
    ("zone exit or lost permission", { revokeZone($0); $0.safeZoneChanged() }),
    ("display preference enabled", {
        $0.safeZone.keepsDisplayAwake = true
        $0.safeZone.remainingSeconds = 100
        $0.safeZoneChanged()
    }),
    ("display asleep", { $0.onDisplaySleep() }),
    ("system asleep", { $0.onSystemSleep() }),
    ("inactive session", { $0.sessionResigned() }),
    ("another console user", { $0.sessionActive = false; $0.safeZoneChanged() }),
]
for (reason, cancel) in idleCancellations {
    let app = zoneApp(inside: true)
    app.safeZoneChanged()
    let timer = idleTimer(app, after: 120, reason)
    idleSeconds = 121
    cancel(app)
    app.safeZoneChanged()
    check(!timer.isValid && app.zoneIdleTimer == nil, "Cancel and do not rearm: \(reason)")
    timer.fire()
    check(sleepRequests == 0, "Canceled timer has no display effect: \(reason)")
}

// A Core Location or session notification may be queued behind the timer itself.
let delayedChanges: [(String, (AppRuntime) -> Void)] = [
    ("expired fix", revokeZone),
    ("console changed", { $0.sessionActive = false }),
    ("display protected", { $0.safeZone.keepsDisplayAwake = true }),
]
for (reason, change) in delayedChanges {
    let app = zoneApp(inside: true)
    app.safeZoneChanged()
    let timer = idleTimer(app, after: 120, reason)
    change(app)
    idleSeconds = 200
    timer.fire()
    check(sleepRequests == 0, "Recheck eligibility before requesting sleep: \(reason)")
}

for saverFirst in [true, false] {
    let app = zoneAccessApp()
    app.manualLock = false
    app.defaultLocked = false
    app.safeZoneChanged()
    let idle = idleTimer(app, after: 120, "before screensaver")
    if saverFirst { app.onScreensaverStart() }
    app.defaultLocked = true
    app.onLock()
    let pending = app.pendingUnlock
    if !saverFirst {
        check(pending?.isValid == true, "A lock can arrive before the screensaver notification")
        app.onScreensaverStart()
    }
    check(app.shouldPreserveScreensaver() && app.pendingUnlock == nil && pending?.isValid != true,
          "Preserve the screensaver regardless of lock notification order")
    pending?.fire()
    app.safeZoneChanged()
    app.onLock()
    app.ble.presence = true
    app.updatePresence(presence: true, reason: "close")
    check(app.pendingUnlock == nil && app.passwordReads == 0 && wakeRequests == 0,
          "Lock, location and nearby BLE cannot interrupt a protected screensaver")
    check(app.zoneIdleTimer === idle, "The screensaver must not postpone display sleep")
    checkNoSubmission(app, "screensaver before display sleep")
    app.onScreensaverStop()
    check(!app.inScreensaver && app.pendingUsesZone && app.pendingUnlock?.isValid == true,
          "An active, awake session can unlock after the screensaver stops")
    app.pendingUnlock?.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "One submission after the screensaver stops")
}

for wakeOnly in [true, false] {
    let (app, timer) = pendingApp()
    app.safeZone.suppressesLock = true
    app.safeZoneChanged()
    app.onScreensaverStart()
    timer.fire()
    check(!timer.isValid && app.pendingUnlock == nil, "Cancel an existing BLE attempt when the screensaver starts")
    app.prefs.set(wakeOnly, forKey: "wakeWithoutUnlocking")
    app.updatePresence(presence: true, reason: "close")
    check(app.passwordReads == 0 && app.pendingUnlock == nil, "Do not restart a BLE attempt over the screensaver")
    checkNoSubmission(app, "no BLE Escape key even with wake-only enabled")
}

for wakeFirst in [true, false] {
    let app = zoneAccessApp()
    app.onScreensaverStart()
    app.onDisplaySleep()
    app.safeZoneChanged()
    if wakeFirst { app.onDisplayWake() } else { app.onScreensaverStop() }
    check(app.passwordReads == 0 && app.pendingUnlock == nil && wakeRequests == 0,
          "A delayed stop or wake notification alone cannot authorize input")
    checkNoSubmission(app, "waiting for both display wake and screensaver end")
    if wakeFirst { app.onScreensaverStop() } else { app.onDisplayWake() }
    check(app.pendingUsesZone && app.pendingUnlock?.isValid == true, "Recheck after both notifications arrive")
    app.cancelPendingUnlock()
}

do {
    let (app, timer) = pendingZoneAttempt()
    app.duringRead = { $0.onScreensaverStart() }
    timer.fire()
    check(app.passwordReads == 1 && app.pendingUnlock == nil, "Screen protection can begin during a credential lookup")
    checkNoSubmission(app, "screensaver started during credential lookup")
}

for inactive in [true, false] {
    let app = zoneAccessApp()
    app.onScreensaverStart()
    if inactive { app.sessionResigned() } else { app.onSystemSleep() }
    app.onScreensaverStop()
    app.safeZoneChanged()
    check(app.pendingUnlock == nil && app.passwordReads == 0 && wakeRequests == 0,
          "A delayed screensaver stop cannot reactivate a sleeping or inactive session")
    checkNoSubmission(app, "late screensaver stop")
}

for inside in [false, true] {
    let app = zoneApp(inside: inside)
    app.safeZone.keepsDisplayAwake = inside
    app.safeZone.remainingSeconds = 90
    app.defaultLocked = true
    app.safeZoneChanged()
    app.onScreensaverStart()
    check(!app.shouldPreserveScreensaver() && app.zoneIdleTimer == nil,
          "Outside the zone and with explicit display protection, keep normal BLE behavior")
    app.updatePresence(presence: true, reason: "close")
    check(postedEvents.map { $0.key } == [0x35, 0x35] && app.pendingUnlock?.isValid == true,
          "A normal BLE arrival can still dismiss the screensaver where allowed")
    app.cancelPendingUnlock()
}

// Neither a valid fix nor the lock notification should wake a sleeping display
// when only automatic unlock is enabled. A real wake is a new opportunity.
for fresh in [true, false] {
    let app = zoneAccessApp()
    app.safeZone.canUnlockHere = fresh
    app.safeZone.remainingSeconds = fresh ? 111 : 109
    app.onDisplaySleep()
    app.onLock()
    app.safeZoneChanged()
    check(app.zoneActive && !app.zoneDisplayActive && app.safeZone.keepAwakeSeconds == 0,
          "An unlock zone can remain active while the display sleeps")
    check(!app.zoneWakeRequested && wakeRequests == 0 && !zoneDisplayCalls.contains { $0 > 0 },
          "Display sleep, lock and location updates must respect the display opt-in")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "Do not schedule input before a real wake")
    checkNoSubmission(app, "sleeping display in an unlock zone")

    let refreshes = app.safeZone.refreshes
    app.onDisplayWake()
    if fresh {
        check(app.safeZone.refreshes == refreshes, "A fix in the ten-second window is sufficient at wake")
    } else {
        check(app.safeZone.refreshes > refreshes && app.pendingUnlock == nil && app.passwordReads == 0,
              "Wake with an older fix requests fresh evidence before unlocking")
        app.safeZone.canUnlockHere = true
        app.safeZone.remainingSeconds = 120
        app.safeZoneChanged()
    }
    check(app.pendingUsesZone && app.pendingUnlock?.isValid == true && wakeRequests == 0,
          "A verified fix authorizes one attempt after display wake")
    app.pendingUnlock?.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "Unlock after wake without holding the display awake")
}

for unlockEnabled in [false, true] {
    let app = zoneApp(inside: true)
    app.safeZone.keepsUnlocked = unlockEnabled
    app.safeZone.canUnlockHere = unlockEnabled
    app.defaultLocked = true
    app.displaySleep = true
    app.safeZoneChanged()
    app.updatePresence(presence: true, reason: "close")
    check(wakeRequests == 0 && app.wakeTimer == nil && app.pendingUnlock == nil,
          "A BLE arrival cannot wake the display in a quiet zone even with wake on proximity enabled")
    checkNoSubmission(app, "BLE arrival while sleeping in a quiet zone")
    revokeZone(app)
    app.safeZoneChanged()
    depart(app)
    app.ble.presence = true
    app.updatePresence(presence: true, reason: "close")
    check(wakeRequests == 1 && app.wakeTimer?.isValid == true && app.pendingUnlock == nil,
          "Normal BLE wake resumes after leaving the zone")
    app.cancelWakeAttempts()
}

do {
    let app = zoneApp(inside: true)
    app.defaultLocked = true
    app.ble.state = .away
    app.safeZone.keepsDisplayAwake = true
    app.safeZone.remainingSeconds = 87.5
    app.safeZoneChanged()
    app.onLock()
    app.onDisplayWake()
    check(app.zoneDisplayActive && !app.zoneActive && zoneDisplayCalls.last == 87.5,
          "The independent display preference uses only the remaining fix lifetime")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "Keeping the display awake grants no zone access")
    checkNoSubmission(app, "display-only zone")
    app.safeZone.remainingSeconds = 0
    app.safeZoneChanged()
    check(!app.zoneDisplayActive && zoneDisplayCalls.last == 0, "Release display protection at expiry")
    app.safeZone.remainingSeconds = 120
    app.safeZoneChanged()
    check(app.zoneDisplayActive && zoneDisplayCalls.last == 120, "A fresh fix renews display protection")
    app.defaultLocked = false
    revokeZone(app)
    app.safeZoneChanged()
    check(!app.zoneDisplayActive && zoneDisplayCalls.last == 0, "A display-only zone releases protection on exit")
    checkLockEffects(app, [], "display-only zone exit does not invent an earlier unlock")
}

do {
    let (app, timer) = pendingZoneAttempt(keepDisplayAwake: true)
    app.safeZone.keepsDisplayAwake = false
    app.safeZoneChanged()
    check(app.zoneActive && !app.zoneDisplayActive && zoneDisplayCalls.last == 0,
          "Turning off display protection releases it without revoking zone access")
    check(app.pendingUnlock === timer && timer.isValid, "The separate unlock permission remains valid")
    app.safeZone.keepsDisplayAwake = true
    app.safeZone.keepsUnlocked = false
    app.safeZone.canUnlockHere = false
    app.safeZoneChanged()
    check(!app.zoneActive && app.zoneDisplayActive && zoneDisplayCalls.last == 116.75,
          "Turning off zone access leaves display protection independent")
    timer.fire()
    check(!timer.isValid && app.pendingUnlock == nil && app.passwordReads == 0,
          "Display protection cannot authorize a canceled zone attempt")
    checkNoSubmission(app, "unlock preference turned off")
}

do {
    let (app, bleTimer) = pendingApp()
    app.safeZone.suppressesLock = true
    app.safeZoneChanged()
    check(app.pendingUnlock === bleTimer && !app.pendingUsesZone, "Default lock exception preserves BLE access")
    app.safeZone.keepsUnlocked = true
    app.safeZone.remainingSeconds = 120
    app.safeZone.canUnlockHere = true
    app.safeZoneChanged()
    guard let zoneTimer = app.pendingUnlock else { fatalError("No replacement zone timer") }
    check(zoneTimer !== bleTimer && !bleTimer.isValid && app.pendingUsesZone,
          "A fresh zone fix replaces a pending BLE attempt before the credential read")
    bleTimer.fire()
    depart(app)
    check(app.passwordReads == 0 && app.pendingUnlock === zoneTimer && zoneTimer.isValid,
          "Only the independent zone authorization survives device loss")
    zoneTimer.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "One submission across both sources")
}

for inside in [true, false] {
    let (app, timer) = pendingApp()
    app.safeZone.suppressesLock = inside
    app.safeZoneChanged()
    timer.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "Normal BLE access remains available")
    depart(app)
    app.ble.presence = true
    app.updatePresence(presence: true, reason: "close")
    check(app.pendingUnlock?.isValid == true && !app.pendingUsesZone,
          "A genuine new BLE arrival remains eligible without explicit zone access")
    app.cancelPendingUnlock()
}

for state in [ProximityState.away, .unknown] {
    let (app, timer) = pendingZoneAttempt(state)
    check(app.zoneActive && !app.zoneDisplayActive && !zoneDisplayCalls.contains { $0 > 0 },
          "Zone access alone grants no permission to hold the display awake")
    check(app.passwordReads == 0 && postedEvents.isEmpty, "Zone unlock retains the submission delay")
    app.safeZoneChanged()
    app.presenceUncertain()
    depart(app, reason: "lost")
    check(app.pendingUnlock === timer && timer.isValid && app.pendingUsesZone,
          "Unrelated BLE loss or uncertainty cannot cancel a valid zone attempt")
    timer.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4 && app.scripts.isEmpty,
          "One zone attempt submits synthetic text and Return")
    app.safeZoneChanged()
    app.safeZoneChanged()
    check(app.pendingUnlock == nil && app.passwordReads == 1, "No repeated attempts for the same locked screen")

    app.defaultLocked = false
    app.onUnlock()
    check(app.scripts == ["unlocked"], "zone reported only after confirmation")
    app.defaultLocked = true
    app.onLock()
    check(app.pendingUnlock?.isValid == true && app.pendingUsesZone, "A new lock permits one new zone attempt")
    app.cancelPendingUnlock()
}

do {
    let app = zoneAccessApp(keepDisplayAwake: true)
    app.defaultLocked = false
    app.safeZoneChanged()
    check(app.zoneDisplayActive && zoneDisplayCalls.last == 116.75, "Use the remaining fix lifetime for the assertion")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "An open desktop needs no credentials")
    app.safeZone.remainingSeconds = 90
    app.safeZone.canUnlockHere = false
    app.safeZoneChanged()
    check(zoneDisplayCalls.last == 90, "An older valid fix still provides a bounded assertion")
    app.defaultLocked = true
    let refreshes = app.safeZone.refreshes
    app.onLock()
    check(app.safeZone.refreshes > refreshes && app.pendingUnlock == nil,
          "A locked screen requires a refresh when zone evidence is too old for submission")
    checkNoSubmission(app, "stale zone evidence")
    app.safeZone.canUnlockHere = true
    app.safeZone.remainingSeconds = 120
    app.safeZoneChanged()
    check(app.pendingUsesZone && app.pendingUnlock?.isValid == true, "A verified refresh permits a new attempt")
    revokeZone(app)
    app.safeZoneChanged()
    check(!app.zoneActive && !app.zoneDisplayActive && zoneDisplayCalls.last == 0, "Zone exit releases sleep prevention")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "Zone exit cancels delayed submission")
}

let zoneBlockers: [(String, (AppRuntime) -> Void)] = [
    ("permission revoked", revokeZone),
    ("sample aged out of the unlock window", { $0.safeZone.canUnlockHere = false }),
    ("other console session", { $0.sessionActive = false }),
    ("invalid device rule", { $0.invalidRule = true }),
    ("sleeping display", { $0.displaySleep = true }),
    ("system sleep", { $0.systemSleep = true }),
    ("external unlock", { $0.defaultLocked = false }),
    ("wake only", { $0.prefs.set(true, forKey: "wakeWithoutUnlocking") }),
    ("global auto-unlock disabled", { $0.ble.unlockRSSI = $0.ble.UNLOCK_DISABLED }),
]
for (reason, block) in zoneBlockers {
    let (app, timer) = pendingZoneAttempt()
    block(app)
    timer.fire()
    check(app.passwordReads == 0 && app.pendingUnlock == nil, "Zone recheck before Keychain: \(reason)")
    checkNoSubmission(app, reason)

    let (nested, nestedTimer) = pendingZoneAttempt()
    nested.duringRead = block
    nestedTimer.fire()
    check(nested.passwordReads == 1 && nested.pendingUnlock == nil, "Zone recheck after Keychain: \(reason)")
    checkNoSubmission(nested, reason)
}

let zoneCancellations: [(String, (AppRuntime) -> Void)] = [
    ("lock opened by another method", { (app: AppRuntime) in app.defaultLocked = false; app.onUnlock() }),
    ("display slept", { (app: AppRuntime) in app.onDisplaySleep() }),
    ("system slept", { (app: AppRuntime) in app.onSystemSleep() }),
    ("session switched", { (app: AppRuntime) in app.sessionResigned() }),
    ("zone exited", { (app: AppRuntime) in revokeZone(app); app.safeZoneChanged() }),
    ("wake-only mode", { (app: AppRuntime) in app.toggleWakeWithoutUnlocking(NSMenuItem()) }),
    ("unlock switched off", { (app: AppRuntime) in
        let item = NSMenuItem()
        item.tag = app.ble.UNLOCK_DISABLED
        app.setUnlockRSSI(item)
    }),
]
for (reason, cancel) in zoneCancellations {
    let (app, timer) = pendingZoneAttempt()
    cancel(app)
    check(!timer.isValid && app.pendingUnlock == nil, "Cancel pending zone attempt: \(reason)")
    timer.fire()
    check(app.passwordReads == 0, "No credential lookup after cancellation: \(reason)")
    checkNoSubmission(app, reason)
}

do {
    let app = zoneAccessApp(keepDisplayAwake: true)
    app.sessionActive = false
    app.safeZoneChanged()
    app.onLock()
    check(!app.zoneActive && !zoneDisplayCalls.contains { $0 > 0 }, "Never hold another user's display awake")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "No zone attempt in another session")
    checkNoSubmission(app, "other console user")
}

do {
    let (app, timer) = pendingZoneAttempt(keepDisplayAwake: true)
    app.sessionResigned()
    check(app.sessionInactive && zoneDisplayCalls.last == 0 && !timer.isValid, "Release zone access on session change")
    check(app.ble.suspensions == 1 && app.ble.state == .unknown && app.safeZone.suspensions == 1,
          "Discard both sources of authorization during user switching")
    app.safeZoneChanged()
    check(app.pendingUnlock == nil, "A location callback cannot reopen a resigned session")
    app.sessionActivated()
    check(!app.sessionInactive && app.ble.resumes == 1 && app.safeZone.resumes == 1,
          "Session activation resumes both sources for the current account")
    check(app.pendingUnlock == nil, "Session activation requires new evidence")
    app.cancelPendingUnlock()
}

do {
    let (app, timer) = pendingZoneAttempt(keepDisplayAwake: true)
    app.onSystemSleep()
    check(!timer.isValid && zoneDisplayCalls.last == 0 && !app.safeZone.keepsUnlocked,
          "System sleep revokes pending input and sleep prevention")
    app.onSystemWake()
    app.systemWakeTimer?.fire()
    app.onDisplayWake()
    check(app.pendingUnlock == nil && app.passwordReads == 0, "Never reuse pre-sleep zone access")
    checkNoSubmission(app, "wake without new zone evidence")
}

do {
    let app = zoneAccessApp(keepDisplayAwake: true)
    app.displaySleep = true
    app.onLock()
    app.safeZoneChanged()
    app.onLock()
    check(app.zoneWakeRequested && wakeRequests == 1, "Only one wake request while the display is asleep")
    check(app.pendingUnlock == nil && app.passwordReads == 0, "Wait for display wake before zone submission")
    app.onDisplayWake()
    check(!app.zoneWakeRequested && app.pendingUsesZone && app.pendingUnlock?.isValid == true,
          "Recheck zone access on display wake")
    app.cancelPendingUnlock()
}

do {
    // The credentials were sent through BLE, but the OS still reports a locked screen.
    let (app, timer) = pendingApp()
    timer.fire()
    check(app.defaultLocked && app.passwordReads == 1 && postedEvents.count == 4,
          "One BLE submission with no unlock notification")
    app.ble.state = .away
    app.safeZone.suppressesLock = true
    app.safeZone.keepsUnlocked = true
    app.safeZone.canUnlockHere = true
    app.safeZone.remainingSeconds = 120
    app.safeZoneChanged()
    app.onLock()
    app.safeZoneChanged()
    check(app.pendingUnlock == nil && app.passwordReads == 1 && postedEvents.count == 4,
          "A new zone fix cannot retry a BLE submission on the same locked screen")
}

do {
    let (app, timer) = pendingZoneAttempt()
    app.syntheticPassword = nil
    timer.fire()
    app.safeZoneChanged()
    app.onLock()
    app.onDisplayWake()
    check(app.passwordReads == 1 && app.pendingUnlock == nil, "No retry loop when the password is unavailable")
    checkNoSubmission(app, "zone password unavailable")
}

for wakeOnly in [true, false] {
    let app = zoneAccessApp(keepDisplayAwake: true)
    if wakeOnly {
        app.prefs.set(true, forKey: "wakeWithoutUnlocking")
    } else {
        app.ble.unlockRSSI = app.ble.UNLOCK_DISABLED
    }
    app.safeZoneChanged()
    app.onLock()
    app.onDisplayWake()
    check(app.pendingUnlock == nil && app.passwordReads == 0 && app.safeZone.refreshes == 0,
          "Respect global unlock settings before scheduling zone access")
    check(app.zoneDisplayActive && zoneDisplayCalls.last == 116.75,
          "Global unlock restrictions do not disable explicit display protection")
    checkNoSubmission(app, "global unlock settings")
}

do {
    let app = zoneAccessApp()
    app.defaultLocked = false
    app.safeZoneChanged()
    check(app.deferredDeparture == nil, "No BLE departure has occurred during zone access")
    revokeZone(app)
    app.safeZoneChanged()
    app.safeZoneChanged()
    checkLockEffects(app, ["away"], "leaving a zone when the device was already away")
}

for previous in [ProximityState.away, .near, .unknown] {
    let app = zoneAccessApp(.unknown)
    app.ble.lastDecision = previous
    app.defaultLocked = false
    app.safeZoneChanged()
    revokeZone(app)
    app.safeZoneChanged()
    check((app.deferredDeparture == "away") == (previous == .away),
          "Only a known previous departure survives uncertain BLE at zone exit")
    checkLockEffects(app, [], "uncertain BLE on zone exit")
    if previous == .away {
        // BLE suppresses duplicate departure notifications after a transient unknown result.
        app.ble.state = .away
        app.readingsChanged()
        app.readingsChanged()
        checkLockEffects(app, ["away"], "reconfirmed prior departure after explicit zone access")
    }
}

func typeSyntheticText(_ app: AppRuntime) -> Bool {
    app.displaySleep = false
    let timer = Timer(timeInterval: 1, repeats: false) { _ in }
    app.pendingUnlock = timer
    return app.fakeKeyStrokes(syntheticText, timer: timer)
}
do {
    let app = keyApp([])
    app.ble.presence = false
    check(!typeSyntheticText(app) && postedEvents.isEmpty, "the device rule is checked at the typing boundary")
}
for (answers, expectedEvents, label) in [
    ([false], 0, "before first chunk"),
    ([true, false], 2, "between chunks"),
    ([true, true, false], 4, "before Return"),
] {
    let app = keyApp(answers)
    check(!typeSyntheticText(app), "typing aborts \(label)")
    check(postedEvents.count == expectedEvents, "only authorized chunks posted \(label)")
    check(postedEvents.allSatisfy { $0.key == 49 }, "no Return after unlock \(label)")
    check(app.lockQueries == answers.count, "lock queried at boundary \(label)")

    let (zone, timer) = pendingZoneAttempt()
    zone.lockAnswers = answers
    check(!zone.fakeKeyStrokes(syntheticText, timer: timer), "Zone typing aborts \(label)")
    check(postedEvents.count == expectedEvents && postedEvents.allSatisfy { $0.key == 49 },
          "Zone input rechecks the locked screen \(label)")
    zone.cancelPendingUnlock()
}
do {
    let app = keyApp([true, true, true])
    check(typeSyntheticText(app), "typing succeeds while locked")
    check(postedEvents.count == 6, "two Unicode event pairs and Return pair")
    check(postedEvents.filter { $0.down && $0.key == 49 }.flatMap { $0.text } == Array(syntheticText.utf16),
          "synthetic Unicode payload preserved")
    check(postedEvents.map { $0.down } == [true, false, true, false, true, false], "balanced key events")
    check(postedEvents.suffix(2).allSatisfy { $0.key == 52 }, "existing Return key preserved")
}
do {
    let app = keyApp([])
    eventSourceAvailable = false
    check(!typeSyntheticText(app) && postedEvents.isEmpty, "event source failure aborts")
}
for creation in [1, 2, 5, 6] {
    let app = keyApp([])
    eventCreationFailureAt = creation
    check(!typeSyntheticText(app), "event allocation failure aborts: \(creation)")
    check(postedEvents.count == (creation < 3 ? 0 : 4), "failed event pair is never partially posted")
}

do {
    let app = zoneAccessApp()
    app.onDisplaySleep()
    // An approved zone can lose all live evidence while the display is asleep.
    app.safeZone.keepsUnlocked = false
    app.safeZone.canUnlockHere = false
    app.safeZone.suppressesLock = false
    app.onDisplayWake()
    check(app.safeZone.refreshes == 1 && app.pendingUnlock == nil,
          "returning to an expired zone requests evidence immediately without granting access")
    app.safeZoneChanged()
    check(app.safeZone.refreshes == 1, "an unavailable result cannot loop")
    app.safeZone.suppressesLock = true
    app.safeZone.keepsUnlocked = true
    app.safeZone.canUnlockHere = true
    app.safeZoneChanged()
    check(app.pendingUsesZone && app.pendingUnlock != nil, "only the fresh result enables access")
    app.cancelPendingUnlock()
}

// Relaunch while the screen is already asleep, with no screensDidSleep notification.
do {
    let app = zoneAccessApp()
    app.screenActive = false
    app.beginMonitoring()
    app.safeZoneChanged()
    app.onLock()
    check(app.displaySleep && app.lockCycleActive && app.pendingUnlock == nil && wakeRequests == 0,
          "cold start with sleeping display waits for the user's return")
    checkNoSubmission(app, "no launch-time input while asleep")
    app.screenActive = true
    app.onDisplayWake()
    check(app.pendingUsesZone && app.pendingUnlock != nil, "wake admits one verified zone request")
    app.pendingUnlock?.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "one submission after a real wake")
}
do {
    let (app, timer) = pendingApp()
    app.screenActive = false
    timer.fire()
    check(app.passwordReads == 0, "no lookup while display sleep notification is in transit")
    checkNoSubmission(app, "display state is rechecked")
    let (zone, zoneTimer) = pendingZoneAttempt()
    zone.duringRead = { $0.screenActive = false }
    zoneTimer.fire()
    checkNoSubmission(zone, "screen turned off during credential lookup")
}

// A successful request can still leave the desktop unlocked.
for rejected in [true, false] {
    let app = zoneApp(inside: false)
    app.lockAccepted = !rejected
    depart(app)
    if !rejected {
        check(app.pendingLock != nil && app.failures.isEmpty, "accepted request awaits the OS")
        app.pendingLock?.fire()
    }
    check(app.pendingLock == nil && app.failures == ["lock_failed"], "unconfirmed lock is reported")
    app.defaultLocked = true
    app.onLock()
    check(app.pauseCalls == 0 && app.scripts.isEmpty && app.notifications.isEmpty, "no late lock success")
}
do {
    let app = zoneApp(inside: false)
    depart(app, reason: "lost")
    let verification = app.pendingLock!
    depart(app)
    check(app.lockCalls == 1, "one lock request in flight")
    app.defaultLocked = true
    verification.fire()
    check(app.scripts == ["lost"] && app.notifications == ["lost"], "verify state even if notification is missed")
    app.onLock()
    check(app.scripts == ["lost"], "notification cannot duplicate confirmed results")
}
do {
    let (app, timer) = pendingApp()
    timer.fire()
    let verification = app.unlockVerification!
    app.onUnlock()
    check(app.scripts.isEmpty && app.playbackCalls == 0, "ignore delayed notification while still locked")
    verification.fire()
    app.onDisplaySleep()
    app.onDisplayWake()
    app.safeZoneChanged()
    check(app.pendingUnlock == nil && app.passwordReads == 1, "same proximity cannot retry after a screen cycle")
    check(app.scripts.isEmpty && app.playbackCalls == 0, "unconfirmed submission is silent")
    app.defaultLocked = false
    app.onUnlock()
    check(app.scripts == ["intruded"] && app.playbackCalls == 1, "manual opening after failure")
}
do {
    let (app, timer) = pendingApp()
    timer.fire()
    app.defaultLocked = false
    app.unlockVerification?.fire()
    app.onUnlock()
    check(app.scripts == ["unlocked"] && app.playbackCalls == 1, "confirmed without a prompt notification")
}
for inactive in [true, false] {
    let app = zoneApp(inside: false)
    app.sessionActive = !inactive
    app.displaySleep = true
    app.ble.eligible = inactive
    app.startWakeAttempts()
    check(wakeRequests == 0 && app.wakeTimer == nil, "wake needs a current console and fresh evidence")
    app.defaultLocked = true
    app.displaySleep = false
    app.inScreensaver = true
    app.tryUnlockScreen()
    check(app.pendingUnlock == nil && postedEvents.isEmpty, "no Esc from an inactive session or stale rule")
    if inactive {
        app.defaultLocked = false
        app.lockNow()
        depart(app)
        check(app.lockCalls == 0, "no cross-session lock")
    }
}
do {
    let (app, timer) = pendingApp()
    app.ble.eligible = false
    timer.fire()
    check(app.ble.presence && app.passwordReads == 0, "a deferred departure grants no new access")
    checkNoSubmission(app, "authorization expired")
}
do {
    let (app, timer) = pendingApp()
    postEventAccessGranted = false
    timer.fire()
    check(app.passwordReads == 0 && postedEvents.isEmpty, "revoked input permission blocks lookup")
    app.inScreensaver = true
    app.tryUnlockScreen()
    check(postedEvents.isEmpty && app.pendingUnlock == nil, "no Escape without permission")
    postEventAccessGranted = true
}
for change in [
    { (app: AppRuntime) in app.sessionResigned() },
    { (app: AppRuntime) in app.onDisplaySleep() },
    { (app: AppRuntime) in app.defaultLocked = false; app.onUnlock() },
    { (app: AppRuntime) in app.ble.eligible = false },
    { (_: AppRuntime) in postEventAccessGranted = false }
] {
    let (app, timer) = pendingApp()
    app.holdRead = true
    timer.fire()
    check(app.readingCredential && app.pendingRead != nil, "asynchronous lookup in progress")
    change(app)
    app.pendingRead?("fixture")
    check(app.pendingUnlock == nil && !app.readingCredential, "late lookup discarded")
    checkNoSubmission(app, "delayed lookup")
    postEventAccessGranted = true
}
do {
    let (app, timer) = pendingApp()
    app.syntheticPassword = ""
    timer.fire()
    check(app.failures == ["password_read_failed"], "report empty password")
    checkNoSubmission(app, "empty data cannot send Return")
}
do {
    let app = zoneAccessApp(.near)
    app.manualLock = false
    app.safeZone.expiresBeforeSubmission = true
    app.onLock()
    app.safeZoneChanged()
    check(app.safeZone.refreshes == 1 && app.pendingUnlock == nil, "9.8 s sample requests a single refresh")
    app.updatePresence(presence: true, reason: "close")
    check(!app.pendingUsesZone && app.pendingUnlock != nil, "BLE can arrive while the zone is refreshing")
    app.pendingUnlock?.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "valid independent BLE evidence")
}
for revoked in [false, true] {
    let (app, zoneTimer) = pendingZoneAttempt()
    app.manualLock = false
    app.ble.state = .near
    app.updatePresence(presence: true, reason: "close")
    app.safeZone.canUnlockHere = false
    if revoked { revokeZone(app); app.safeZoneChanged() }
    zoneTimer.fire()
    check(app.passwordReads == 0 && !app.pendingUsesZone && app.pendingUnlock != nil,
          "re-evaluate a queued arrival after zone evidence expires")
    app.pendingUnlock?.fire()
    check(app.passwordReads == 1 && postedEvents.count == 4, "one independent BLE attempt")
}
do {
    let (app, timer) = pendingApp()
    app.holdRead = true
    timer.fire()
    app.safeZone.suppressesLock = true
    app.safeZone.keepsUnlocked = true
    app.safeZone.canUnlockHere = true
    app.safeZoneChanged()
    check(!app.pendingUsesZone && app.pendingUnlock === timer, "a new fix cannot replace an active lookup")
    app.ble.eligible = false
    app.pendingRead?("fixture")
    checkNoSubmission(app, "no authorization source substitution")
}
do {
    let (app, timer) = pendingApp()
    app.holdRead = true
    timer.fire()
    app.onDisplayWake()
    check(app.pendingUnlock === timer && app.passwordReads == 1, "duplicate wake preserves the in-flight read")
    app.credentialTimeout?.fire()
    check(!app.readingCredential && app.pendingUnlock == nil && app.failures == ["password_read_failed"],
          "expire a stalled lookup even without a reply")
    app.onDisplayWake()
    app.pendingRead?("late")
    check(app.pendingUnlock == nil && app.passwordReads == 1, "no retry for the same lock")
    checkNoSubmission(app, "reply after timeout")
}
for locked in [true, false] {
    let (app, timer) = pendingZoneAttempt()
    timer.fire()
    app.sessionResigned()
    app.defaultLocked = locked
    app.sessionActivated()
    check(app.attemptedUnlock == locked && app.lockCycleActive == locked, "reconcile state after switching users")
    app.safeZone.keepsUnlocked = true
    app.safeZone.canUnlockHere = true
    app.safeZone.suppressesLock = true
    app.defaultLocked = true
    app.onLock()
    check((app.pendingUnlock == nil) == locked, "only a new lock can rearm a zone attempt")
    app.cancelPendingUnlock()
}
for invalid in ["-50", true, -51.5, 0, -101, -90] as [Any] {
    let app = AppRuntime()
    app.prefs.set(-75, forKey: "lockRSSI")
    app.prefs.set(invalid, forKey: "unlockRSSI")
    app.loadRadioSettings()
    check(app.ble.lockRSSI == -75 && app.ble.unlockRSSI == app.ble.UNLOCK_DISABLED, "keep locking on invalid unlock")
    check(app.failures == ["invalid_preferences"], "surface invalid configuration")
}
do {
    let app = AppRuntime()
    app.prefs.set(-100, forKey: "lockRSSI")
    app.prefs.set(1, forKey: "unlockRSSI")
    app.prefs.set(300, forKey: "lockDelay")
    app.prefs.set(600, forKey: "timeout")
    app.loadRadioSettings()
    check(app.failures.isEmpty && app.ble.lockRSSI == -100 && app.ble.unlockRSSI == 1, "preserve off switches")
    check(app.ble.signalTimeout == 600 && app.ble.proximityTimeout == 300, "valid durations")
    app.prefs.set(-1, forKey: "timeout")
    app.prefs.set("30", forKey: "lockDelay")
    app.prefs.set(127, forKey: "thresholdRSSI")
    app.loadRadioSettings()
    check(app.failures.count == 1 && app.ble.signalTimeout == 60 && app.ble.proximityTimeout == 5 &&
          app.ble.thresholdRSSI == -70, "invalid timings and filter use existing defaults")
}
for enabled in [true, false] {
    let app = AppRuntime()
    let item = NSMenuItem()
    item.state = enabled ? .on : .off
    app.prefs.set(enabled, forKey: "launchAtLogin")
    app.loginAllowed = false
    app.toggleLaunchAtLogin(item)
    check(app.prefs.bool(forKey: "launchAtLogin") == enabled && (item.state == .on) == enabled &&
          app.failures == ["login_item_failed"], "keep login setting on failure")
    app.loginAllowed = true
    app.toggleLaunchAtLogin(item)
    check(app.prefs.bool(forKey: "launchAtLogin") != enabled && (item.state == .on) != enabled, "persist on success")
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
