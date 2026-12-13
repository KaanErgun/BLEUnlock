import Cocoa
import CoreBluetooth
import Quartz
import ServiceManagement
import os

private let lockLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "lock")
private let unlockLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "unlock")

func t(_ key: String) -> String {
    return NSLocalizedString(key, comment: "")
}

// IORequestIdle may leave the display on even when the request succeeds.
// Use the system's one-shot display command without changing any power profile.
private func requestZoneDisplaySleep() {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    task.arguments = ["displaysleepnow"]
    task.standardOutput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    try? task.run()
}

@NSApplicationMain
class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation, NSUserNotificationCenterDelegate, BLEDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let ble = BLE()
    let mainMenu = NSMenu()
    let menuPopover = NSPopover()
    var panelChanged: (() -> Void)?
    var statusClickDismissal: TimeInterval?
    let deviceMenu = NSMenu()
    let lockRSSIMenu = NSMenu()
    let unlockRSSIMenu = NSMenu()
    let timeoutMenu = NSMenu()
    let lockDelayMenu = NSMenu()
    var deviceDict: [UUID: NSMenuItem] = [:]
    var monitorMenuItem : NSMenuItem?
    let prefs = UserDefaults.standard
    var displaySleep = false
    var systemSleep = false
    let safeZone = SafeZoneMonitor()
    var zoneWindow: NSWindow?
    var deferredDeparture: String? {
        didSet {
            if (oldValue == nil) != (deferredDeparture == nil) { safeZone.editorChanged?() }
        }
    }
    var ruleWindow: NSWindow?
    var ruleEditorChanged: (() -> Void)?
    var ruleNames: [String: String] = [:]
    var invalidRule = false
    var pendingUnlock: Timer?
    var pendingUsesZone = false
    var zoneActive = false
    var zoneDisplayActive = false
    var zoneIdleTimer: Timer?
    var zoneSleepRequested = false
    var zoneAttempted = false
    var zoneWakeRequested = false
    var sessionInactive = false
    var systemWakeTimer: Timer?
    var userNotification: NSUserNotification?
    var nowPlayingWasPlaying = false
    var aboutBox: AboutBox? = nil
    var wakeTimer: Timer?
    var wakeAttempts = 0
    var manualLock = false
    var unlockedAt = 0.0
    var inScreensaver = false
    var lastRSSI: Int? = nil

    func menuWillOpen(_ menu: NSMenu) {
        if menu == deviceMenu {
            ble.startScanning()
        } else if menu == lockRSSIMenu {
            for item in menu.items {
                if item.tag == ble.lockRSSI {
                    item.state = .on
                } else {
                    item.state = .off
                }
            }
        } else if menu == unlockRSSIMenu {
            for item in menu.items {
                if item.tag == ble.unlockRSSI {
                    item.state = .on
                } else {
                    item.state = .off
                }
            }
        } else if menu == timeoutMenu {
            for item in menu.items {
                if item.tag == Int(ble.signalTimeout) {
                    item.state = .on
                } else {
                    item.state = .off
                }
            }
        } else if menu == lockDelayMenu {
            for item in menu.items {
                if item.tag == Int(ble.proximityTimeout) {
                    item.state = .on
                } else {
                    item.state = .off
                }
            }
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.menu == lockRSSIMenu {
            return menuItem.tag <= ble.unlockRSSI
        } else if menuItem.menu == unlockRSSIMenu {
            return menuItem.tag >= ble.lockRSSI
        }
        return true
    }
    
    func menuDidClose(_ menu: NSMenu) {
        if menu == deviceMenu {
            ble.stopScanning()
        }
    }
    
    func menuItemTitle(device: Device) -> String {
        var desc : String!
        if let mac = device.macAddr {
            let prettifiedMac = mac.replacingOccurrences(of: "-", with: ":").uppercased()
            desc = String(format: "%@ (%@)", device.description, prettifiedMac)
        } else {
            desc = device.description
        }
        return String(format: "%@ (%d dBm)", desc, device.rssi)
    }
    
    func newDevice(device: Device) {
        let menuItem = deviceMenu.addItem(withTitle: menuItemTitle(device: device), action:#selector(selectDevice), keyEquivalent: "")
        menuItem.target = self
        deviceDict[device.uuid] = menuItem
        ruleEditorChanged?()
        if monitoredIDs.contains(device.uuid) {
            menuItem.state = .on
        }
    }
    
    func updateDevice(device: Device) {
        if let menu = deviceDict[device.uuid] {
            menu.title = menuItemTitle(device: device)
            ruleEditorChanged?()
        }
    }
    
    func removeDevice(device: Device) {
        if let menuItem = deviceDict[device.uuid] {
            menuItem.menu?.removeItem(menuItem)
        }
        deviceDict.removeValue(forKey: device.uuid)
        ruleEditorChanged?()
    }

    var monitoredIDs: [UUID] {
        (ble.rule?.identifiers ?? []).compactMap(UUID.init(uuidString:))
    }

    func displayName(_ uuid: UUID) -> String {
        if let name = ruleNames[uuid.uuidString] { return name }
        if let name = ble.name(for: uuid)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty { return name }
        return "\(t("rule_unnamed")) · \(uuid.uuidString.suffix(4))"
    }

    func readingsChanged() {
        // The radio can return to away via unknown without a second departure event.
        if deferredDeparture != nil { resolveDeferredDeparture() }
        let ids = monitoredIDs
        var iconOn = ble.presence
        if invalidRule {
            monitorMenuItem?.title = t("rule_invalid")
        } else if ids.count > 1 {
            switch ble.state {
            case .near: monitorMenuItem?.title = t("rule_match")
            case .away: monitorMenuItem?.title = t("rule_miss")
            case .unknown: monitorMenuItem?.title = t("rule_pending")
            }
        } else if let uuid = ids.first {
            // Scripts keep their last single-device sample. A group has no single RSSI.
            if let reading = ble.reading(for: uuid) {
                lastRSSI = reading
                let mode = ble.isActive(for: uuid) ? t("panel_active") : t("panel_passive")
                monitorMenuItem?.title = "\(reading) dBm · \(mode)"
                iconOn = true
            } else {
                monitorMenuItem?.title = ble.state == .unknown ? t("panel_waiting") : t("not_detected")
            }
        } else {
            monitorMenuItem?.title = t("device_not_set")
        }
        statusItem.button?.image = NSImage(named: iconOn ? "StatusBarConnected" : "StatusBarDisconnected")
        panelChanged?()
        ruleEditorChanged?()
    }

    func bluetoothStateChanged() {
        readingsChanged()
    }

    func presenceUncertain() {
        if !pendingUsesZone { cancelWakeAttempts() }
        readingsChanged()
    }

    func bluetoothPowerWarn() {
        errorModal(t("bluetooth_power_warn"))
    }

    func notifyUser(_ reason: String) {
        let un = NSUserNotification()
        un.title = "BLEUnlock"
        if reason == "lost" {
            un.subtitle = t("notification_lost_signal")
        } else if reason == "away" {
            un.subtitle = t("notification_device_away")
        }
        un.informativeText = t("notification_locked")
        un.deliveryDate = Date().addingTimeInterval(1)
        NSUserNotificationCenter.default.scheduleNotification(un)
        userNotification = un
    }

    func userNotificationCenter(_ center: NSUserNotificationCenter,
                                shouldPresent notification: NSUserNotification) -> Bool {
        return true
    }

    func userNotificationCenter(_ center: NSUserNotificationCenter,
                                didActivate notification: NSUserNotification) {
        if notification != userNotification {
            NSWorkspace.shared.open(URL(string: "https://github.com/KaanErgun/BLEUnlock/releases")!)
            NSUserNotificationCenter.default.removeDeliveredNotification(notification)
        }
    }

    func runScript(_ arg: String) {
        guard let directory = try? FileManager.default.url(for: .applicationScriptsDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else { return }
        let file = directory.appendingPathComponent("event")
        let process = Process()
        process.executableURL = file
        if let r = lastRSSI {
            process.arguments = [arg, String(r)]
        } else {
            process.arguments = [arg]
        }
        try? process.run()
    }

    func pauseNowPlaying() {
        guard prefs.bool(forKey: "pauseItunes") else { return }
        MRMediaRemoteGetNowPlayingApplicationIsPlaying(
            DispatchQueue.main,
            { (playing) in
                self.nowPlayingWasPlaying = playing
                if self.nowPlayingWasPlaying {
                    lockLogger.info("media_pause_requested")
                    MRMediaRemoteSendCommand(MRCommandPause, nil)
                }
            }
        )
    }
    
    func playNowPlaying() {
        guard prefs.bool(forKey: "pauseItunes") else { return }
        if nowPlayingWasPlaying {
            unlockLogger.info("media_play_requested")
            Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false, block: { _ in
                MRMediaRemoteSendCommand(MRCommandPlay, nil)
                self.nowPlayingWasPlaying = false
            })
        }
    }

    func lockOrSaveScreen() {
        lockLogger.info("lock_requested")
        if prefs.bool(forKey: "screensaver") {
            NSWorkspace.shared.launchApplication("ScreenSaverEngine")
        } else {
            if SACLockScreenImmediate() != 0 {
                lockLogger.error("lock_failed")
            }
            if prefs.bool(forKey: "sleepDisplay") {
                lockLogger.info("display_sleep_requested")
                sleepDisplay()
            }
        }
    }

    func cancelWakeAttempts() {
        cancelPendingUnlock()
        wakeTimer?.invalidate()
        wakeTimer = nil
        wakeAttempts = 0
    }

    func startWakeAttempts() {
        cancelWakeAttempts()
        guard displaySleep && !systemSleep && !manualLock && ble.presence &&
            (!safeZone.suppressesLock || safeZone.keepsDisplayAwake) &&
            ble.unlockRSSI != ble.UNLOCK_DISABLED && prefs.bool(forKey: "wakeOnProximity") else { return }
        requestDisplayWake()
        // Bound the user-activity assertion: one immediate request and two retries.
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            guard self.displaySleep && !self.systemSleep && !self.manualLock && self.ble.presence &&
                (!self.safeZone.suppressesLock || self.safeZone.keepsDisplayAwake) &&
                self.ble.unlockRSSI != self.ble.UNLOCK_DISABLED && self.prefs.bool(forKey: "wakeOnProximity") else {
                self.cancelWakeAttempts()
                return
            }
            self.requestDisplayWake()
            if self.wakeAttempts >= 3 { self.cancelWakeAttempts() }
        }
        wakeTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func requestDisplayWake() {
        wakeAttempts += 1
        let status = wakeDisplay()
        if status == 0 {
            lockLogger.info("wake_request attempt=\(self.wakeAttempts) status=\(status)")
        } else {
            lockLogger.error("wake_request attempt=\(self.wakeAttempts) status=\(status)")
        }
    }

    func performAutomaticLock(_ reason: String) {
        pauseNowPlaying()
        lockOrSaveScreen()
        notifyUser(reason)
        runScript(reason)
    }

    func handleDeparture(_ reason: String) {
        deferredDeparture = nil
        guard !systemSleep, !sessionInactive, ble.lockRSSI != ble.LOCK_DISABLED, !isScreenLocked() else { return }
        if safeZone.suppressesLock {
            deferredDeparture = reason
        } else {
            performAutomaticLock(reason)
        }
    }

    func isCurrentConsoleSession() -> Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session[kCGSessionOnConsoleKey] as? Bool == true &&
            session[kCGSessionLoginDoneKey] as? Bool == true &&
            session[kCGSessionUserIDKey] as? UInt32 == getuid()
    }

    func shouldPreserveScreensaver() -> Bool {
        // A lock can arrive before screensDidSleep. Input during this interval resets the idle timer.
        return zoneSleepRequested || (inScreensaver && safeZone.suppressesLock && !safeZone.keepsDisplayAwake)
    }

    func updateZoneIdleTimer() {
        guard !displaySleep, !systemSleep, !sessionInactive, safeZone.suppressesLock,
              !safeZone.keepsDisplayAwake, isCurrentConsoleSession() else {
            zoneIdleTimer?.invalidate()
            zoneIdleTimer = nil
            zoneSleepRequested = false
            return
        }
        // A location refresh is not user input. Keep the existing deadline.
        if zoneIdleTimer == nil { scheduleZoneIdleCheck(after: SafeZonePolicy.displayIdleLimit) }
    }

    func scheduleZoneIdleCheck(after delay: TimeInterval) {
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] timer in
            guard let self = self, self.zoneIdleTimer === timer else { return }
            self.zoneIdleTimer = nil
            if self.zoneSleepRequested {
                // No sleep notification arrived. Do not block subsequent unlocks indefinitely.
                lockLogger.error("zone_display_sleep_unconfirmed")
                self.zoneSleepRequested = false
                self.updateZoneIdleTimer()
                return
            }
            guard !self.displaySleep, !self.systemSleep, !self.sessionInactive,
                  self.safeZone.suppressesLock, !self.safeZone.keepsDisplayAwake,
                  self.isCurrentConsoleSession() else { return }
            let idle = zoneInputIdleSeconds()
            guard idle.isFinite && idle >= 0 else {
                self.scheduleZoneIdleCheck(after: 15)
                return
            }
            let remaining = SafeZonePolicy.displayIdleLimit - idle
            if remaining > 0 {
                self.scheduleZoneIdleCheck(after: max(remaining, 0.1))
            } else if !zoneDisplaySleepAllowed() {
                self.scheduleZoneIdleCheck(after: 15)
            } else {
                self.cancelWakeAttempts()
                self.zoneSleepRequested = true
                self.scheduleZoneIdleCheck(after: 5)
                lockLogger.info("zone_display_sleep_requested")
                requestZoneDisplaySleep()
            }
        }
        zoneIdleTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func zoneUnlockAllowed() -> Bool {
        return !systemSleep && !sessionInactive && !invalidRule &&
            ble.unlockRSSI != ble.UNLOCK_DISABLED && !prefs.bool(forKey: "wakeWithoutUnlocking") &&
            safeZone.canUnlockHere && isCurrentConsoleSession()
    }

    // Called on lock, wake and new fixes. Only an external event may ask for a
    // measurement, since Core Location can report a denial synchronously.
    func attemptZoneUnlock(refresh: Bool) {
        guard !sessionInactive, !systemSleep, !zoneAttempted, !invalidRule,
              ble.unlockRSSI != ble.UNLOCK_DISABLED, !prefs.bool(forKey: "wakeWithoutUnlocking") else { return }
        // Without the display opt-in, wait for a real wake before requesting a new fix.
        guard !shouldPreserveScreensaver(), !displaySleep || safeZone.keepsDisplayAwake else { return }
        guard zoneUnlockAllowed() else {
            if refresh { safeZone.refreshForUnlock() }
            return
        }
        guard isScreenLocked() else { return }
        if displaySleep {
            if !zoneWakeRequested {
                zoneWakeRequested = true
                _ = wakeDisplay()
            }
            return
        }
        // A verified fix can replace a queued BLE attempt, never an active submission.
        if !pendingUsesZone {
            cancelWakeAttempts()
            tryUnlockScreen(usingZone: true)
        }
    }

    func safeZoneChanged() {
        let wasActive = zoneActive
        let inside = safeZone.suppressesLock
        let activeSession = inside && !systemSleep && !sessionInactive && isCurrentConsoleSession()
        zoneActive = activeSession && safeZone.keepsUnlocked
        let seconds = activeSession ? safeZone.keepAwakeSeconds : 0
        if seconds > 0 || zoneDisplayActive {
            // The OS releases this assertion even if the next fix never arrives.
            _ = setZoneDisplayAwake(seconds)
        }
        zoneDisplayActive = seconds > 0
        updateZoneIdleTimer()
        if !zoneDisplayActive {
            zoneWakeRequested = false
            if displaySleep && inside { cancelWakeAttempts() }
        }
        if zoneActive {
            attemptZoneUnlock(refresh: false)
        } else {
            zoneWakeRequested = false
            if pendingUsesZone { cancelPendingUnlock() }
        }
        // A return to away through unknown does not emit a second departure.
        let departed = ble.state == .away || (ble.state == .unknown && ble.lastDecision == .away)
        if wasActive && !zoneActive && !systemSleep && !sessionInactive &&
            departed && deferredDeparture == nil && ble.lockRSSI != ble.LOCK_DISABLED {
            deferredDeparture = "away"
        }
        panelChanged?()
        resolveDeferredDeparture()
    }

    func resolveDeferredDeparture() {
        guard let reason = deferredDeparture else { return }
        switch ble.state {
        case .near: deferredDeparture = nil
        case .unknown: break
        case .away:
            if !safeZone.suppressesLock { handleDeparture(reason) }
        }
    }

    func updatePresence(presence: Bool, reason: String) {
        panelChanged?()
        guard !sessionInactive else { return }
        if pendingUsesZone || (presence && zoneAttempted && safeZone.keepsUnlocked) {
            if presence { deferredDeparture = nil }
            return
        }
        if presence {
            deferredDeparture = nil
            if ble.unlockRSSI != ble.UNLOCK_DISABLED {
                if let un = userNotification {
                    NSUserNotificationCenter.default.removeDeliveredNotification(un)
                    userNotification = nil
                }
                startWakeAttempts()
                tryUnlockScreen()
            }
        } else {
            cancelWakeAttempts()
            handleDeparture(reason)
            manualLock = false
        }
    }

    func fakeKeyStrokes(_ string: String, timer: Timer) -> Bool {
        guard let src = CGEventSource(stateID: .hidSystemState) else { return false }
        // Keep the existing limit of 20 UTF-16 code units per event.
        for chunk in chunksUTF16(string) {
            guard let pressEvent = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: true),
                  let releaseEvent = CGEvent(keyboardEventSource: src, virtualKey: 49, keyDown: false) else { return false }
            chunk.withUnsafeBufferPointer {
                pressEvent.keyboardSetUnicodeString(stringLength: $0.count, unicodeString: $0.baseAddress!)
            }
            // A concurrent Watch/Touch ID unlock can change focus during Keychain access.
            guard canSubmitUnlock(timer) else { return false }
            pressEvent.post(tap: .cghidEventTap)
            releaseEvent.post(tap: .cghidEventTap)
        }
        
        // Return key
        guard let pressReturn = CGEvent(keyboardEventSource: src, virtualKey: 52, keyDown: true),
              let releaseReturn = CGEvent(keyboardEventSource: src, virtualKey: 52, keyDown: false),
              canSubmitUnlock(timer) else { return false }
        pressReturn.post(tap: .cghidEventTap)
        releaseReturn.post(tap: .cghidEventTap)
        return true
    }

    func isScreenLocked() -> Bool {
        if let dict = CGSessionCopyCurrentDictionary() as? [String : Any] {
            if let locked = dict["CGSSessionScreenIsLocked"] as? Int {
                return locked == 1
            }
        }
        return false
    }
    
    func cancelPendingUnlock() {
        pendingUnlock?.invalidate()
        pendingUnlock = nil
        pendingUsesZone = false
    }

    func canSubmitUnlock(_ timer: Timer) -> Bool {
        guard pendingUnlock === timer, !systemSleep, !displaySleep, !sessionInactive,
              !shouldPreserveScreensaver(), isCurrentConsoleSession() else { return false }
        // Never substitute one authorization source for another during Keychain access.
        if pendingUsesZone { return zoneUnlockAllowed() && isScreenLocked() }
        return !manualLock && ble.presence && ble.unlockRSSI != ble.UNLOCK_DISABLED &&
            !prefs.bool(forKey: "wakeWithoutUnlocking") && isScreenLocked()
    }

    func tryUnlockScreen(usingZone: Bool = false) {
        guard !sessionInactive, !shouldPreserveScreensaver(),
              !zoneAttempted || (!usingZone && !safeZone.keepsUnlocked),
              !usingZone || zoneUnlockAllowed() else { return }
        let skipReason = shouldAttemptUnlock(
            manualLock: manualLock && !usingZone, presence: usingZone || ble.presence,
            unlockEnabled: ble.unlockRSSI != ble.UNLOCK_DISABLED,
            systemSleep: systemSleep, displaySleep: displaySleep,
            wakeWithoutUnlocking: prefs.bool(forKey: "wakeWithoutUnlocking"))
        // Screensaver dismissal still precedes the wake-only guard.
        if let reason = skipReason, reason != .wakeWithoutUnlocking {
            unlockLogger.info("unlock_skipped reason=\(reason.rawValue, privacy: .public)")
            return
        }

        if inScreensaver {
            // In screensaver, make sure Login panel is displayed
            let src = CGEventSource(stateID: .hidSystemState)
            // Esc key down and up
            CGEvent(keyboardEventSource: src, virtualKey: 0x35, keyDown: true)?.post(tap: .cghidEventTap)
            CGEvent(keyboardEventSource: src, virtualKey: 0x35, keyDown: false)?.post(tap: .cghidEventTap)
        }

        guard skipReason != .wakeWithoutUnlocking else {
            unlockLogger.info("unlock_skipped reason=wakeWithoutUnlocking")
            return
        }

        guard pendingUnlock == nil, isScreenLocked() else { return }
        unlockLogger.info("unlock_attempt")
        scheduleUnlock(usingZone: usingZone)
    }

    func scheduleUnlock(usingZone: Bool = false) {
        pendingUsesZone = usingZone
        pendingUnlock = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] timer in
            guard let self = self else { return }
            defer { if self.pendingUnlock === timer { self.cancelPendingUnlock() } }
            guard self.canSubmitUnlock(timer) else { return }
            // Share the per-lock limit with BLE so a later fix cannot retry a password.
            self.zoneAttempted = true
            guard let password = self.fetchPassword(warn: true) else {
                unlockLogger.error("unlock_skipped reason=password_unavailable")
                return
            }

            // Keychain may have run a nested event loop while presence changed.
            guard self.canSubmitUnlock(timer), self.fakeKeyStrokes(password, timer: timer) else {
                unlockLogger.info("unlock_skipped reason=typing_aborted")
                return
            }
            self.unlockedAt = Date().timeIntervalSince1970
            unlockLogger.info("password_typed")
            Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { [weak self] _ in
                guard let self = self else { return }
                if self.isScreenLocked() {
                    unlockLogger.info("unlock_still_locked")
                }
            }
            self.playNowPlaying()
            self.runScript("unlocked")
        }
    }

    @objc func onDisplayWake() {
        lockLogger.info("display_wake")
        displaySleep = false
        zoneSleepRequested = false
        zoneIdleTimer?.invalidate()
        zoneIdleTimer = nil
        updateZoneIdleTimer()
        zoneWakeRequested = false
        cancelWakeAttempts()
        if safeZone.keepsUnlocked { attemptZoneUnlock(refresh: true) }
        if pendingUnlock == nil { tryUnlockScreen() }
    }

    @objc func onDisplaySleep() {
        lockLogger.info("display_sleep")
        displaySleep = true
        updateZoneIdleTimer()
        cancelWakeAttempts()
        if safeZone.keepsDisplayAwake && safeZone.keepsUnlocked && isScreenLocked() {
            attemptZoneUnlock(refresh: true)
        }
    }

    @objc func onSystemWake() {
        lockLogger.info("system_wake")
        systemWakeTimer?.invalidate()
        systemWakeTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: false, block: { _ in
            lockLogger.info("system_wake_ready")
            NSApp.setActivationPolicy(.accessory) // Hide Dock icon again
            self.systemSleep = false
            if !self.sessionInactive {
                self.safeZone.resume()
                self.ble.resumeMonitoring()
            }
        })
    }
    
    @objc func onSystemSleep() {
        lockLogger.info("system_sleep")
        systemSleep = true
        systemWakeTimer?.invalidate()
        cancelWakeAttempts()
        deferredDeparture = nil
        safeZone.suspend()
        ble.suspendMonitoring()
        // Set activation policy to regular, so the CBCentralManager can scan for peripherals
        // when the Bluetooth will become on again.
        // This enables Dock icon but the screen is off anyway.
        NSApp.setActivationPolicy(.regular)
    }

    @objc func sessionResigned() {
        sessionInactive = true
        deferredDeparture = nil
        cancelWakeAttempts()
        safeZone.suspend()
        ble.suspendMonitoring()
    }

    @objc func sessionActivated() {
        sessionInactive = false
        if !systemSleep {
            safeZone.resume()
            ble.resumeMonitoring()
        }
    }

    @objc func onUnlock() {
        zoneAttempted = false
        zoneWakeRequested = false
        deferredDeparture = nil
        cancelWakeAttempts()
        unlockLogger.info("unlock_ok source=notification")
        Timer.scheduledTimer(withTimeInterval: 2, repeats: false, block: { _ in
            unlockLogger.info("unlock_notification_processed")
            if isForeignUnlock(now: Date().timeIntervalSince1970, unlockedAt: self.unlockedAt) {
                if self.ble.unlockRSSI != self.ble.UNLOCK_DISABLED {
                    self.runScript("intruded")
                }
                self.playNowPlaying()
            }
        })
        manualLock = false
        Timer.scheduledTimer(withTimeInterval: 2, repeats: false, block: { _ in
            checkUpdate()
        })
    }

    @objc func onLock() {
        deferredDeparture = nil
        attemptZoneUnlock(refresh: true)
        lockLogger.info("lock_verified source=notification")
    }

    @objc func onScreensaverStart() {
        lockLogger.info("screensaver_start")
        inScreensaver = true
        if shouldPreserveScreensaver() { cancelWakeAttempts() }
    }

    @objc func onScreensaverStop() {
        lockLogger.info("screensaver_stop")
        let deferred = shouldPreserveScreensaver()
        inScreensaver = false
        guard deferred, !zoneSleepRequested, !displaySleep, !systemSleep, !sessionInactive else { return }
        if safeZone.keepsUnlocked { attemptZoneUnlock(refresh: true) }
        if pendingUnlock == nil { tryUnlockScreen() }
    }

    @objc func selectDevice(item: NSMenuItem) {
        // The legacy shortcut may replace one device, never a saved multi-device rule.
        guard monitoredIDs.count <= 1, !invalidRule, ruleWindow == nil else {
            showRuleEditor()
            return
        }
        guard let uuid = deviceDict.first(where: { $0.value === item })?.key else { return }
        let id = uuid.uuidString
        let names = ble.devices[uuid].map { [id: $0.description] } ?? [:]
        // Re-selecting the same device must not erase its calibration.
        let thresholds = ble.thresholds.filter { $0.key == id }
        saveDeviceRule(.device(id), names: names, thresholds: thresholds)
    }

    func loadDeviceRule() {
        do {
            applyDeviceRule(try DeviceRuleStore.load(from: prefs))
        } catch {
            invalidRule = true
            applyDeviceRule(nil)
        }
    }

    @discardableResult
    func saveDeviceRule(_ rule: DeviceRule, names: [String: String],
                        thresholds: [String: DeviceThresholds]) -> Bool {
        let value = DeviceRuleStore.Configuration(rule: rule, names: names, thresholds: thresholds)
        do {
            try DeviceRuleStore.save(value, to: prefs)
            let saved = try DeviceRuleStore.load(from: prefs)
            guard saved?.rule == rule, saved?.thresholds == thresholds else {
                throw CocoaError(.fileWriteUnknown)
            }
            invalidRule = false
            applyDeviceRule(saved)
            return true
        } catch {
            errorModal(t("rule_invalid"))
            return false
        }
    }

    func applyDeviceRule(_ config: DeviceRuleStore.Configuration?) {
        ruleNames = config?.names ?? [:]
        if ble.rule != config?.rule { deferredDeparture = nil }
        let thresholds = config?.thresholds ?? [:]
        if ble.rule != config?.rule || ble.thresholds != thresholds {
            cancelWakeAttempts()
            lastRSSI = nil
            ble.startMonitoring(config?.rule, thresholds: thresholds)
        }
        let ids = monitoredIDs
        for (id, item) in deviceDict { item.state = ids.contains(id) ? .on : .off }
        if #available(macOS 12, *) {
            mainMenu.items.first { $0.submenu === deviceMenu }?.isHidden = ids.count > 1 || invalidRule
        }
        readingsChanged()
    }

    func errorModal(_ msg: String, info: String? = nil) {
        let alert = NSAlert()
        alert.messageText = msg
        alert.informativeText = info ?? ""
        alert.window.title = "BLEUnlock"
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
    
    func storePassword(_ password: String) {
        let pw = password.data(using: .utf8)!
        
        let query: [String: Any] = [
            String(kSecClass): kSecClassGenericPassword,
            String(kSecAttrAccount): NSUserName(),
            String(kSecAttrService): Bundle.main.bundleIdentifier ?? "BLEUnlock",
            String(kSecAttrLabel): "BLEUnlock",
            String(kSecValueData): pw,
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            let err = SecCopyErrorMessageString(status, nil)
            errorModal("Failed to store password to Keychain", info: err as String? ?? "Status \(status)")
            return
        }
    }

    func fetchPassword(warn: Bool = false) -> String? {
        let query: [String: Any] = [
            String(kSecClass): kSecClassGenericPassword,
            String(kSecAttrAccount): NSUserName(),
            String(kSecAttrService): Bundle.main.bundleIdentifier ?? "BLEUnlock",
            String(kSecReturnData): kCFBooleanTrue!,
            String(kSecMatchLimit): kSecMatchLimitOne,
        ]
        
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if (status == errSecItemNotFound) {
            unlockLogger.error("password_unavailable status=not_found")
            if warn {
                errorModal(t("password_not_set"))
            }
            return nil
        }
        guard status == errSecSuccess else {
            let info = SecCopyErrorMessageString(status, nil)
            errorModal("Failed to retrieve password", info: info as String? ?? "Status \(status)")
            return nil
        }
        guard let data = item as? Data else {
            errorModal("Failed to convert password")
            return nil
        }
        return String(data: data, encoding: .utf8)!
    }
    
    @objc func askPassword() {
        let msg = NSAlert()
        msg.addButton(withTitle: t("ok"))
        msg.addButton(withTitle: t("cancel"))
        msg.messageText = t("enter_password")
        msg.informativeText = t("password_info")
        msg.window.title = "BLEUnlock"

        let txt = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 20))
        msg.accessoryView = txt
        txt.becomeFirstResponder()
        NSApp.activate(ignoringOtherApps: true)
        let response = msg.runModal()
        
        if (response == .alertFirstButtonReturn) {
            let pw = txt.stringValue
            storePassword(pw)
        }
    }
    
    @objc func setRSSIThreshold() {
        let msg = NSAlert()
        msg.addButton(withTitle: t("ok"))
        msg.addButton(withTitle: t("cancel"))
        msg.messageText = t("enter_rssi_threshold")
        msg.informativeText = t("enter_rssi_threshold_info")
        msg.window.title = "BLEUnlock"
        
        let txt = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 20))
        txt.stringValue = String(ble.thresholdRSSI)
        msg.accessoryView = txt
        txt.becomeFirstResponder()
        NSApp.activate(ignoringOtherApps: true)
        let response = msg.runModal()
        
        if (response == .alertFirstButtonReturn) {
            guard let val = parseThreshold(txt.stringValue) else {
                lockLogger.info("threshold_rejected")
                NSSound.beep()
                return
            }
            ble.thresholdRSSI = val
            prefs.set(val, forKey: "thresholdRSSI")
        }
    }

    @objc func toggleWakeOnProximity(_ menuItem: NSMenuItem) {
        let value = !prefs.bool(forKey: "wakeOnProximity")
        menuItem.state = value ? .on : .off
        prefs.set(value, forKey: "wakeOnProximity")
        if !value { cancelWakeAttempts() }
    }

    @objc func setLockRSSI(_ menuItem: NSMenuItem) {
        let value = menuItem.tag
        prefs.set(value, forKey: "lockRSSI")
        if value == ble.LOCK_DISABLED { deferredDeparture = nil }
        ble.lockRSSI = value
    }
    
    @objc func setUnlockRSSI(_ menuItem: NSMenuItem) {
        let value = menuItem.tag
        prefs.set(value, forKey: "unlockRSSI")
        cancelPendingUnlock()
        ble.unlockRSSI = value
        if value == ble.UNLOCK_DISABLED { cancelWakeAttempts() }
        safeZone.editorChanged?()
    }

    @objc func setTimeout(_ menuItem: NSMenuItem) {
        let value = menuItem.tag
        prefs.set(value, forKey: "timeout")
        ble.signalTimeout = Double(value)
    }

    @objc func setLockDelay(_ menuItem: NSMenuItem) {
        let value = menuItem.tag
        prefs.set(value, forKey: "lockDelay")
        ble.proximityTimeout = Double(value)
    }

    @objc func toggleLaunchAtLogin(_ menuItem: NSMenuItem) {
        let launchAtLogin = !prefs.bool(forKey: "launchAtLogin")
        prefs.set(launchAtLogin, forKey: "launchAtLogin")
        menuItem.state = launchAtLogin ? .on : .off
        SMLoginItemSetEnabled(Bundle.main.bundleIdentifier! + ".Launcher" as CFString, launchAtLogin)
    }

    @objc func togglePauseNowPlaying(_ menuItem: NSMenuItem) {
        let pauseNowPlaying = !prefs.bool(forKey: "pauseItunes")
        prefs.set(pauseNowPlaying, forKey: "pauseItunes")
        menuItem.state = pauseNowPlaying ? .on : .off
    }
    
    @objc func toggleUseScreensaver(_ menuItem: NSMenuItem) {
        let value = !prefs.bool(forKey: "screensaver")
        prefs.set(value, forKey: "screensaver")
        menuItem.state = value ? .on : .off
    }

    @objc func toggleSleepDisplay(_ menuItem: NSMenuItem) {
        let value = !prefs.bool(forKey: "sleepDisplay")
        prefs.set(value, forKey: "sleepDisplay")
        menuItem.state = value ? .on : .off
    }
    
    @objc func togglePassiveMode(_ menuItem: NSMenuItem) {
        let passiveMode = !prefs.bool(forKey: "passiveMode")
        prefs.set(passiveMode, forKey: "passiveMode")
        menuItem.state = passiveMode ? .on : .off
        ble.setPassiveMode(passiveMode)
    }

    @objc func toggleWakeWithoutUnlocking(_ menuItem: NSMenuItem) {
        let wakeWithoutUnlocking = !prefs.bool(forKey: "wakeWithoutUnlocking")
        prefs.set(wakeWithoutUnlocking, forKey: "wakeWithoutUnlocking")
        if wakeWithoutUnlocking { cancelPendingUnlock() }
        safeZone.editorChanged?()
        menuItem.state = wakeWithoutUnlocking ? .on : .off
    }

    @objc func lockNow() {
        deferredDeparture = nil
        cancelWakeAttempts()
        guard !isScreenLocked() else { return }
        manualLock = true
        pauseNowPlaying()
        lockOrSaveScreen()
    }
    
    @objc func showAboutBox() {
        AboutBox.showAboutBox()
    }

    func constructRSSIMenu(_ menu: NSMenu, _ action: Selector) {
        menu.addItem(withTitle: t("closer"), action: nil, keyEquivalent: "")
        for proximity in stride(from: -30, to: -100, by: -5) {
            let item = menu.addItem(withTitle: "\(proximity) dBm", action: action, keyEquivalent: "")
            item.tag = proximity
        }
        menu.addItem(withTitle: t("farther"), action: nil, keyEquivalent: "")
        menu.delegate = self
    }
    
    func constructMenu() {
        monitorMenuItem = mainMenu.addItem(withTitle: t("device_not_set"), action: nil, keyEquivalent: "")
        
        var item: NSMenuItem

        item = mainMenu.addItem(withTitle: t("lock_now"), action: #selector(lockNow), keyEquivalent: "")
        mainMenu.addItem(NSMenuItem.separator())

        if #available(macOS 12, *) {
            mainMenu.addItem(withTitle: t("rule_edit"), action: #selector(showRuleEditor), keyEquivalent: "")
            mainMenu.addItem(withTitle: t("zone_title"), action: #selector(showZoneEditor), keyEquivalent: "")
        }
        item = mainMenu.addItem(withTitle: t("device"), action: nil, keyEquivalent: "")
        item.submenu = deviceMenu
        deviceMenu.delegate = self
        deviceMenu.addItem(withTitle: t("scanning"), action: nil, keyEquivalent: "")

        let unlockRSSIItem = mainMenu.addItem(withTitle: t("unlock_rssi"), action: nil, keyEquivalent: "")
        unlockRSSIItem.submenu = unlockRSSIMenu
        item = unlockRSSIMenu.addItem(withTitle: t("disabled"), action: #selector(setUnlockRSSI), keyEquivalent: "")
        item.tag = ble.UNLOCK_DISABLED
        constructRSSIMenu(unlockRSSIMenu, #selector(setUnlockRSSI))

        let lockRSSIItem = mainMenu.addItem(withTitle: t("lock_rssi"), action: nil, keyEquivalent: "")
        lockRSSIItem.submenu = lockRSSIMenu
        constructRSSIMenu(lockRSSIMenu, #selector(setLockRSSI))
        item = lockRSSIMenu.addItem(withTitle: t("disabled"), action: #selector(setLockRSSI), keyEquivalent: "")
        item.tag = ble.LOCK_DISABLED

        let lockDelayItem = mainMenu.addItem(withTitle: t("lock_delay"), action: nil, keyEquivalent: "")
        lockDelayItem.submenu = lockDelayMenu
        lockDelayMenu.addItem(withTitle: "2 " + t("seconds"), action: #selector(setLockDelay), keyEquivalent: "").tag = 2
        lockDelayMenu.addItem(withTitle: "5 " + t("seconds"), action: #selector(setLockDelay), keyEquivalent: "").tag = 5
        lockDelayMenu.addItem(withTitle: "15 " + t("seconds"), action: #selector(setLockDelay), keyEquivalent: "").tag = 15
        lockDelayMenu.addItem(withTitle: "30 " + t("seconds"), action: #selector(setLockDelay), keyEquivalent: "").tag = 30
        lockDelayMenu.addItem(withTitle: "1 " + t("minute"), action: #selector(setLockDelay), keyEquivalent: "").tag = 60
        lockDelayMenu.addItem(withTitle: "2 " + t("minutes"), action: #selector(setLockDelay), keyEquivalent: "").tag = 120
        lockDelayMenu.addItem(withTitle: "5 " + t("minutes"), action: #selector(setLockDelay), keyEquivalent: "").tag = 300
        lockDelayMenu.delegate = self

        let timeoutItem = mainMenu.addItem(withTitle: t("timeout"), action: nil, keyEquivalent: "")
        timeoutItem.submenu = timeoutMenu
        timeoutMenu.addItem(withTitle: "30 " + t("seconds"), action: #selector(setTimeout), keyEquivalent: "").tag = 30
        timeoutMenu.addItem(withTitle: "1 " + t("minute"), action: #selector(setTimeout), keyEquivalent: "").tag = 60
        timeoutMenu.addItem(withTitle: "2 " + t("minutes"), action: #selector(setTimeout), keyEquivalent: "").tag = 120
        timeoutMenu.addItem(withTitle: "5 " + t("minutes"), action: #selector(setTimeout), keyEquivalent: "").tag = 300
        timeoutMenu.addItem(withTitle: "10 " + t("minutes"), action: #selector(setTimeout), keyEquivalent: "").tag = 600
        timeoutMenu.delegate = self

        item = mainMenu.addItem(withTitle: t("wake_on_proximity"), action: #selector(toggleWakeOnProximity), keyEquivalent: "")
        if prefs.bool(forKey: "wakeOnProximity") {
            item.state = .on
        }

        item = mainMenu.addItem(withTitle: t("wake_without_unlocking"), action: #selector(toggleWakeWithoutUnlocking), keyEquivalent: "")
        if prefs.bool(forKey: "wakeWithoutUnlocking") {
            item.state = .on
        }

        item = mainMenu.addItem(withTitle: t("pause_now_playing"), action: #selector(togglePauseNowPlaying), keyEquivalent: "")
        if prefs.bool(forKey: "pauseItunes") {
            item.state = .on
        }

        item = mainMenu.addItem(withTitle: t("use_screensaver_to_lock"), action: #selector(toggleUseScreensaver), keyEquivalent: "")
        if prefs.bool(forKey: "screensaver") {
            item.state = .on
        }

        item = mainMenu.addItem(withTitle: t("sleep_display"), action: #selector(toggleSleepDisplay), keyEquivalent: "")
        if prefs.bool(forKey: "sleepDisplay") {
            item.state = .on
        }
        
        mainMenu.addItem(withTitle: t("set_password"), action: #selector(askPassword), keyEquivalent: "")

        item = mainMenu.addItem(withTitle: t("passive_mode"), action: #selector(togglePassiveMode), keyEquivalent: "")
        item.state = prefs.bool(forKey: "passiveMode") ? .on : .off
        
        item = mainMenu.addItem(withTitle: t("launch_at_login"), action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        item.state = prefs.bool(forKey: "launchAtLogin") ? .on : .off
        
        mainMenu.addItem(withTitle: t("set_rssi_threshold"), action: #selector(setRSSIThreshold),
                         keyEquivalent: "")

        mainMenu.addItem(NSMenuItem.separator())
        mainMenu.addItem(withTitle: t("about"), action: #selector(showAboutBox), keyEquivalent: "")
        mainMenu.addItem(NSMenuItem.separator())
        mainMenu.addItem(withTitle: t("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        installStatusMenu()
    }

    func checkAccessibility() {
        guard ble.unlockRSSI != ble.UNLOCK_DISABLED && !prefs.bool(forKey: "wakeWithoutUnlocking") else { return }
        if !CGPreflightPostEventAccess() {
            CGRequestPostEventAccess()
        }
    }

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        if let button = statusItem.button {
            button.image = NSImage(named: "StatusBarDisconnected")
            constructMenu()
        }
        ble.delegate = self
        let lockRSSI = prefs.integer(forKey: "lockRSSI")
        if lockRSSI != 0 {
            ble.lockRSSI = lockRSSI
        }
        let unlockRSSI = prefs.integer(forKey: "unlockRSSI")
        if unlockRSSI != 0 {
            ble.unlockRSSI = unlockRSSI
        }
        let timeout = prefs.integer(forKey: "timeout")
        if timeout != 0 {
            ble.signalTimeout = Double(timeout)
        }
        ble.setPassiveMode(prefs.bool(forKey: "passiveMode"))
        let thresholdRSSI = prefs.integer(forKey: "thresholdRSSI")
        if thresholdRSSI != 0 {
            ble.thresholdRSSI = thresholdRSSI
        }
        let lockDelay = prefs.integer(forKey: "lockDelay")
        if lockDelay != 0 {
            ble.proximityTimeout = Double(lockDelay)
        }

        safeZone.changed = { [weak self] in self?.safeZoneChanged() }
        safeZone.resume()
        loadDeviceRule()
        NSUserNotificationCenter.default.delegate = self

        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(sessionResigned), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(sessionActivated), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(onDisplaySleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(onDisplayWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        nc.addObserver(self, selector: #selector(onSystemSleep), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(onSystemWake), name: NSWorkspace.didWakeNotification, object: nil)

        let dnc = DistributedNotificationCenter.default
        dnc.addObserver(self, selector: #selector(onLock), name: NSNotification.Name(rawValue: "com.apple.screenIsLocked"), object: nil)
        dnc.addObserver(self, selector: #selector(onUnlock), name: NSNotification.Name(rawValue: "com.apple.screenIsUnlocked"), object: nil)
        dnc.addObserver(self, selector: #selector(onScreensaverStart), name: NSNotification.Name(rawValue: "com.apple.screensaver.didstart"), object: nil)
        dnc.addObserver(self, selector: #selector(onScreensaverStop), name: NSNotification.Name(rawValue: "com.apple.screensaver.didstop"), object: nil)

        if ble.unlockRSSI != ble.UNLOCK_DISABLED && !prefs.bool(forKey: "wakeWithoutUnlocking") && fetchPassword() == nil {
            askPassword()
        }
        checkAccessibility()
        checkUpdate()

        // Hide dock icon.
        // This is required because we can't have LSUIElement set to true in Info.plist,
        // otherwise CBCentralManager.scanForPeripherals won't work.
        NSApp.setActivationPolicy(.accessory)
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        sessionInactive = true
        deferredDeparture = nil
        safeZone.suspend()
        cancelWakeAttempts()
    }
}
