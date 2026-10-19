enum UnlockSkipReason: String {
    case manualLock
    case absent
    case disabled
    case systemSleep
    case displaySleep
    case wakeWithoutUnlocking
}

func shouldAttemptUnlock(manualLock: Bool, presence: Bool, unlockEnabled: Bool,
                         systemSleep: Bool, displaySleep: Bool,
                         wakeWithoutUnlocking: Bool) -> UnlockSkipReason? {
    if manualLock { return .manualLock }
    if !presence { return .absent }
    if !unlockEnabled { return .disabled }
    if systemSleep { return .systemSleep }
    if displaySleep { return .displaySleep }
    if wakeWithoutUnlocking { return .wakeWithoutUnlocking }
    return nil
}

func chunksUTF16(_ string: String, per count: Int = 20) -> [[UInt16]] {
    precondition(count > 0)
    let units = Array(string.utf16)
    return stride(from: 0, to: units.count, by: count).map {
        Array(units[$0..<min($0 + count, units.count)])
    }
}

func isForeignUnlock(now: Double, unlockedAt: Double, window: Double = 10) -> Bool {
    now >= unlockedAt + window
}

func parseThreshold(_ text: String) -> Int? {
    guard let value = Int(text), (-100 ... -1).contains(value) else { return nil }
    return value
}
