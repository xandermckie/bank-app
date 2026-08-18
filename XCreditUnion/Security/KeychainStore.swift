/// X Credit Union — Keychain wrapper for secrets.
/// Why Keychain: UserDefaults is unencrypted and survives in backups/screenshots of the filesystem.
import Foundation
import Security

/// Small Keychain helper. Values are generic passwords scoped to this app.
enum KeychainStore {
    private static let service = "org.xcu.prototype"

    /// Saves a UTF-8 string, replacing any existing value for `key`.
    static func set(_ value: String, for key: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encoding
        }
        try set(data, for: key)
    }

    /// Saves raw data, deleting the previous item first to avoid duplicate-key errors.
    static func set(_ data: Data, for key: String) throws {
        try? delete(key)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.status(status) }
    }

    /// Reads a UTF-8 string, or nil if missing.
    static func string(for key: String) -> String? {
        guard let data = data(for: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Reads raw data, or nil if missing.
    static func data(for key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &out)
        guard status == errSecSuccess else { return nil }
        return out as? Data
    }

    /// Removes an item. Missing keys are not an error.
    static func delete(_ key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.status(status)
        }
    }

    enum KeychainError: Error {
        case encoding
        case status(OSStatus)
    }
}

/// Well-known Keychain keys. Centralized so we do not scatter secret names.
enum KeychainKey {
    static let sessionToken = "sessionToken"
    static let pinHash = "pinHash"
    static let rememberedUsernames = "rememberedUsernames"
    static let lastUsername = "lastUsername"
    static let biometricEnabled = "biometricEnabled"
}
