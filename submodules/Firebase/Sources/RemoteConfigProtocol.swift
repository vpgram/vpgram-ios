import Foundation

public protocol RemoteConfigProtocol {
    func getString(for key: RemoteConfigKey) -> String?
    func getBool(for key: RemoteConfigKey) -> Bool
    func getInt(for key: RemoteConfigKey) -> Int
    func getDecimal(for key: RemoteConfigKey) -> Decimal
    func getJson(for key: RemoteConfigKey) -> Any?
    func fetch() async
}
