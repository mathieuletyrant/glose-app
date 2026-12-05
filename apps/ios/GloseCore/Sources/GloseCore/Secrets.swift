import Foundation
#if canImport(Security)
import Security
#endif

/// Where the provider's API key is kept: a secret, never in the defaults.
public protocol SecretStore: Sendable {
    func read(_ account: String) -> String?
    /// An empty value removes the secret. False when it wasn't kept.
    @discardableResult func write(_ value: String, for account: String) -> Bool
}

public extension SecretStore {
    /// The provider's API key.
    var apiKey: String? {
        get { read("provider-api-key") }
        nonmutating set { keep(apiKey: newValue ?? "") }
    }

    /// Keeps the provider's API key, or removes it when empty. False when it wasn't kept: the provider won't be called.
    @discardableResult func keep(apiKey: String) -> Bool {
        write(apiKey, for: "provider-api-key")
    }
}

/// Secrets kept in memory: the tests' and the screenshots'.
public final class MemorySecrets: SecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: String] = [:]

    public init() {}

    public func read(_ account: String) -> String? {
        lock.withLock { values[account] }
    }

    @discardableResult public func write(_ value: String, for account: String) -> Bool {
        lock.withLock { values[account] = value.isEmpty ? nil : value }
        return true
    }
}

#if canImport(Security)
/// The Keychain the app and its extensions share. No access group is named: each target's entitlements list the same
/// one first (`keychain-access-groups`), which makes it the group written to, and an unsigned simulator build, which
/// has no entitlement, still reads and writes its own.
public struct Keychain: SecretStore {
    private static let service = "com.mathieuletyrant.glose"

    public init() {}

    public func read(_ account: String) -> String? {
        var query = Self.query(account)
        query[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult public func write(_ value: String, for account: String) -> Bool {
        SecItemDelete(Self.query(account) as CFDictionary)
        guard !value.isEmpty else { return true }
        var query = Self.query(account)
        // The share extension reads the key while the iPhone is in use, never from the background before a first unlock.
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
        query[kSecValueData as String] = Data(value.utf8)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    private static func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
#endif
