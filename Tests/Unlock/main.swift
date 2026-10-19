import Foundation

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

// Compare every guard combination with the original ordered early returns.
for bits in 0..<64 {
    let manual = bits & 1 != 0
    let presence = bits & 2 != 0
    let enabled = bits & 4 != 0
    let system = bits & 8 != 0
    let display = bits & 16 != 0
    let wakeOnly = bits & 32 != 0
    let expected: UnlockSkipReason? = manual ? .manualLock : !presence ? .absent :
        !enabled ? .disabled : system ? .systemSleep : display ? .displaySleep :
        wakeOnly ? .wakeWithoutUnlocking : nil
    check(shouldAttemptUnlock(manualLock: manual, presence: presence,
                              unlockEnabled: enabled, systemSleep: system,
                              displaySleep: display, wakeWithoutUnlocking: wakeOnly) == expected,
          "unlock guard precedence: \(bits)")
}

func legacyChunks(_ text: String) -> [[UInt16]] {
    var result: [[UInt16]] = []
    var index = text.utf16.startIndex
    for offset in stride(from: 0, to: text.utf16.count, by: 20) {
        var buffer: [UInt16] = []
        let length = min(20, text.utf16.count - offset)
        for _ in 0..<length {
            buffer.append(text.utf16[index])
            index = text.utf16.index(after: index)
        }
        result.append(buffer)
    }
    return result
}
for text in ["", "a", String(repeating: "x", count: 20), String(repeating: "x", count: 21),
             String(repeating: "x", count: 40), String(repeating: "x", count: 19) + "🔑",
             "İşçığüöş👨‍👩‍👧‍👦" + String(repeating: "e\u{301}", count: 31)] {
    let chunks = chunksUTF16(text)
    check(chunks == legacyChunks(text), "UTF-16 legacy equivalence")
    check(chunks.flatMap { $0 } == Array(text.utf16), "UTF-16 preserves all code units")
    check(chunks.allSatisfy { !$0.isEmpty && $0.count <= 20 }, "UTF-16 event limit")
}
for now in [0.0, 99.0, 100.0, 109.999, 110.0, 111.0] {
    check(isForeignUnlock(now: now, unlockedAt: 100) == (now >= 110), "foreign unlock boundary")
}
for value in -100 ... -1 {
    check(parseThreshold(String(value)) == value, "valid threshold: \(value)")
}
for text in ["", "0", "127", "-101", "bad", " -30", "-30suffix", "-70.5", "999999999999999999999999"] {
    check(parseThreshold(text) == nil, "invalid threshold: \(text)")
}
print("Unlock: \(checks) checks passed")
