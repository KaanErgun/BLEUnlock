import Cocoa
import os

private let updateLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "update")

// Compare numeric release components only. A missing patch and a zero patch are equivalent.
private func releaseComponents(_ version: String) -> [UInt]? {
    let number = version.hasPrefix("v") ? version.dropFirst() : version[...]
    var parts: [UInt] = []
    for part in number.split(separator: ".", omittingEmptySubsequences: false) {
        guard !part.isEmpty, part.utf8.allSatisfy({ (48...57).contains($0) }),
              let value = UInt(part) else { return nil }
        parts.append(value)
    }
    while parts.count > 1 && parts.last == 0 { parts.removeLast() }
    return parts
}

func isNewerRelease(_ tag: String, than version: String) -> Bool {
    guard let candidate = releaseComponents(tag), let installed = releaseComponents(version) else { return false }
    return installed.lexicographicallyPrecedes(candidate)
}

// Serialize launch, unlock and URLSession completions on the main queue.
final class UpdateChecker {
    typealias Completion = (Data?, URLResponse?, Error?) -> Void
    typealias Fetch = (URLRequest, @escaping Completion) -> Void

    private let version: String?
    private let prefs: UserDefaults
    private let now: () -> TimeInterval
    private let fetch: Fetch
    private let notify: () -> Void
    private var inFlight = false
    private let lastCheckKey = "lastUpdateCheck"
    private let notifiedKey = "lastNotifiedRelease"
    private let interval: TimeInterval = 24 * 60 * 60

    init(version: String?, prefs: UserDefaults, now: @escaping () -> TimeInterval,
         fetch: @escaping Fetch, notify: @escaping () -> Void) {
        self.version = version
        self.prefs = prefs
        self.now = now
        self.fetch = fetch
        self.notify = notify
    }

    func check() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard !inFlight, let version = version, releaseComponents(version) != nil else { return }
        if let last = prefs.object(forKey: lastCheckKey) as? TimeInterval {
            let age = now() - last
            if age >= 0 && age < interval { return }
        }

        inFlight = true
        updateLogger.info("update_check_requested")
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/KaanErgun/BLEUnlock/releases/latest")!)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        fetch(request) { [weak self] data, response, error in
            guard let self = self else { return }
            dispatchPrecondition(condition: .onQueue(.main))
            // Cache failed attempts too, so an empty releases page never causes a request on every unlock.
            self.prefs.set(self.now(), forKey: self.lastCheckKey)
            self.inFlight = false
            if let error = error {
                updateLogger.error("update_check_failed code=\((error as NSError).code)")
                return
            }
            guard let http = response as? HTTPURLResponse else { return }
            updateLogger.info("update_response status=\(http.statusCode)")
            guard http.statusCode == 200, let data = data,
                  let release = try? JSONDecoder().decode(Release.self, from: data),
                  isNewerRelease(release.tag_name, than: version) else { return }
            if let last = self.prefs.string(forKey: self.notifiedKey),
               releaseComponents(last) == releaseComponents(release.tag_name) { return }
            self.prefs.set(release.tag_name, forKey: self.notifiedKey)
            self.notify()
        }
    }

    private struct Release: Decodable {
        let tag_name: String
    }
}

private let updateChecker = UpdateChecker(
    version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
    prefs: .standard,
    now: { Date().timeIntervalSince1970 },
    fetch: { request, completion in
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async { completion(data, response, error) }
        }.resume()
    },
    notify: {
        let notification = NSUserNotification()
        notification.identifier = "update"
        notification.title = "BLEUnlock"
        notification.subtitle = t("notification_update_available")
        NSUserNotificationCenter.default.deliver(notification)
    }
)

func checkUpdate() {
    DispatchQueue.main.async { updateChecker.check() }
}
