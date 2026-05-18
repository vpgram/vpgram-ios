import Foundation

public enum VpnSDKError: LocalizedError {
    case unsupportedVPNType
    case downloadedConfigUnreadable
    case invalidAPIEndpoint
    case unexpectedStatusCode(Int)
    case connectionFailed
    case statusTransitionTimedOut(expected: VPNStatus)
    case statusPollingInProgress

    public var errorDescription: String? {
        switch self {
        case .unsupportedVPNType:
            return "Only WireGuard is currently supported by VpnSDK."
        case .downloadedConfigUnreadable:
            return "Downloaded VPN configuration cannot be read."
        case .invalidAPIEndpoint:
            return "Anonymous key endpoint URL cannot be built."
        case let .unexpectedStatusCode(code):
            return "Unexpected API status code: \(code)."
        case .connectionFailed:
            return "VPN connection failed before reaching the connected state."
        case let .statusTransitionTimedOut(expected):
            return "VPN status transition timed out. Expected status: \(expected)."
        case .statusPollingInProgress:
            return "VPN status polling is already in progress."
        }
    }
}
