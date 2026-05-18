import Foundation

public enum VPNType: String, Sendable, Equatable, Hashable, Codable {
    case ovpn
    case wg

    static func fromString(_ string: String?) -> Self {
        guard let string else { return .ovpn }
        return VPNType(rawValue: string) ?? .ovpn
    }
}
