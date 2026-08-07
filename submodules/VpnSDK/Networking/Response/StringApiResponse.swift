import Foundation

import Foundation

public struct StringApiResponse: ApiResponse {
    public let string: String?
    
    public var result: Result<String, ApiError> {
        if let error {
            return .failure(error)
        } else if let string {
            return .success(string)
        } else {
            return .failure(.unexpectedResponse)
        }
    }
    
    public init(
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        string: String?,
        error: ApiError?,
        metrics: URLSessionTaskMetrics?
    ) {
        self.endpoint = endpoint
        self.statusCode = urlResponse?.statusCode
        self.urlResponse = urlResponse
        self.contentType = urlResponse?.mimeType
        self.headers = urlResponse?.allHeaderFields as? [String : String]
        self.textEncodingName = urlResponse?.textEncodingName
        self.string = string
        self.error = error
        self.metrics = metrics
    }
    
    public static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> StringApiResponse {
        StringApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            string: nil,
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
        StringApiResponse:
        endpoint: \(endpoint?.debugDescription ?? "none"))
        string: \(string?.truncated(limit: 20 * 1024, position: .middle) ?? "")
        statusCode: \(String(describing: statusCode))
        contentType: \(String(describing: contentType))
        headers: \(String(describing: headers))
        textEncodingName: \(String(describing: textEncodingName))
        error: \(String(describing: error))
        ------------
        """
    }
}
