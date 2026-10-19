private enum SampleError: Error {
    case unavailable
}

private var checks = 0

private func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else { fatalError(message) }
    checks += 1
}

for raw in [Int.min, -128, -127, -101, -100, -80, -60, -1] {
    check(acceptedRSSI(raw: raw, error: nil) == raw, "Valid negative RSSI changed: \(raw)")
    check(acceptedRSSI(raw: raw, error: SampleError.unavailable) == nil, "Failed RSSI accepted: \(raw)")
}

for raw in [0, 1, 126, 127, 128, Int.max] {
    check(acceptedRSSI(raw: raw, error: nil) == nil, "Unavailable/nonnegative RSSI accepted: \(raw)")
    check(acceptedRSSI(raw: raw, error: SampleError.unavailable) == nil, "Failed nonnegative RSSI accepted: \(raw)")
}

print("PASS RSSI: \(checks) checks")
