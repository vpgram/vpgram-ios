import Foundation
import FirebaseRemoteConfig

public final class FirebaseRemoteConfig: RemoteConfigProtocol {
    public static let shared = FirebaseRemoteConfig()

    private let remoteConfig: RemoteConfig

    private init() {
        self.remoteConfig = RemoteConfig.remoteConfig()
    }

    public func getString(for key: RemoteConfigKey) -> String? {
        return remoteConfig.configValue(forKey: key.rawValue).stringValue
    }

    public func getBool(for key: RemoteConfigKey) -> Bool {
        return remoteConfig.configValue(forKey: key.rawValue).boolValue
    }

    public func getInt(for key: RemoteConfigKey) -> Int {
        return remoteConfig.configValue(forKey: key.rawValue).numberValue.intValue
    }

    public func getDecimal(for key: RemoteConfigKey) -> Decimal {
        return remoteConfig.configValue(forKey: key.rawValue).numberValue.decimalValue
    }

    public func getJson(for key: RemoteConfigKey) -> Any? {
        return remoteConfig.configValue(forKey: key.rawValue).jsonValue
    }

    public func fetch() async {
        do {
            let status = try await remoteConfig.fetch(withExpirationDuration: 0)
            if case .success = status {
                try await remoteConfig.activate()
            } else {
                print("RemoteConfigFetchStatus is not success: \(status.rawValue)")
            }
        } catch {
            print("Fetching new config failed: \(error.localizedDescription)")
        }
    }
}
