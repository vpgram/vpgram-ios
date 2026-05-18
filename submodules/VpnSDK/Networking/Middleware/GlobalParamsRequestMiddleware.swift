import Foundation

public final class GlobalParamsRequestMiddleware: ApiClientRequestMiddleware {
    private let userAgent: @Sendable () -> String
    private let deviceId: @Sendable () -> String

    public init(
        userAgent: @Sendable @escaping () -> String,
        deviceId: @Sendable @escaping () -> String
    ) {
        self.userAgent = userAgent
        self.deviceId = deviceId
    }

    public func intercept(
        _ endpoint: ApiEndpoint,
        attempt: Int,
        next: @Sendable (ApiEndpoint, Int) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int)
    ) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int) {
        var updatedHeaders: [String: String] = endpoint.headers
        updatedHeaders["User-Agent"] = userAgent()
        updatedHeaders["X-Device-Id"] = deviceId()
        if let preferredLanguageCode = Locale.preferredLanguages.first {
            // Send preferred language selected by user in iOS Settings
            // (BCP 47), which combines ISO 639 language codes with ISO 3166 country codes
            // The format is typically: "language-COUNTRY" or "language-Script-COUNTRY"
            // usually looks like "en-US" or "zh-Hant-TW"
            updatedHeaders["X-Preferred-Lang"] = preferredLanguageCode
        }
        updatedHeaders["X-Supported-Awg-Version"] = "1.5"
        let updatedEndpoint = endpoint.modifying(\.headers, to: updatedHeaders)

        return try await next(updatedEndpoint, attempt)
    }
}
