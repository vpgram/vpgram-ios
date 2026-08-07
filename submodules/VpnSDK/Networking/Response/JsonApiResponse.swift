import Foundation

public struct JsonApiResponse<T>: ApiResponse where T: Any & Sendable {
    public let json: T?
    
    public var result: Result<T, ApiError> {
        if let error {
            return .failure(error)
        } else if let json {
            return .success(json)
        } else {
            return .failure(.unexpectedResponse)
        }
    }
    
    public init(
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        json: T?,
        error: ApiError?,
        metrics: URLSessionTaskMetrics?
    ) {
        self.endpoint = endpoint
        self.statusCode = urlResponse?.statusCode
        self.urlResponse = urlResponse
        self.contentType = urlResponse?.mimeType
        self.headers = urlResponse?.allHeaderFields as? [String : String]
        self.textEncodingName = urlResponse?.textEncodingName
        self.json = json
        self.error = error
        self.metrics = metrics
    }
    
    public static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> JsonApiResponse<T> {
        JsonApiResponse<T>(
            endpoint: endpoint,
            urlResponse: urlResponse,
            json: nil,
            error: error,
            metrics: metrics
        )
    }
    
    // MARK: ApiResponse
    public let endpoint: ApiEndpoint?
    public let error: ApiError?
    public let statusCode: Int?
    public let urlResponse: HTTPURLResponse?
    public let headers: [String : String]?
    public let contentType: String?
    public let textEncodingName: String?
    public let metrics: URLSessionTaskMetrics?
    public var debugDescription: String {
        return """
        \n------------
        JsonApiResponse:
        endpoint: \(endpoint?.debugDescription ?? "none"))
        json: \(String(describing: json).truncated(limit: 20 * 1024, position: .middle))
        statusCode: \(String(describing: statusCode))
        contentType: \(String(describing: contentType))
        headers: \(String(describing: headers))
        textEncodingName: \(String(describing: textEncodingName))
        error: \(String(describing: error))
        ------------
        """
    }
}
