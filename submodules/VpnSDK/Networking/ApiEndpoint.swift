import Foundation

public enum HttpMethod: String, Sendable {
    case options = "OPTIONS"
    case get     = "GET"
    case head    = "HEAD"
    case post    = "POST"
    case put     = "PUT"
    case patch   = "PATCH"
    case delete  = "DELETE"
    case trace   = "TRACE"
    case connect = "CONNECT"
}

extension URLRequest {
    public var method: HttpMethod? {
        get {
            if let httpMethod {
                return HttpMethod(rawValue: httpMethod)
            } else {
                return nil
            }
        }
        set {
            httpMethod = newValue?.rawValue
        }
    }
    
    public func validate() throws {
        if method == .get, httpBody != nil {
            throw ApiError.urlRequestValidationBodyDataInGETRequest
        }
    }
}

public enum ApiEndpointParameters: Sendable {
    case formUrlEncoded(parameters: [String: any Any & Sendable])
    case multipartFormData(encode: @Sendable (inout MultipartFormData) throws -> Void)
    case jsonDictionary(parameters: [String: any Any & Sendable])
    case jsonObject(object: Any & Sendable)
    case jsonCodable(codable: any Codable & Sendable)
    case empty
}


public struct ApiEndpoint: Sendable {
    /// Will be ignored if url != nil
    public var path: String?
    /// If non-empty path provided will be ignored
    public var url: URL?
    public var method: HttpMethod
    public var timeoutInterval: TimeInterval?
    public var cachePolicy: NSURLRequest.CachePolicy
    public var queryParameters: [String: String]
    public var headers: [String: String]
    public var parameters: ApiEndpointParameters
    
    public var debugDescription: String {
        return """
        \n
        \tApiEndpoint:
        \tpath: \(String(describing: path))
        \turl: \(String(describing: url))
        \tmethod: \(method) 
        \theaders: \(String(describing: headers).truncated(limit: 20 * 1024, position: .middle))
        \tqueryParameters: \(String(describing: queryParameters).truncated(limit: 20 * 1024, position: .middle))
        \tparameters: \(String(describing: parameters).truncated(limit: 20 * 1024, position: .middle))
        """
    }
    
    public init(
        path: String,
        method: HttpMethod,
        timeoutInterval: TimeInterval? = nil,
        cachePolicy: NSURLRequest.CachePolicy = .useProtocolCachePolicy,
        queryParameters: [String : String] = [:],
        headers: [String : String] = [:],
        parameters: ApiEndpointParameters = .empty
    ) {
        self.init(
            path: path,
            url: nil,
            method: method,
            timeoutInterval: timeoutInterval,
            cachePolicy: cachePolicy,
            queryParameters: queryParameters,
            headers: headers,
            parameters: parameters
        )
    }
    
    public init(
        url: URL,
        method: HttpMethod,
        timeoutInterval: TimeInterval? = nil,
        cachePolicy: NSURLRequest.CachePolicy = .useProtocolCachePolicy,
        queryParameters: [String : String] = [:],
        headers: [String : String] = [:],
        parameters: ApiEndpointParameters = .empty
    ) {
        self.init(
            path: nil,
            url: url,
            method: method,
            timeoutInterval: timeoutInterval,
            cachePolicy: cachePolicy,
            queryParameters: queryParameters,
            headers: headers,
            parameters: parameters
        )
    }
    
    private init(
        path: String?,
        url: URL?,
        method: HttpMethod,
        timeoutInterval: TimeInterval?,
        cachePolicy: NSURLRequest.CachePolicy,
        queryParameters: [String : String],
        headers: [String : String],
        parameters: ApiEndpointParameters
    ) {
        self.path = path
        self.url = url
        self.method = method
        self.timeoutInterval = timeoutInterval
        self.cachePolicy = cachePolicy
        self.queryParameters = queryParameters
        self.headers = headers
        self.parameters = parameters
    }
    
    public func asURL(configuration: ApiClientConfiguration) throws -> URL {
        if let specificUrl = self.url {
            return specificUrl
        } else if let path = self.path, !path.isEmpty {
            return configuration.baseUrl().appendingPathComponent(path)
        } else {
            assertionFailure("At least one of `url` or non-empty `path` must be provided to create URLRequest from ApiEndpoint")
            throw ApiError.encodingRequestFailed()
        }
    }
    
    public func asURLRequest(configuration: ApiClientConfiguration) throws -> URLRequest {
        do {
            let url = try self.asURL(configuration: configuration)
            var urlRequest = URLRequest(url: url)
            urlRequest.httpMethod = self.method.rawValue
            urlRequest.timeoutInterval = self.timeoutInterval ?? configuration.defaultRequestTimeoutInterval
            urlRequest.cachePolicy = self.cachePolicy
            for eachHeader in headers {
                urlRequest.setValue(eachHeader.value, forHTTPHeaderField: eachHeader.key)
            }
            if queryParameters.isEmpty == false {
                urlRequest = try configuration.queryStringUrlEncoding.encode(urlRequest, with: queryParameters)
            }
            switch parameters {
            case let .formUrlEncoded(parameters):
                urlRequest = try configuration.parametersUrlEncoding.encode(urlRequest, with: parameters)
            case let .multipartFormData(encode):
                var multipartFormData = MultipartFormData()
                try encode(&multipartFormData)
                try multipartFormData.encodeData(to: &urlRequest)
            case let .jsonDictionary(parameters):
                urlRequest = try configuration.parametersJsonEncoding.encode(urlRequest, with: parameters)
            case let .jsonObject(object):
                urlRequest = try configuration.parametersJsonEncoding.encode(urlRequest, withJSONObject: object)
            case let .jsonCodable(codable):
                let data = try configuration.jsonEncoder.encode(codable)
                urlRequest.httpBody = data
                if urlRequest.value(forHTTPHeaderField: "Content-Type") == nil {
                    urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
                }
            case .empty:
                break
            }
            return urlRequest
        } catch {
            throw ApiError.encodingRequestFailed(with: error)
        }
    }
    
    public func modifying<T>(_ keyPath: WritableKeyPath<ApiEndpoint, T>, to value: T) -> ApiEndpoint {
        var copy = self
        copy[keyPath: keyPath] = value
        return copy
    }
}
