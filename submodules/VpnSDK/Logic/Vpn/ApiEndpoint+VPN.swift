import Foundation

public extension ApiEndpoint {
    static func downloadAnonymousAWGKey(
        keyType: String?,
        countryCode: String?
    ) -> ApiEndpoint {
        var query: [String: String] = [:]
        if let keyType, !keyType.isEmpty {
            query["key_type"] = keyType
        }
        if let countryCode, !countryCode.isEmpty {
            query["iso_country_code"] = countryCode
        }
        return ApiEndpoint(
            path: "client-api/v1/download-anonymous-key",
            method: .get,
            queryParameters: query
        )
    }
}
