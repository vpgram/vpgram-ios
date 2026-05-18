import Foundation

public protocol ApiResponse: Sendable {
    var endpoint: ApiEndpoint? { get }
    var error: ApiError? { get }
    var statusCode: Int? { get }
    var urlResponse: HTTPURLResponse? { get }
    var headers: [String : String]? { get }
    var contentType: String? { get }
    var textEncodingName: String? { get }
    var metrics: URLSessionTaskMetrics? { get }
    var debugDescription: String { get }
    
    static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> Self
}
