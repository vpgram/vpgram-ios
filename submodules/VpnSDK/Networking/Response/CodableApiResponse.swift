import Foundation

/// Use this type when you don't care what particular json you need to decode and it can be null
public typealias NullCodable = Optional<AnyCodable>

/// Use this type when you don't care what particular json you need to decode but it's required to be non-null
public class AnyCodable: Codable {
    // Do nothing - just successfully initialize
    public init() {}
}

public struct CodableApiResponse<T>: ApiResponse where T: Codable & Sendable {
    public let codable: T?
    
    public var result: Result<T, ApiError> {
        if let error {
            return .failure(error)
        } else if let codable {
            return .success(codable)
        } else {
            // Handle Nested optionals T? - is optional, but T could be also optional (NullCodable which is - `AnyCodable?`)
            // In this case nil should be a value of nested optional
            if let optionalCodable: T = codable.unwrapIfOptional() {
                return .success(optionalCodable)
            } else {
                return .failure(.unexpectedResponse)
            }
        }
    }
    
    public init(
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        codable: T?,
        error: ApiError?,
        metrics: URLSessionTaskMetrics?
    ) {
        self.endpoint = endpoint
        self.statusCode = urlResponse?.statusCode
        self.urlResponse = urlResponse
        self.contentType = urlResponse?.mimeType
        self.headers = urlResponse?.allHeaderFields as? [String : String]
        self.textEncodingName = urlResponse?.textEncodingName
        self.codable = codable
        self.error = error
        self.metrics = metrics
    }
    
    public static func errorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> CodableApiResponse<T> {
        CodableApiResponse<T>(
            endpoint: endpoint,
            urlResponse: urlResponse,
            codable: nil,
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
        CodableApiResponse:
        endpoint: \(endpoint?.debugDescription ?? "none"))
        codableType: \(T.self) 
        codable: \(String(describing: codable).truncated(limit: 20 * 1024, position: .middle))
        statusCode: \(String(describing: statusCode))
        contentType: \(String(describing: contentType))
        headers: \(String(describing: headers))
        textEncodingName: \(String(describing: textEncodingName))
        error: \(String(describing: error))
        ------------
        """
    }
}

extension Optional {
    func unwrapIfOptional<T>() -> T? {
        if let value = self as? T {
            return value
        }
        return nil
    }
}
