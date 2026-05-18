import Foundation

public protocol ApiClientRequestMiddleware: Sendable {
    func intercept(
        _ endpoint: ApiEndpoint,
        attempt: Int,
        next: @Sendable (ApiEndpoint, Int) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int)
    ) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int)
}
