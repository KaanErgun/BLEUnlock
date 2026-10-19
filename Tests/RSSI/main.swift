private enum SampleError: Error {
    case unavailable
}

private var checks = 0

private func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else { fatalError(message) }
    checks += 1
}

for raw in [Int.min, -127, -100, -80, -60, -1, 0, 1, 127, Int.max] {
    let expected = raw > 0 ? 0 : raw
    check(acceptedRSSI(raw: raw, error: nil) == expected, "RSSI extraction changed value \(raw)")
    check(acceptedRSSI(raw: raw, error: SampleError.unavailable) == expected, "RSSI extraction changed error behavior for \(raw)")
}

print("PASS RSSI: \(checks) checks")
