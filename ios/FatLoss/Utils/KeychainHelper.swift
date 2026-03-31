import Foundation
import Security

/// Keychain 安全存储工具 — 用于存储 API Key 等敏感信息
struct KeychainHelper {

    private static let service = "com.fatloss.app"

    // MARK: - Save

    @discardableResult
    static func save(key: String, value: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Delete any existing item first
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    // MARK: - Read

    static func read(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8)
        else {
            return nil
        }

        return string
    }

    // MARK: - Delete

    @discardableResult
    static func delete(key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Exists

    static func exists(key: String) -> Bool {
        read(key: key) != nil
    }

    // MARK: - Migration from UserDefaults

    /// 将 UserDefaults 中的 API Key 迁移到 Keychain
    static func migrateFromUserDefaults() {
        let providers = ["alibaba", "openai"]
        for provider in providers {
            let udKey = "api_key_\(provider)"
            if let value = UserDefaults.standard.string(forKey: udKey), !value.isEmpty {
                save(key: udKey, value: value)
                UserDefaults.standard.removeObject(forKey: udKey)
            }
        }

        // 兼容旧版 key
        if let oldKey = UserDefaults.standard.string(forKey: "openai_api_key"), !oldKey.isEmpty {
            save(key: "api_key_openai", value: oldKey)
            UserDefaults.standard.removeObject(forKey: "openai_api_key")
        }
    }
}
