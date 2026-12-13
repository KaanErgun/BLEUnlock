import Foundation

// The production entry point must never post notifications or contact GitHub in these tests.
func t(_ key: String) -> String { fatalError("Unexpected notification") }

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

for latest in ["1.12.2", "v1.12.2", "1.012.002", "1.12.2.0", "1.12", "1.9.99", "0.99.99",
               "", "v", "vv1.13", "v1..20", "1.13.", "v1.13-rc1", "2beta", "-2.0", "3.0+build"] {
    check(!isNewerRelease(latest, than: "1.12.2"), "Invalid, equal or older tag: \(latest)")
}
for latest in ["v1.12.3", "1.12.10", "1.13", "2.0.0", "v10"] {
    check(isNewerRelease(latest, than: "1.12.2"), "Newer tag: \(latest)")
}
check(!isNewerRelease("1.12.0", than: "1.12"), "Missing patch means zero")
check(isNewerRelease("v1.10.0", than: "1.9.0"), "Numeric comparison")
check(!isNewerRelease("2.0", than: "unknown"), "Do not guess a missing local version")

func testUpdates() {
    let suite = "BLEUnlock.UpdateCheck.Tests." + UUID().uuidString
    guard let prefs = UserDefaults(suiteName: suite) else { fatalError("Cannot create test suite") }
    defer { prefs.removePersistentDomain(forName: suite) }
    let day: TimeInterval = 24 * 60 * 60
    var clock = 2 * day
    var pending: [UpdateChecker.Completion] = []
    var notifications = 0
    var requests = 0
    let url = URL(string: "https://api.github.com/repos/KaanErgun/BLEUnlock/releases/latest")!
    func makeChecker() -> UpdateChecker {
        UpdateChecker(version: "1.12.2", prefs: prefs, now: { clock }, fetch: { request, completion in
            check(request.url == url, "Fetch the fork's latest release")
            requests += 1
            pending.append(completion)
        }, notify: {
            check(Thread.isMainThread, "Deliver on the main thread")
            notifications += 1
        })
    }
    func complete(_ status: Int, _ body: String, error: Error? = nil) {
        check(pending.count == 1, "Only one outstanding request")
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        pending.removeFirst()(Data(body.utf8), response, error)
        check(prefs.double(forKey: "lastUpdateCheck") == clock, "Remember completion time")
    }

    var checker = makeChecker()
    let newer = #"{"tag_name":"v1.12.10"}"#
    for _ in 0..<10 { checker.check() }
    check(requests == 1, "Coalesce simultaneous launch and unlock triggers")
    clock += 2
    complete(404, newer)
    checker = makeChecker()
    checker.check()
    clock += day - 1
    checker.check()
    check(requests == 1 && notifications == 0, "A 404 survives a restart and suppresses retries")
    clock += 1
    checker.check()
    complete(200, newer, error: URLError(.timedOut))
    checker = makeChecker()
    checker.check()
    check(requests == 2 && notifications == 0, "Persist a failed network check")
    for (status, body) in [(500, newer), (200, "invalid"), (200, "{}"), (200, #"{"tag_name":"1.10"}"#),
                           (200, #"{"tag_name":"v1.12.2"}"#), (200, #"{"tag_name":"v2.0-rc"}"#)] {
        clock += day
        checker.check()
        complete(status, body)
        checker.check()
        check(pending.isEmpty && notifications == 0, "Reject unusable or non-newer responses")
    }
    clock += day
    checker.check()
    complete(200, newer)
    check(notifications == 1, "Notify once for a newer release")
    checker = makeChecker()
    clock += day
    checker.check()
    complete(200, #"{"tag_name":"1.12.10.0"}"#)
    check(notifications == 1, "Remember an equivalent notification across restarts")
    clock += day
    checker.check()
    complete(200, #"{"tag_name":"1.13"}"#)
    check(notifications == 2, "A later release can notify again")
}
testUpdates()
print("UpdateCheck: \(checks) checks passed")
