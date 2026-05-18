import Foundation

public protocol ApiClientResponseMiddleware: Sendable {
    func intercept(
        _ endpoint: ApiEndpoint,
        response: URLResponse?,
        data: ResponseDataType,
        attempt: Int,
        next: @Sendable (ApiEndpoint, URLResponse?, ResponseDataType, Int) async throws -> (URLResponse?, ResponseDataType, Int),
        retry: @Sendable (ApiEndpoint, Int) async throws -> (URLResponse?, ResponseDataType, Int)
    ) async throws -> (URLResponse?, ResponseDataType, Int)
}
