import Foundation
import SQLite3

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

func statementCount(_ db: OpaquePointer) -> Int {
    var statement = sqlite3_next_stmt(db, nil)
    var count = 0
    while let current = statement {
        count += 1
        statement = sqlite3_next_stmt(db, current)
    }
    return count
}

func testLookup() {
    var connection: OpaquePointer?
    guard sqlite3_open(":memory:", &connection) == SQLITE_OK, let db = connection else {
        fatalError("Cannot create fixture database")
    }
    defer { check(sqlite3_close(db) == SQLITE_OK, "No busy resources on close") }
    let fixtures = """
        CREATE TABLE PairedDevices (Uuid TEXT, Name TEXT, Address TEXT, ResolvedAddress TEXT);
        CREATE TABLE OtherDevices (Uuid TEXT, Name TEXT, Address TEXT);
        INSERT INTO PairedDevices VALUES ('watch', ' Watch ', 'Random old', 'Public resolved');
        INSERT INTO PairedDevices VALUES ('blank', '  ', 'Random fallback', NULL);
        INSERT INTO OtherDevices VALUES ('watch', 'Other watch', 'Random other');
        INSERT INTO OtherDevices VALUES ('phone', 'Phone', 'Public phone');
        INSERT INTO OtherDevices VALUES ('can''t', 'Quoted', NULL);
        """
    check(sqlite3_exec(db, fixtures, nil, nil, nil) == SQLITE_OK, "Create fixture tables")
    var sentinel: OpaquePointer?
    check(sqlite3_prepare_v2(db, "SELECT 1", -1, &sentinel, nil) == SQLITE_OK, "Hold unrelated query")
    defer { sqlite3_finalize(sentinel) }
    let before = statementCount(db)
    check(before == 1, "One unrelated query is open")
    func find(_ id: String) -> LEDeviceInfo? {
        LEDeviceInfo.lookup(id, paired: db, other: db)
    }
    for _ in 0..<50 {
        let watch = find("watch")
        check(watch?.name == "Watch" && watch?.macAddr == "resolved", "Prefer paired and resolved")
        check(statementCount(db) == before, "Close query after a hit")
        let phone = find("phone")
        check(phone?.name == "Phone" && phone?.macAddr == "phone", "Fall back to other devices")
        check(statementCount(db) == before, "Close both queries after fallback")
        check(find("absent") == nil, "Missing record")
        check(statementCount(db) == before, "Close queries after a miss")
    }
    let blank = find("blank")
    check(blank?.name == nil && blank?.macAddr == "fallback", "Trim blank name and use address")
    check(find("can't")?.name == "Quoted" && find("' OR 1=1 --") == nil, "Bind text literally")
    check(LEDeviceInfo.lookup("watch", paired: nil, other: db)?.name == "Other watch",
          "Other database still usable without paired database")
    check(LEDeviceInfo.lookup("watch", paired: nil, other: nil) == nil, "No database required")
    check(sqlite3_exec(db, "DROP TABLE PairedDevices", nil, nil, nil) == SQLITE_OK, "Remove paired table")
    check(find("phone")?.name == "Phone", "A failed prepare still permits fallback")
    check(statementCount(db) == before, "No leaked queries on error")
}

func testReadOnlyOpen() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: folder) }
    let path = folder.appendingPathComponent("fixture.db").path
    check(LEDeviceDatabase(readOnly: path) == nil, "Missing file is unavailable")
    check(!FileManager.default.fileExists(atPath: path), "Do not create a missing database")
    var writable: OpaquePointer?
    check(sqlite3_open(path, &writable) == SQLITE_OK, "Create disposable database")
    check(sqlite3_close(writable) == SQLITE_OK, "Close fixture writer")
    guard let reader = LEDeviceDatabase(readOnly: path) else { fatalError("Cannot read fixture") }
    check(sqlite3_db_readonly(reader.handle, "main") == 1, "Open the database read-only")
    check(sqlite3_exec(reader.handle, "CREATE TABLE invalid(a)", nil, nil, nil) == SQLITE_READONLY,
          "Reject writes to the fixture")
}

testLookup()
try testReadOnlyOpen()
print("LEDeviceInfo: \(checks) checks passed")
