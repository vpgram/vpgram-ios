import Foundation

public protocol ApiResponseDeserializer {
    associatedtype ResponseType: ApiResponse
    
    func deserialize(
        endpoint: ApiEndpoint,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: Error?,
        metrics: URLSessionTaskMetrics?
    ) -> ResponseType
    
    func makeErrorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> ResponseType
}
