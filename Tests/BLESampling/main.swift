import Foundation

// A controlled clock and inert BLE boundary exercise the extracted production methods.
struct Date {
    static var now = 1_000.0
    var timeIntervalSince1970: Double { Self.now }
}
struct TestLogger {
    func info(_ message: String) {}
    func debug(_ message: String) {}
}
let bleLogger = TestLogger()
let DeviceInformation = 1
final class CBPeripheral: Equatable {
    enum State { case connected, disconnected }
    static func == (left: CBPeripheral, right: CBPeripheral) -> Bool { left === right }
    weak var delegate: BLESampling?
    var state = State.connected
    var reads = 0
    var discoveries = 0
    var onRead: (() -> Void)?
    func readRSSI() { reads += 1; onRead?() }
    func discoverServices(_ services: [Int]) { discoveries += 1 }
}
final class CBCentralManager {
    var stops = 0
    var cancellations = 0
    func stopScan() { stops += 1 }
    func cancelPeripheralConnection(_ peripheral: CBPeripheral) { cancellations += 1 }
}
final class BLESampling {
    var activeModeTimer: Timer?
    var connectionTimer: Timer?
    var passiveMode = false
    var scanMode = false
    var monitoredPeripheral: CBPeripheral?
    var lastReadAt = 0.0
    var accepted: [Int] = []
    var scans = 0
    var reconnects = 0
    let centralMgr = CBCentralManager()
    func updateMonitoredPeripheral(_ rssi: Int) { accepted.append(rssi) }
    func scanForPeripherals() { scans += 1 }
    func connectMonitoredPeripheral() { reconnects += 1 }
}
var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}
func fixture() -> (BLESampling, CBPeripheral) {
    Date.now = 1_000
    let ble = BLESampling()
    let peripheral = CBPeripheral()
    ble.monitoredPeripheral = peripheral
    return (ble, peripheral)
}

do {
    let (ble, peripheral) = fixture()
    let connecting = Timer(timeInterval: 60, repeats: false) { _ in }
    ble.connectionTimer = connecting
    peripheral.onRead = {
        check(ble.activeModeTimer != nil, "retry timer exists before initial read callback")
        ble.peripheral(peripheral, didReadRSSI: 127, error: nil)
    }
    ble.centralManager(ble.centralMgr, didConnect: peripheral)
    check(peripheral.delegate === ble, "connected peripheral gets delegate")
    check(!connecting.isValid && ble.connectionTimer == nil, "connection timeout cleared")
    check(peripheral.reads == 1 && ble.activeModeTimer?.timeInterval == 2, "initial read and two-second polling")
    check(ble.accepted.isEmpty && ble.lastReadAt == 0, "initial invalid sample is not fresh")
    let timer = ble.activeModeTimer!
    Date.now = 1_002
    timer.fire()
    check(peripheral.reads == 2 && timer.isValid, "invalid initial read keeps polling")
    Date.now = 1_010
    timer.fire()
    check(peripheral.reads == 3 && timer.isValid, "ten-second boundary still polls")
    Date.now = 1_010.001
    timer.fire()
    check(!timer.isValid && ble.activeModeTimer == nil, "continuous invalid samples end active polling")
    check(ble.centralMgr.cancellations == 1 && ble.scans == 1, "timeout disconnects and resumes passive scan")
    check(ble.lastReadAt == 0 && ble.accepted.isEmpty, "rejected samples never extend freshness")
}
do {
    let (ble, peripheral) = fixture()
    ble.centralManager(ble.centralMgr, didConnect: peripheral)
    let timer = ble.activeModeTimer!
    ble.startActiveRSSIPolling(peripheral)
    check(ble.activeModeTimer === timer && ble.centralMgr.stops == 1, "one active polling timer")
    for (sample, error) in [(0, nil), (127, nil), (1, nil), (-50, NSError(domain: "test", code: 1))] {
        ble.peripheral(peripheral, didReadRSSI: NSNumber(value: sample), error: error)
        check(ble.lastReadAt == 0 && ble.accepted.isEmpty, "invalid/error samples do not refresh state")
    }
    Date.now = 1_009
    ble.peripheral(peripheral, didReadRSSI: -55, error: nil)
    check(ble.accepted == [-55] && ble.lastReadAt == 1_009, "valid negative sample refreshes state")
    check(ble.activeModeTimer === timer, "valid samples reuse polling timer")
    Date.now = 1_015
    timer.fire()
    check(timer.isValid && peripheral.reads == 2 && ble.scans == 0, "fresh sample extends polling deadline")
    Date.now = 1_020
    timer.fire()
    check(ble.activeModeTimer == nil && ble.scans == 1, "stale valid sample eventually falls back")
}
do {
    let (ble, peripheral) = fixture()
    ble.passiveMode = true
    ble.centralManager(ble.centralMgr, didConnect: peripheral)
    ble.startActiveRSSIPolling(peripheral)
    check(ble.activeModeTimer == nil && peripheral.reads == 0, "passive mode does not start polling")
    check(ble.centralMgr.stops == 0, "passive scanning remains active")
}
do {
    let (ble, _) = fixture()
    let other = CBPeripheral()
    ble.scanMode = true
    ble.centralManager(ble.centralMgr, didConnect: other)
    ble.peripheral(other, didReadRSSI: -40, error: nil)
    check(other.discoveries == 1, "device scan still discovers services")
    check(other.reads == 0 && ble.activeModeTimer == nil, "unmonitored peripheral does not start polling")
    check(ble.accepted.isEmpty && ble.lastReadAt == 0, "unmonitored samples are ignored")
}
do {
    let (ble, peripheral) = fixture()
    ble.scanMode = true
    ble.centralManager(ble.centralMgr, didConnect: peripheral)
    check(ble.centralMgr.stops == 0, "active monitoring preserves an explicit device scan")
    peripheral.state = .disconnected
    Date.now = 1_002
    ble.activeModeTimer!.fire()
    check(ble.reconnects == 1 && peripheral.reads == 1, "disconnected timer requests reconnect")
    ble.activeModeTimer?.invalidate()
}
print("BLESampling: \(checks) checks passed (extracted production methods; platform stubs)")
