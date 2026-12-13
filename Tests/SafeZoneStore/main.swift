import Foundation

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

func expectFailure(_ body: () throws -> Void, _ message: String) {
    do {
        try body()
        fatalError(message)
    } catch {
        checks += 1
    }
}

func testStore() throws {
    let suite = "BLEUnlock.SafeZoneStore.Tests." + UUID().uuidString
    guard let prefs = UserDefaults(suiteName: suite) else { fatalError("Cannot create test suite") }
    defer { prefs.removePersistentDomain(forName: suite) }
    let key = "safeZone.v1"
    prefs.set("fixture", forKey: "unrelated")
    check(try SafeZoneStore.load(from: prefs) == nil, "Absent key")
    check(prefs.object(forKey: key) == nil, "No implicit zone")

    let zone = SafeZone(latitude: -12.5, longitude: 15.25, accuracy: 24.7)
    try SafeZoneStore.save(zone, to: prefs)
    check(try SafeZoneStore.load(from: prefs) == zone, "Initial round trip")
    let edited = SafeZone(latitude: 87.25, longitude: -20, accuracy: 50, radius: 300, lockInside: true)
    try SafeZoneStore.save(edited, to: prefs)
    check(try SafeZoneStore.load(from: prefs) == edited, "Replace previous zone and locking setting")
    guard let data = prefs.data(forKey: key) else { fatalError("Missing versioned Data record") }
    check(try JSONDecoder().decode(SafeZone.self, from: data) == edited, "Stored JSON")

    let invalid = [
        SafeZone(latitude: .nan, longitude: 0, accuracy: 0),
        SafeZone(latitude: 0, longitude: .infinity, accuracy: 0),
        SafeZone(latitude: 0, longitude: 0, accuracy: -.infinity),
        SafeZone(latitude: 0, longitude: 0, accuracy: 0, radius: .nan),
        SafeZone(latitude: 91, longitude: 0, accuracy: 0),
        SafeZone(latitude: 0, longitude: -181, accuracy: 0),
        SafeZone(latitude: 0, longitude: 0, accuracy: 201),
        SafeZone(latitude: 0, longitude: 0, accuracy: -1),
        SafeZone(latitude: 0, longitude: 0, accuracy: 0, radius: 30),
        SafeZone(latitude: 0, longitude: 0, accuracy: 0, radius: 2001)
    ]
    for value in invalid {
        expectFailure({ try SafeZoneStore.save(value, to: prefs) }, "Invalid zone saved")
        check(prefs.data(forKey: key) == data, "Failed save overwrote the previous zone")
    }
    for value in invalid.suffix(6) {
        prefs.set(try JSONEncoder().encode(value), forKey: key)
        expectFailure({ _ = try SafeZoneStore.load(from: prefs) }, "Out-of-range JSON accepted")
    }
    let malformed: [Any] = [
        "wrong type", 1, Data(), Data("{}".utf8), Data("null".utf8), Data("invalid".utf8),
        Data(#"{"latitude":0,"longitude":0,"accuracy":0,"radius":200}"#.utf8),
        Data(#"{"latitude":"NaN","longitude":0,"accuracy":0,"radius":200,"lockInside":false}"#.utf8)
    ]
    for value in malformed {
        prefs.set(value, forKey: key)
        expectFailure({ _ = try SafeZoneStore.load(from: prefs) }, "Malformed record accepted")
        check(prefs.object(forKey: key) != nil, "Read must not delete a corrupt record")
    }
    try SafeZoneStore.save(nil, to: prefs)
    check(try SafeZoneStore.load(from: prefs) == nil, "Remove a corrupt record")
    try SafeZoneStore.save(zone, to: prefs)
    try SafeZoneStore.save(nil, to: prefs)
    try SafeZoneStore.save(nil, to: prefs)
    check(prefs.object(forKey: key) == nil, "Deletion is idempotent")
    check(prefs.string(forKey: "unrelated") == "fixture", "Preserve unrelated preferences")
}

try testStore()
print("SafeZoneStore: \(checks) checks passed")
