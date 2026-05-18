import Foundation

public class KeychainProvider: KeychainProviderProtocol {
    private let accessGroup: String
    private let serviceName: String

    public init() {
        let config = VpnSDKConfig.current
        self.accessGroup = config.keychainAccessGroup
        self.serviceName = config.keychainServiceName
    }
    
    private func setupGeneralQuery() -> [String: Any] {
        var query = [String: Any]()
        query[kSecAttrAccessGroup as String] = accessGroup
        #if os(macOS)
        query[kSecUseDataProtectionKeychain as String] = true
        #endif
        query[kSecAttrService as String] = serviceName
        query[kSecClass as String] = kSecClassGenericPassword
        
        return query
    }
    
    private func setupQuery(forKey key: String) -> [String: Any] {
        var query = setupGeneralQuery()
        // Uniquely identify the account who will be accessing the keychain
        let encodedIdentifier: Data? = key.data(using: String.Encoding.utf8)
        query[kSecAttrGeneric as String] = encodedIdentifier
        query[kSecAttrAccount as String] = encodedIdentifier
        
        return query
    }
    
    // MARK: - KeychainProviderProtocol
    public func string(forKey key: String) throws -> String? {
        var query = setupQuery(forKey: key)
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecReturnData as String] = true
        
        var result: AnyObject?
        switch SecItemCopyMatching(query as CFDictionary, &result) {
        case errSecSuccess:
            break
        case errSecUserCanceled:
            throw KeychainError.userCancelled
        default:
            throw KeychainError.notFound
        }
        guard let data = result as? Data else {
            throw KeychainError.notFound
        }
        guard let value = String(data: data, encoding: .utf8) else {
            throw KeychainError.notFound
        }
        return value
    }
    
    public func set(_ value: String, forKey key: String) throws {
        do {
            let currentValue = try self.string(forKey: key)
            guard value != currentValue else {
                return
            }
            remove(forKey: key)
        } catch let error as KeychainError {
            // rethrow cancellation
            if case .userCancelled = error {
                throw error
            }
            // otherwise, no pre-existing password
            // ignore .notFound
        } catch {
            // otherwise rethrow explicitly
            throw error
        }
        
        var query = setupQuery(forKey: key)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
        query[kSecValueData as String] = value.data(using: .utf8)
        query[kSecReturnPersistentRef as String] = true

        var ref: CFTypeRef?
        let status = SecItemAdd(query as CFDictionary, &ref)
        guard 
            status == errSecSuccess, let _ = ref as? Data else {
            throw KeychainError.add
        }
    }
    
    @discardableResult
    public func remove(forKey key: String) -> Bool {
        let query = setupQuery(forKey: key)
        let status = SecItemDelete(query as CFDictionary)
        
        return status == errSecSuccess
    }
    
    @discardableResult
    public func removeAllKeys() -> Bool {
        let query = setupGeneralQuery()
        let status = SecItemDelete(query as CFDictionary)
        
        return status == errSecSuccess
    }
}
