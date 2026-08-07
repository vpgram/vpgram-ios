import Foundation
import FirebaseAnalytics

public final class FirebaseAnalyticsLogger {
    public static let shared = FirebaseAnalyticsLogger()

    private init() {}

    public func logVpnSDKError(_ error: Error) {
        Analytics.logEvent("vpn_sdk_error", parameters: [
            "message": truncate(error.localizedDescription)
        ])
    }

    public func logVpnAuthorizationError(_ error: Error) {
        Analytics.logEvent("vpn_auth_error", parameters: [
            "message": truncate(error.localizedDescription)
        ])
    }

    private func truncate(_ value: String) -> String {
        String(value.prefix(100))
    }
}
