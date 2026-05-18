import Foundation

private let VpGramDeviceIdKeychainKey = "VpGramDeviceIdKeychainKey"
private let VpGramDeviceIdUserDefaultsKey = "VpGramDeviceIdUserDefaultsKey"

public final class DeviceIdProvider {
    private let keychainProvider: KeychainProviderProtocol
    private let defaults = UserDefaults.standard

    public init(
        keychainProvider: KeychainProviderProtocol,
    ) {
        self.keychainProvider = keychainProvider

        copyDeviceIdFromKeychain()
    }
    
    private func copyDeviceIdFromKeychain() {
        if let deviceId = try? keychainProvider.string(forKey: VpGramDeviceIdKeychainKey) {
            /// если нашли id девайса в своей цепочке ключей, то сохраним его в defaults
            defaults.set(deviceId, forKey: VpGramDeviceIdUserDefaultsKey)
            defaults.synchronize()
        }
    }
    
    /// Generates, stores and returns unique DeviceId
    /// - Returns: Lowercased UUID, such as "e621e1f8-c36c-495a-93fc-0c247a3e6e5f"
    public func getDeviceId() -> String {
        if let deviceId = defaults.string(forKey: VpGramDeviceIdUserDefaultsKey) {
            return deviceId
        } else {
            let deviceId = UUID().uuidString.lowercased()
            setDeviceIdentifier(deviceId)
            return deviceId
        }
    }
    
    private func setDeviceIdentifier(_ uniqueIdentifier: String) {
        defaults.set(uniqueIdentifier, forKey: VpGramDeviceIdUserDefaultsKey)
        defaults.synchronize()
        do {
            try keychainProvider.set(uniqueIdentifier, forKey: VpGramDeviceIdKeychainKey)
        } catch {
            print("keychainProvider.set throws: \(error.localizedDescription)")
        }
    }
}
