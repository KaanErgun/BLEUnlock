import Foundation

enum SafeZoneStore {
    private enum StoreError: Error { case invalidRecord }
    private static let key = "safeZone.v1"

    static func load(from prefs: UserDefaults) throws -> SafeZone? {
        guard let record = prefs.object(forKey: key) else { return nil }
        guard let data = record as? Data,
              let zone = try? JSONDecoder().decode(SafeZone.self, from: data),
              zone.isValid else { throw StoreError.invalidRecord }
        return zone
    }

    static func save(_ zone: SafeZone?, to prefs: UserDefaults) throws {
        guard let zone = zone else {
            prefs.removeObject(forKey: key)
            return
        }
        guard zone.isValid else { throw StoreError.invalidRecord }
        let data = try JSONEncoder().encode(zone)
        prefs.set(data, forKey: key)
    }
}
