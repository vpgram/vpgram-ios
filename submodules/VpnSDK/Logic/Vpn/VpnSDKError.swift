import Foundation
import NetworkExtension

public enum VpnSDKError: LocalizedError {
    case unsupportedVPNType
    case downloadedConfigEmpty
    case downloadedConfigUnreadable(underlying: Error?)
    case downloadedConfigParseFailed(underlying: Error?)
    case invalidAPIEndpoint
    case unexpectedStatusCode(Int)
    case connectionFailed(underlying: Error?)
    case statusTransitionTimedOut(expected: VPNStatus)
    case statusPollingInProgress

    public var errorDescription: String? {
        switch self {
        case .unsupportedVPNType:
            return "Only WireGuard is currently supported by VpnSDK."
        case .downloadedConfigEmpty:
            return "Downloaded VPN configuration is empty."
        case let .downloadedConfigUnreadable(underlying):
            return "Downloaded VPN configuration cannot be read.\(Self.describeUnderlyingError(underlying))"
        case let .downloadedConfigParseFailed(underlying):
            return "Downloaded VPN configuration is invalid and could not be parsed.\(Self.describeUnderlyingError(underlying))"
        case .invalidAPIEndpoint:
            return "Anonymous key endpoint URL cannot be built."
        case let .unexpectedStatusCode(code):
            if (400 ... 499).contains(code) {
                return "VPN configuration request failed with HTTP \(code). The server rejected the request."
            } else if (500 ... 599).contains(code) {
                return "VPN configuration request failed with HTTP \(code). The server failed to serve the VPN configuration."
            } else {
                return "Unexpected VPN configuration API status code: \(code)."
            }
        case let .connectionFailed(underlying):
            return "VPN connection failed before reaching the connected state.\(Self.describeVPNFailure(underlying))"
        case let .statusTransitionTimedOut(expected):
            return "VPN status transition timed out. Expected status: \(expected)."
        case .statusPollingInProgress:
            return "VPN status polling is already in progress."
        }
    }
}

private extension VpnSDKError {
    static func describeUnderlyingError(_ error: Error?) -> String {
        guard let error else {
            return ""
        }
        let nsError = error as NSError
        return " Underlying error: \(nsError.localizedDescription) (domain: \(nsError.domain), code: \(nsError.code))."
    }

    static func describeVPNFailure(_ error: Error?) -> String {
        guard let error else {
            return ""
        }

        let nsError = error as NSError
        var prefix = " Underlying VPN error: "

        if nsError.domain == NEVPNErrorDomain, let code = NEVPNError.Code(rawValue: nsError.code) {
            switch code {
            case .configurationInvalid, .configurationDisabled, .configurationReadWriteFailed, .configurationStale, .configurationUnknown:
                prefix = " Likely permission/configuration issue: "
            case .connectionFailed:
                prefix = " Likely tunnel startup issue: "
            @unknown default:
                break
            }
        } else if nsError.domain.localizedCaseInsensitiveContains("tunnelprovider")
            || nsError.domain.localizedCaseInsensitiveContains("networkextension")
            || nsError.domain.localizedCaseInsensitiveContains("plugin") {
            prefix = " Likely provider startup issue: "
        }

        return "\(prefix)\(nsError.localizedDescription) (domain: \(nsError.domain), code: \(nsError.code))."
    }
}
