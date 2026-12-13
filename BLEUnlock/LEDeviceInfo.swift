// Monterey and later may expose device metadata in /Library/Bluetooth.
import Foundation
import SQLite3
import os

private let deviceInfoLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "device_info")

// These handles are optional. A missing or protected system database must never be created.
final class LEDeviceDatabase {
    let handle: OpaquePointer

    init?(readOnly path: String) {
        var connection: OpaquePointer?
        let status = sqlite3_open_v2(path, &connection, SQLITE_OPEN_READONLY, nil)
        guard status == SQLITE_OK, let db = connection else {
            if let connection = connection { sqlite3_close_v2(connection) }
            deviceInfoLogger.info("database_unavailable status=\(status)")
            return nil
        }
        handle = db
    }

    deinit { sqlite3_close_v2(handle) }
}

private let pairedDevices = LEDeviceDatabase(readOnly: "/Library/Bluetooth/com.apple.MobileBluetooth.ledevices.paired.db")
private let otherDevices = LEDeviceDatabase(readOnly: "/Library/Bluetooth/com.apple.MobileBluetooth.ledevices.other.db")

struct LEDeviceInfo {
    var name: String?
    var macAddr: String?

    static func lookup(_ uuid: String, paired: OpaquePointer?, other: OpaquePointer?) -> LEDeviceInfo? {
        query(uuid, in: paired, sql: "SELECT Name, Address, ResolvedAddress FROM PairedDevices WHERE Uuid = ?1")
            ?? query(uuid, in: other, sql: "SELECT Name, Address, NULL FROM OtherDevices WHERE Uuid = ?1")
    }

    private static func query(_ uuid: String, in db: OpaquePointer?, sql: String) -> LEDeviceInfo? {
        guard let db = db else { return nil }
        return uuid.withCString { text in
            var statement: OpaquePointer?
            // Finalize before leaving withCString so SQLite never outlives the bound text.
            defer { sqlite3_finalize(statement) }
            let status = sqlite3_prepare_v2(db, sql, -1, &statement, nil)
            guard status == SQLITE_OK, let stmt = statement else {
                deviceInfoLogger.error("query_failed status=\(status)")
                return nil
            }
            guard sqlite3_bind_text(stmt, 1, text, -1, nil) == SQLITE_OK,
                  sqlite3_step(stmt) == SQLITE_ROW else { return nil }

            func column(_ index: Int32) -> String? {
                guard sqlite3_column_type(stmt, index) == SQLITE_TEXT,
                      let bytes = sqlite3_column_text(stmt, index) else { return nil }
                let value = String(cString: bytes).trimmingCharacters(in: .whitespacesAndNewlines)
                return value.isEmpty ? nil : value
            }

            // Both address fields use "Public XX:XX:..." or "Random XX:XX:...".
            let address = column(2) ?? column(1)
            let mac = address?.split(separator: " ").dropFirst().first.map(String.init)
            return LEDeviceInfo(name: column(0), macAddr: mac)
        }
    }
}

func getLEDeviceInfoFromUUID(_ uuid: String) -> LEDeviceInfo? {
    LEDeviceInfo.lookup(uuid, paired: pairedDevices?.handle, other: otherDevices?.handle)
}
