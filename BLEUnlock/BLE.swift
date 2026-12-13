import Foundation
import CoreBluetooth
import os

private let bleLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "ble")

let DeviceInformation = CBUUID(string:"180A")
let ManufacturerName = CBUUID(string:"2A29")
let ModelName = CBUUID(string:"2A24")
let ExposureNotification = CBUUID(string:"FD6F")

func getMACFromUUID(_ uuid: String) -> String? {
    guard let plist = NSDictionary(contentsOfFile: "/Library/Preferences/com.apple.Bluetooth.plist") else { return nil }
    guard let cbcache = plist["CoreBluetoothCache"] as? NSDictionary else { return nil }
    guard let device = cbcache[uuid] as? NSDictionary else { return nil }
    return device["DeviceAddress"] as? String
}

func getNameFromMAC(_ mac: String) -> String? {
    guard let plist = NSDictionary(contentsOfFile: "/Library/Preferences/com.apple.Bluetooth.plist") else { return nil }
    guard let devcache = plist["DeviceCache"] as? NSDictionary else { return nil }
    guard let device = devcache[mac] as? NSDictionary else { return nil }
    if let name = device["Name"] as? String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if trimmed == "" { return nil }
        return trimmed
    }
    return nil
}

class Device: NSObject {
    let uuid : UUID!
    var peripheral : CBPeripheral?
    var manufacture : String?
    var model : String?
    var advData: Data?
    var rssi: Int = 0
    var scanTimer: Timer?
    var lastSeen = 0.0
    var macAddr: String?
    var blName: String?
    
    override var description: String {
        get {
            if macAddr == nil || blName == nil {
                if let info = getLEDeviceInfoFromUUID(uuid.description) {
                    blName = info.name
                    macAddr = info.macAddr
                }
            }
            if macAddr == nil {
                macAddr = getMACFromUUID(uuid.description)
            }
            if let mac = macAddr {
                if blName == nil {
                    blName = getNameFromMAC(mac)
                }
                if let name = blName {
                    // If it's just "iPhone" or "iPad", there's a chance we can get the model name in the following code
                    if name != "iPhone" && name != "iPad" {
                        return name
                    }
                }
            }
            if let manu = manufacture {
                if let mod = model {
                    if manu == "Apple Inc." && appleDeviceNames[mod] != nil {
                        return appleDeviceNames[mod]!
                    }
                    return String(format: "%@/%@", manu, mod)
                } else {
                    return manu
                }
            }
            if let name = peripheral?.name {
                if name.trimmingCharacters(in: .whitespaces).count != 0 {
                    return name
                }
            }
            if let mod = model {
                return mod
            }
            // iBeacon
            if let adv = advData {
                if adv.count >= 25 {
                    var iBeaconPrefix : [uint16] = [0x004c, 0x01502]
                    if adv[0...3] == Data(bytes: &iBeaconPrefix, count: 4) {
                        let major = uint16(adv[20]) << 8 | uint16(adv[21])
                        let minor = uint16(adv[22]) << 8 | uint16(adv[23])
                        let tx = Int8(bitPattern: adv[24])
                        let distance = pow(10, Double(Int(tx) - rssi)/20.0)
                        let d = String(format:"%.1f", distance)
                        return "iBeacon [\(major), \(minor)] \(d)m"
                    }
                }
            }
            if let name = blName {
                return name
            }
            if let mac = macAddr {
                return mac // better than uuid
            }
            return uuid.description
        }
    }

    init(uuid _uuid: UUID) {
        uuid = _uuid
    }
}

protocol BLEDelegate: AnyObject {
    func newDevice(device: Device)
    func updateDevice(device: Device)
    func removeDevice(device: Device)
    func readingsChanged()
    func presenceUncertain()
    func updatePresence(presence: Bool, reason: String)
    func bluetoothStateChanged()
    func bluetoothPowerWarn()
}

// A picker entry can expire while the same peripheral is still being polled.
// Keep the connection, measurements and deadlines independent of that entry.
private final class DeviceMonitor {
    let id: UUID
    var peripheral: CBPeripheral?
    var state: ProximityState = .unknown
    var samples: [Int] = []
    var proximityTimer: Timer?
    var signalTimer: Timer?
    var activeModeTimer: Timer?
    var connectionTimer: Timer?
    var lastReadAt = 0.0
    var readPending = false
    var discardRead = false
    var measuredAt: TimeInterval?
    var eligible = false
    var freshnessTimer: Timer?

    // A late callback or a stalled run loop must not extend the active read budget.
    static let freshness: TimeInterval = 10

    func isFresh(at now: TimeInterval) -> Bool {
        guard let time = measuredAt, now >= time, now - time < Self.freshness else { return false }
        return activeModeTimer == nil || peripheral?.state == .connected
    }

    func revokeEvidence() {
        measuredAt = nil
        samples.removeAll()
        eligible = false
        freshnessTimer?.invalidate()
        freshnessTimer = nil
    }

    init(_ id: UUID) { self.id = id }

    var reading: Int? {
        samples.isEmpty ? nil : samples.reduce(0, +) / samples.count
    }

    func clearConnection() {
        activeModeTimer?.invalidate()
        activeModeTimer = nil
        connectionTimer?.invalidate()
        connectionTimer = nil
        lastReadAt = 0
        readPending = false
        discardRead = false
        revokeEvidence()
        peripheral = nil
    }

    func clearMeasurements() {
        revokeEvidence()
        proximityTimer?.invalidate()
        proximityTimer = nil
    }

    deinit {
        clearConnection()
        clearMeasurements()
        signalTimer?.invalidate()
    }
}

class BLE: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    let UNLOCK_DISABLED = 1
    let LOCK_DISABLED = -100
    var centralMgr: CBCentralManager!
    var devices: [UUID: Device] = [:]
    weak var delegate: BLEDelegate?
    private(set) var scanMode = false
    private(set) var rule: DeviceRule?
    private(set) var thresholds: [String: DeviceThresholds] = [:]
    private(set) var state: ProximityState = .unknown
    // Keep the lock grace period independent from eligibility to wake or unlock.
    var presence: Bool { state == .near }
    var canUnlock: Bool { unlockRSSI != UNLOCK_DISABLED && currentMatch != nil }
    var displayState: ProximityState { presence && currentMatch == nil ? .unknown : state }
    private var reportedMatch = false
    private var lastMatchAt: TimeInterval?
    private var uncertaintyTimer: Timer?

    private var currentMatch: TimeInterval? {
        guard !suspended, centralMgr.state == .poweredOn, let rule = rule else { return nil }
        let now = ProcessInfo.processInfo.systemUptime
        var times: [String: Double] = [:]
        for monitor in monitors.values where monitor.eligible && monitor.isFresh(at: now) {
            times[monitor.id.uuidString] = monitor.measuredAt
        }
        return rule.latestMatch(times)
    }
    private var monitors: [UUID: DeviceMonitor] = [:]
    private var suspended = false
    private(set) var lastDecision: ProximityState = .unknown
    var lockRSSI = DeviceThresholds.defaults.lock {
        didSet {
            guard oldValue != lockRSSI else { return }
            if oldValue == LOCK_DISABLED { lastDecision = .unknown }
            let modeChanged = oldValue == LOCK_DISABLED || lockRSSI == LOCK_DISABLED
            refreshMeasurements { modeChanged || thresholds[$0] == nil }
        }
    }
    var unlockRSSI = DeviceThresholds.defaults.unlock {
        didSet {
            guard oldValue != unlockRSSI else { return }
            let modeChanged = oldValue == UNLOCK_DISABLED || unlockRSSI == UNLOCK_DISABLED
            refreshMeasurements { modeChanged || thresholds[$0] == nil }
        }
    }
    var proximityTimeout = 5.0 {
        didSet { if proximityTimeout != oldValue { refreshMeasurements() } }
    }
    var signalTimeout = 60.0 {
        didSet { if signalTimeout != oldValue { refreshMeasurements() } }
    }
    var powerWarn = true
    private(set) var passiveMode = false
    var thresholdRSSI = -70 {
        didSet {
            for device in devices.values.filter({ $0.rssi < thresholdRSSI }) { removeFromPicker(device) }
        }
    }

    func reading(for id: UUID) -> Int? {
        guard let monitor = monitors[id], monitor.isFresh(at: ProcessInfo.processInfo.systemUptime) else { return nil }
        return monitor.reading
    }

    func calibrationReading(for id: UUID) -> Int? {
        // Picker advertisements must not bring back a revoked monitor measurement.
        if monitors[id] != nil { return reading(for: id) }
        guard let device = devices[id],
              ProcessInfo.processInfo.systemUptime - device.lastSeen < DeviceMonitor.freshness else { return nil }
        return device.rssi
    }

    func displayState(for id: UUID) -> ProximityState {
        guard let monitor = monitors[id] else { return .unknown }
        if monitor.state == .near && (!monitor.eligible || reading(for: id) == nil) { return .unknown }
        return monitor.state
    }

    func state(for id: UUID) -> ProximityState { monitors[id]?.state ?? .unknown }
    func isActive(for id: UUID) -> Bool { monitors[id]?.activeModeTimer != nil }

    func name(for id: UUID) -> String? {
        for name in [devices[id]?.blName, monitors[id]?.peripheral?.name, devices[id]?.peripheral?.name,
                     devices[id]?.model, devices[id]?.manufacture] {
            if let value = name?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
                return value
            }
        }
        return nil
    }

    private func updateScanning() {
        guard centralMgr.state == .poweredOn else { return }
        let needed = !suspended && (scanMode || monitors.values.contains { $0.activeModeTimer == nil })
        if needed && !centralMgr.isScanning {
            centralMgr.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
            bleLogger.debug("scan_started")
        } else if !needed && centralMgr.isScanning {
            centralMgr.stopScan()
        }
    }

    func startScanning() {
        scanMode = true
        updateScanning()
    }

    func stopScanning() {
        scanMode = false
        updateScanning()
    }

    private func disconnect(_ monitor: DeviceMonitor) {
        let peripheral = monitor.peripheral
        monitor.clearConnection()
        if let peripheral = peripheral, centralMgr.state == .poweredOn,
           peripheral.state == .connected || peripheral.state == .connecting {
            centralMgr.cancelPeripheralConnection(peripheral)
        }
    }

    func setPassiveMode(_ mode: Bool) {
        guard mode != passiveMode else { return }
        passiveMode = mode
        if mode {
            // A picker-only connection can suppress advertisements after the picker closes.
            for device in devices.values {
                if let peripheral = device.peripheral, monitors[device.uuid]?.peripheral !== peripheral,
                   centralMgr.state == .poweredOn, peripheral.state == .connected || peripheral.state == .connecting {
                    centralMgr.cancelPeripheralConnection(peripheral)
                }
            }
            for monitor in monitors.values { disconnect(monitor) }
        }
        updateScanning()
        publish("lost")
    }

    func startMonitoring(_ newRule: DeviceRule?, thresholds: [String: DeviceThresholds] = [:]) {
        let ids = Set(newRule?.identifiers ?? [])
        guard let newRule = newRule, newRule.isValid,
              ids.allSatisfy({ UUID(uuidString: $0)?.uuidString == $0 }),
              thresholds.allSatisfy({ ids.contains($0.key) && $0.value.isValid }) else {
            rule = nil
            self.thresholds = [:]
            resetMonitoring()
            return
        }

        let previous = self.thresholds
        self.thresholds = thresholds
        if rule == newRule {
            refreshMeasurements { previous[$0] != thresholds[$0] }
        } else {
            rule = newRule
            resetMonitoring()
        }
    }

    func suspendMonitoring() {
        guard !suspended else { return }
        suspended = true
        clearPicker()
        resetMonitoring()
    }

    func resumeMonitoring() {
        guard suspended else { return }
        suspended = false
        resetMonitoring()
    }

    private func resetMonitoring() {
        let previous = Set(monitors.keys)
        for monitor in monitors.values { disconnect(monitor) }
        monitors.removeAll()
        state = .unknown
        lastDecision = .unknown
        reportedMatch = false
        lastMatchAt = nil
        uncertaintyTimer?.invalidate()
        uncertaintyTimer = nil
        if !suspended, let rule = rule {
            for id in rule.identifiers.compactMap(UUID.init(uuidString:)) {
                let monitor = DeviceMonitor(id)
                monitors[id] = monitor
                // Arm even if the peripheral never advertises.
                resetSignalTimer(monitor)
            }
        }
        delegate?.presenceUncertain()
        // A picker connection can suppress advertisements. Adopt only a new selection's
        // transport and request a fresh read, never the picker's cached signal.
        if !passiveMode && centralMgr.state == .poweredOn {
            for monitor in monitors.values where !previous.contains(monitor.id) {
                if let peripheral = devices[monitor.id]?.peripheral,
                   peripheral.state == .connected || peripheral.state == .connecting {
                    monitor.peripheral = peripheral
                    connect(peripheral, for: monitor)
                }
            }
        }
        updateScanning()
        delegate?.readingsChanged()
    }

    private func refreshMeasurements(where changed: (String) -> Bool = { _ in true }) {
        let affected = monitors.values.filter { changed($0.id.uuidString) }
        guard !affected.isEmpty else { return }
        // Revoke only affected evidence. An unchanged OR branch can still
        // satisfy the rule, and unrelated signal deadlines must not move.
        for monitor in affected {
            monitor.state = .unknown
            monitor.clearMeasurements()
            resetSignalTimer(monitor)
        }
        if lastMatchAt != nil { lastMatchAt = ProcessInfo.processInfo.systemUptime }
        uncertaintyTimer?.invalidate()
        uncertaintyTimer = nil
        publish("lost", edited: true)
        guard centralMgr.state == .poweredOn else { return }
        for monitor in affected where monitor.activeModeTimer != nil {
            // CoreBluetooth supplies no request identifier. Drain the outstanding
            // reply before issuing the first read under the new thresholds.
            if monitor.readPending {
                monitor.discardRead = true
            } else {
                requestReading(for: monitor)
            }
        }
    }

    private func evaluatedState() -> ProximityState {
        guard let rule = rule else { return .unknown }
        var states: [String: ProximityState] = [:]
        for (id, monitor) in monitors { states[id.uuidString] = monitor.state }
        return rule.evaluate(states)
    }

    private func departureState() -> ProximityState {
        let next = evaluatedState()
        // An OR branch can advertise indefinitely between the two thresholds.
        // Only bound uncertainty after a complete match, never at startup.
        guard next == .unknown, lockRSSI != LOCK_DISABLED, rule?.hasAlternatives == true,
              let matchedAt = lastMatchAt else {
            uncertaintyTimer?.invalidate()
            uncertaintyTimer = nil
            if next == .away { lastMatchAt = nil }
            return next
        }
        let remaining = signalTimeout - (ProcessInfo.processInfo.systemUptime - matchedAt)
        guard remaining > 0 else { return .away }
        if uncertaintyTimer == nil {
            let timer = Timer(timeInterval: remaining, repeats: false) { [weak self] timer in
                guard let self = self, self.uncertaintyTimer === timer else { return }
                self.uncertaintyTimer = nil
                self.publish("lost")
            }
            uncertaintyTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
        return .unknown
    }

    private func publish(_ reason: String, edited: Bool = false) {
        let previousMatch = reportedMatch
        let match = currentMatch
        reportedMatch = match != nil
        if let match = match { lastMatchAt = match }
        state = departureState()
        delegate?.readingsChanged()
        if state == .away {
            guard lastDecision != .away else { return }
            lastDecision = .away
            let lost = reason == "lost" || evaluatedState() == .unknown
            if lost {
                bleLogger.info("presence present=false reason=lost")
            } else {
                bleLogger.info("presence present=false reason=away")
            }
            delegate?.updatePresence(presence: false, reason: lost ? "lost" : "away")
        } else if reportedMatch && !previousMatch {
            lastDecision = .near
            bleLogger.info("presence present=true reason=close")
            delegate?.updatePresence(presence: true, reason: "close")
        } else if (previousMatch && !reportedMatch) || (edited && state == .unknown) {
            delegate?.presenceUncertain()
        }
    }

    private func resetSignalTimer(_ monitor: DeviceMonitor) {
        monitor.signalTimer?.invalidate()
        let timer = Timer(timeInterval: signalTimeout, repeats: false) { [weak self, weak monitor] timer in
            guard let self = self, let monitor = monitor, monitor.signalTimer === timer else { return }
            monitor.signalTimer = nil
            monitor.clearMeasurements()
            monitor.state = self.effectiveThresholds(for: monitor.id) == nil ? .unknown : .away
            self.publish("lost")
        }
        monitor.signalTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func effectiveThresholds(for id: UUID) -> DeviceThresholds? {
        guard lockRSSI != LOCK_DISABLED || unlockRSSI != UNLOCK_DISABLED else { return nil }
        let custom = thresholds[id.uuidString]
        let lock = custom?.lock ?? lockRSSI
        let unlock = custom?.unlock ?? unlockRSSI
        // Global switches govern every device. A single enabled action uses
        // its own threshold in both directions, including custom thresholds.
        let limits = DeviceThresholds(lock: lockRSSI == LOCK_DISABLED ? unlock : lock,
                                      unlock: unlockRSSI == UNLOCK_DISABLED ? lock : unlock)
        return limits.isValid ? limits : nil
    }

    private func record(_ rssi: Int, for monitor: DeviceMonitor) {
        bleLogger.debug("rssi_sample rssi=\(rssi)")
        let limits = effectiveThresholds(for: monitor.id)
        let now = ProcessInfo.processInfo.systemUptime
        if !monitor.isFresh(at: now) {
            // A callback can beat its overdue timer after the main loop stalls.
            if reportedMatch && currentMatch == nil { publish("lost") }
            monitor.eligible = false
        }
        if let limits = limits {
            if rssi >= limits.unlock {
                if monitor.state != .near { monitor.clearMeasurements() }
                monitor.state = .near
                monitor.eligible = true
            } else if rssi < limits.lock {
                monitor.eligible = false
            } else if !monitor.eligible && monitor.state == .near {
                // The hysteresis band can maintain uninterrupted proximity,
                // but it cannot restore a match revoked by loss or weakness.
                monitor.state = .unknown
            }
        }
        monitor.measuredAt = now
        monitor.freshnessTimer?.invalidate()
        let expiry = Timer(timeInterval: DeviceMonitor.freshness, repeats: false) { [weak self, weak monitor] timer in
            guard let self = self, let monitor = monitor, monitor.freshnessTimer === timer else { return }
            monitor.revokeEvidence()
            self.publish("lost")
        }
        monitor.freshnessTimer = expiry
        RunLoop.main.add(expiry, forMode: .common)
        if monitor.samples.count >= 5 { monitor.samples.removeFirst() }
        monitor.samples.append(rssi)
        // An initial value in the hysteresis band authorizes neither action.
        let belowLock = limits.map { (monitor.reading ?? rssi) < $0.lock } ?? false
        if !belowLock {
            monitor.proximityTimer?.invalidate()
            monitor.proximityTimer = nil
        } else if monitor.state != .away && monitor.proximityTimer == nil {
            let timer = Timer(timeInterval: proximityTimeout, repeats: false) { [weak self, weak monitor] timer in
                guard let self = self, let monitor = monitor, monitor.proximityTimer === timer else { return }
                monitor.proximityTimer = nil
                monitor.state = .away
                monitor.eligible = false
                self.publish("away")
            }
            monitor.proximityTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
        resetSignalTimer(monitor)
        publish("close")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bleLogger.info("bluetooth_state state=\(central.state.rawValue)")
        if central.state == .poweredOn {
            updateScanning()
            powerWarn = false
        } else {
            clearPicker()
            for monitor in monitors.values {
                monitor.clearConnection()
                monitor.clearMeasurements()
                // Keep the last valid signal's deadline, even during a radio outage.
                if monitor.state == .near { monitor.state = .unknown }
            }
            publish("lost")
            if central.state == .poweredOff && powerWarn {
                powerWarn = false
                delegate?.bluetoothPowerWarn()
            }
        }
        delegate?.bluetoothStateChanged()
    }

    private func clearPicker() {
        for device in Array(devices.values) { removeFromPicker(device) }
    }

    private func removeFromPicker(_ device: Device) {
        guard devices[device.uuid] === device else { return }
        device.scanTimer?.invalidate()
        device.scanTimer = nil
        devices.removeValue(forKey: device.uuid)
        if !passiveMode, monitors[device.uuid] == nil, let peripheral = device.peripheral,
           centralMgr.state == .poweredOn, peripheral.state == .connected || peripheral.state == .connecting {
            centralMgr.cancelPeripheralConnection(peripheral)
        }
        delegate?.removeDevice(device: device)
    }

    private func resetScanTimer(device: Device, retainingName: Bool = false) {
        device.scanTimer?.invalidate()
        let age = DeviceMonitor.freshness
        let delay = retainingName ? signalTimeout - age : min(signalTimeout, age)
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self, weak device] timer in
            guard let self = self, let device = device, device.scanTimer === timer else { return }
            // Connected devices may stop advertising. Keep the picker name until
            // its original deadline, while hiding the expired calibration value.
            if !retainingName && device.peripheral?.state == .connected && self.signalTimeout > age {
                self.resetScanTimer(device: device, retainingName: true)
                self.delegate?.updateDevice(device: device)
            } else {
                self.removeFromPicker(device)
            }
        }
        device.scanTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func connect(_ peripheral: CBPeripheral, for monitor: DeviceMonitor) {
        guard monitors[monitor.id] === monitor, monitor.peripheral === peripheral,
              !passiveMode, centralMgr.state == .poweredOn else { return }
        if peripheral.state == .connected {
            startActiveRSSIPolling(peripheral, for: monitor)
            return
        }
        guard monitor.connectionTimer == nil,
              peripheral.state == .disconnected || peripheral.state == .connecting else { return }
        if peripheral.state == .disconnected {
            bleLogger.info("connection_requested")
            centralMgr.connect(peripheral, options: nil)
        }
        let timer = Timer(timeInterval: 60, repeats: false) { [weak self, weak monitor] timer in
            guard let self = self, let monitor = monitor, monitor.connectionTimer === timer else { return }
            bleLogger.error("connection_timeout")
            self.disconnect(monitor)
            self.updateScanning()
            self.publish("lost")
        }
        monitor.connectionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func requestReading(for monitor: DeviceMonitor) {
        guard !monitor.readPending, let peripheral = monitor.peripheral, peripheral.state == .connected else { return }
        monitor.readPending = true
        peripheral.readRSSI()
    }

    private func startActiveRSSIPolling(_ peripheral: CBPeripheral, for monitor: DeviceMonitor) {
        guard monitor.activeModeTimer == nil, !passiveMode else { return }
        monitor.connectionTimer?.invalidate()
        monitor.connectionTimer = nil
        peripheral.delegate = self
        bleLogger.info("mode_changed reason=active")
        // A rejected initial sample gets retries but never refreshes this deadline.
        let startedAt = ProcessInfo.processInfo.systemUptime
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self, weak monitor] timer in
            guard let self = self, let monitor = monitor, monitor.activeModeTimer === timer,
                  let peripheral = monitor.peripheral else { return }
            if ProcessInfo.processInfo.systemUptime > max(monitor.lastReadAt, startedAt) + DeviceMonitor.freshness {
                bleLogger.info("mode_changed reason=read_timeout")
                self.disconnect(monitor)
                self.updateScanning()
                self.publish("lost")
            } else if peripheral.state == .connected {
                self.requestReading(for: monitor)
            } else {
                monitor.clearConnection()
                monitor.peripheral = peripheral
                self.updateScanning()
                self.connect(peripheral, for: monitor)
                self.publish("lost")
            }
        }
        monitor.activeModeTimer = timer
        RunLoop.main.add(timer, forMode: .common)
        updateScanning()
        delegate?.readingsChanged()
        requestReading(for: monitor)
    }

    // MARK: - CBCentralManagerDelegate

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        guard !suspended, central.state == .poweredOn, central.isScanning else { return }
        guard let rssi = acceptedRSSI(raw: RSSI.intValue, error: nil) else {
            bleLogger.debug("rssi_rejected source=discovery reason=nonnegative")
            return
        }
        let id = peripheral.identifier
        if let monitor = monitors[id], monitor.activeModeTimer == nil,
           passiveMode || monitor.peripheral == nil || monitor.peripheral === peripheral {
            monitor.peripheral = peripheral
            record(rssi, for: monitor)
            if !passiveMode { connect(peripheral, for: monitor) }
        }

        guard scanMode else { return }
        if let uuids = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID],
           uuids.contains(ExposureNotification) { return }
        guard rssi >= thresholdRSSI else {
            if let device = devices[id] { removeFromPicker(device) }
            return
        }
        if let device = devices[id] {
            device.lastSeen = ProcessInfo.processInfo.systemUptime
            device.rssi = rssi
            delegate?.updateDevice(device: device)
            resetScanTimer(device: device)
        } else {
            let device = Device(uuid: id)
            device.peripheral = peripheral
            device.lastSeen = ProcessInfo.processInfo.systemUptime
            device.rssi = rssi
            device.blName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
            device.advData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
            devices[id] = device
            if !passiveMode && monitors[id] == nil { central.connect(peripheral, options: nil) }
            delegate?.newDevice(device: device)
            resetScanTimer(device: device)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard !suspended, central.state == .poweredOn, peripheral.state == .connected else { return }
        let id = peripheral.identifier
        let inspecting = scanMode && devices[id]?.peripheral === peripheral && !passiveMode
        if inspecting {
            peripheral.delegate = self
            peripheral.discoverServices([DeviceInformation])
        }
        if !passiveMode, let monitor = monitors[id], monitor.peripheral === peripheral {
            bleLogger.info("connection_established")
            startActiveRSSIPolling(peripheral, for: monitor)
        } else if !inspecting {
            central.cancelPeripheralConnection(peripheral)
        }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        connectionEnded(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        connectionEnded(peripheral)
    }

    private func connectionEnded(_ peripheral: CBPeripheral) {
        guard let monitor = monitors[peripheral.identifier], monitor.peripheral === peripheral,
              peripheral.state == .disconnected else { return }
        monitor.clearConnection()
        updateScanning()
        publish("lost")
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard !suspended, !passiveMode, centralMgr.state == .poweredOn,
              let monitor = monitors[peripheral.identifier], monitor.peripheral === peripheral,
              monitor.activeModeTimer != nil, peripheral.state == .connected else { return }
        monitor.readPending = false
        if monitor.discardRead {
            monitor.discardRead = false
            requestReading(for: monitor)
            return
        }
        guard let rssi = acceptedRSSI(raw: RSSI.intValue, error: error) else {
            bleLogger.debug("rssi_rejected source=read")
            return
        }
        monitor.lastReadAt = ProcessInfo.processInfo.systemUptime
        record(rssi, for: monitor)
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverServices error: Error?) {
        if let services = peripheral.services {
            for service in services {
                if service.uuid == DeviceInformation {
                    peripheral.discoverCharacteristics([ManufacturerName, ModelName], for: service)
                }
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?)
    {
        if let chars = service.characteristics {
            for chara in chars {
                if chara.uuid == ManufacturerName || chara.uuid == ModelName {
                    peripheral.readValue(for:chara)
                }
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?)
    {
        if let value = characteristic.value {
            let str: String? = String(data: value, encoding: .utf8)
            if let s = str {
                if let device = devices[peripheral.identifier], device.peripheral === peripheral {
                    if characteristic.uuid == ManufacturerName {
                        device.manufacture = s
                        delegate?.updateDevice(device: device)
                    }
                    if characteristic.uuid == ModelName {
                        device.model = s
                        delegate?.updateDevice(device: device)
                    }
                    if device.manufacture != nil && device.model != nil && monitors[peripheral.identifier] == nil {
                        centralMgr.cancelPeripheralConnection(peripheral)
                    }
                }
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral,
                    didModifyServices invalidatedServices: [CBService])
    {
        peripheral.discoverServices([DeviceInformation])
    }
    //MARK:CBPeripheralDelegate end -

    override init() {
        super.init()
        centralMgr = CBCentralManager(delegate: self, queue: nil)
    }
}
