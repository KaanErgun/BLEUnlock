import Foundation
import LocalAuthentication
import Security

// Keep the existing service/account and keychain implementation to preserve access controls.
struct PasswordStore {
    enum ReadResult: Equatable {
        case missing, unavailable
        case value(String)
    }

    private var identity: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrAccount as String: NSUserName(),
         kSecAttrService as String: Bundle.main.bundleIdentifier ?? "BLEUnlock"]
    }

    func write(_ password: String,
               update: (CFDictionary, CFDictionary) -> OSStatus = SecItemUpdate,
               add: (CFDictionary) -> OSStatus = { SecItemAdd($0, nil) }) -> Bool {
        guard !password.isEmpty else { return false }
        let key = identity
        let data = Data(password.utf8)
        let status = update(key as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        var item = key
        item[kSecAttrLabel as String] = "BLEUnlock"
        item[kSecValueData as String] = data
        return add(item as CFDictionary) == errSecSuccess
    }

    func read(interactive: Bool,
              copy: (CFDictionary, UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus = SecItemCopyMatching) -> ReadResult {
        var query = identity
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        if !interactive {
            let context = LAContext()
            context.interactionNotAllowed = true
            query[kSecUseAuthenticationContext as String] = context
        }
        var item: CFTypeRef?
        let status = copy(query as CFDictionary, &item)
        if status == errSecItemNotFound { return .missing }
        guard status == errSecSuccess, let data = item as? Data,
              let value = String(data: data, encoding: .utf8), !value.isEmpty else {
            return .unavailable
        }
        return .value(value)
    }
}
