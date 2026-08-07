import Foundation

public struct DownloadApiResponse: ApiResponse {
    public let localFileUrl: URL?
    
    public var result: Result<URL, ApiError> {
        if let error {
            return .failure(error)
        } else if let localFileUrl {
            return .success(localFileUrl)
        } else {
            return .failure(.unexpectedResponse)
        }
    }
    
    public init(
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        localFileUrl: URL?,
        error: ApiError?,
        metrics: URLSessionTaskMetrics?
    ) {
        self.endpoint = endpoint
        self.statusCode = urlResponse?.statusCode
        self.urlResponse = urlResponse
        self.contentType = urlResponse?.mimeType
        self.headers = urlResponse?.allHeaderFields as? [String : String]
        self.textEncodingName = urlResponse?.textEncodingName
        self.localFileUrl = localFileUrl
        self.error = error
        self.metrics = metrics
    }
    
    public static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> DownloadApiResponse {
        DownloadApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            localFileUrl: nil,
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
        DownloadApiResponse:
        endpoint: \(endpoint?.debugDescription ?? "none"))
        localFileUrl: \(String(describing: localFileUrl))
        statusCode: \(String(describing: statusCode))
        contentType: \(String(describing: contentType))
        headers: \(String(describing: headers))
        textEncodingName: \(String(describing: textEncodingName))
        error: \(String(describing: error))
        ------------
        """
    }
}
