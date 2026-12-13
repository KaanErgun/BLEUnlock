import Foundation
import Security
import LocalAuthentication

var checks = 0
func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
    checks += 1
}

// No Security API is called by these tests. Exercise each branch with an in-memory item.
let store = PasswordStore()
let old = Data("old".utf8)
var saved: Data? = old
var writes = 0
var additions = 0
var status = errSecSuccess
func update(_ identity: CFDictionary, _ changes: CFDictionary) -> OSStatus {
    writes += 1
    let key = identity as NSDictionary
    check(key.count == 3 && key[kSecClass] != nil && key[kSecAttrAccount] != nil &&
          key[kSecAttrService] != nil, "narrow update")
    if status == errSecSuccess { saved = (changes as NSDictionary)[kSecValueData] as? Data }
    return status
}
func add(_ item: CFDictionary) -> OSStatus {
    additions += 1
    saved = (item as NSDictionary)[kSecValueData] as? Data
    return errSecSuccess
}
check(!store.write("", update: update, add: add) && writes == 0 && additions == 0, "reject empty password")
for failure in [errSecAuthFailed, errSecInteractionNotAllowed, errSecDuplicateItem] {
    status = failure
    check(!store.write("test", update: update, add: add), "surface write failure")
    check(saved == old && additions == 0, "keep previous record")
}
status = errSecSuccess
check(store.write("new", update: update, add: add) && additions == 0 && saved == Data("new".utf8), "update")
status = errSecItemNotFound
saved = nil
check(!store.write("new", update: update, add: { _ in errSecAuthFailed }), "add failure")
check(store.write("test", update: update, add: add) && additions == 1 && saved == Data("test".utf8), "add once")
for interactive in [true, false] {
    let fixtures: [(OSStatus, AnyObject?, PasswordStore.ReadResult)] = [
        (errSecSuccess, saved as NSData?, .value("test")),
        (errSecSuccess, Data() as NSData, .unavailable),
        (errSecSuccess, Data([255]) as NSData, .unavailable),
        (errSecSuccess, nil, .unavailable),
        (errSecItemNotFound, nil, .missing),
        (errSecInteractionNotAllowed, nil, .unavailable),
        (errSecAuthFailed, saved as NSData?, .unavailable)
    ]
    for (result, item, expected) in fixtures {
        let actual = store.read(interactive: interactive) { query, output in
            let context = (query as NSDictionary)[kSecUseAuthenticationContext] as? LAContext
            check(interactive ? context == nil : context?.interactionNotAllowed == true, "authentication UI policy")
            output?.pointee = item
            return result
        }
        check(expected == actual, "read result")
    }
}
print("PasswordStore: \(checks) checks passed (in-memory items)")
