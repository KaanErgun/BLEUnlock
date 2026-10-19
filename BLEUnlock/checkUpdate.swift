import Cocoa
import os

private let updateLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "update")

private let KEY = "lastUpdateCheck"
private let INTERVAL = 24.0 * 60 * 60
private var notified = false
private var lastCheckAt = UserDefaults.standard.double(forKey: KEY)

func checkUpdate() {
    guard !notified else { return }
    let now = NSDate().timeIntervalSince1970
    guard now - lastCheckAt >= INTERVAL else { return }
    doCheckUpdate()
}

private func doCheckUpdate() {
    updateLogger.info("update_check_requested")
    var request = URLRequest(url: URL(string: "https://api.github.com/repos/KaanErgun/BLEUnlock/releases/latest")!)
    request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
    let task = URLSession.shared.dataTask(with: request, completionHandler: { data, response, error in
        if let error = error {
            updateLogger.error("update_check_failed code=\((error as NSError).code)")
        } else if let response = response as? HTTPURLResponse {
            updateLogger.info("update_response status=\(response.statusCode)")
        }
        if let jsondata = data {
            if let json = try? JSONSerialization.jsonObject(with: jsondata) {
                if let dict = json as? [String:Any] {
                    if let version = dict["tag_name"] as? String {
                        lastCheckAt = NSDate().timeIntervalSince1970
                        UserDefaults.standard.set(lastCheckAt, forKey: KEY)
                        compareVersionsAndNotify(version)
                    }
                }
            }
        }
    })
    task.resume()
}

private func compareVersionsAndNotify(_ latestVersion: String) {
    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
        if version != latestVersion {
            notify()
            notified = true
        }
    }
}

private func notify() {
    let un = NSUserNotification()
    un.title = "BLEUnlock"
    un.subtitle = t("notification_update_available")
    NSUserNotificationCenter.default.deliver(un)
}
