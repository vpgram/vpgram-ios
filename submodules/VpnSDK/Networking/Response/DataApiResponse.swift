import Foundation

import Foundation

public struct DataApiResponse: ApiResponse {
    public let data: Data?
    
    public var result: Result<Data?, ApiError> {
        if let error {
            return .failure(error)
        } else {
            return .success(data)
        }
    }
    
    public init(
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: ApiError?,
        metrics: URLSessionTaskMetrics?
    ) {
        self.endpoint = endpoint
        self.statusCode = urlResponse?.statusCode
        self.urlResponse = urlResponse
        self.contentType = urlResponse?.mimeType
        self.headers = urlResponse?.allHeaderFields as? [String : String]
        self.textEncodingName = urlResponse?.textEncodingName
        self.data = data
        self.error = error
        self.metrics = metrics
    }
    
    public static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> DataApiResponse {
        DataApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            data: nil,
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
        DataApiResponse:
        endpoint: \(endpoint?.debugDescription ?? "none"))
        data: \(String(describing: data).truncated(limit: 20 * 1024, position: .middle))
        statusCode: \(String(describing: statusCode))
        contentType: \(String(describing: contentType))
        headers: \(String(describing: headers))
        textEncodingName: \(String(describing: textEncodingName))
        error: \(String(describing: error))
        ------------
        """
    }
}
