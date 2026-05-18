import Foundation

public protocol KeychainProviderProtocol: AnyObject {
    func string(forKey key: String) throws -> String?
    
    func set(
        _ value: String,
        forKey key: String
    ) throws
    
    @discardableResult
    func remove(forKey key: String) -> Bool
    
    @discardableResult
    func removeAllKeys() -> Bool
}
