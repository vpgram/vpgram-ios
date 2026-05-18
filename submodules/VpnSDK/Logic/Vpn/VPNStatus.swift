import Foundation
import TunnelKitManager

public enum VPNStatus: String {
    case connected
    case connecting
    case disconnected
    case disconnecting
}

extension VPNStatus {
    public static func fromTunnelKitVPNStatus(_ vpnStatus: TunnelKitManager.VPNStatus) -> VPNStatus {
        switch vpnStatus {
        case .disconnected:
            return .disconnected
        case .connecting:
            return .connecting
        case .disconnecting:
            return .disconnecting
        case .connected:
            return .connected
        }
    }
}
