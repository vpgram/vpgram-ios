import Foundation

public final class ApiClient {
    public enum Event: Sendable {
        case requestStarted(requestId: String, endpoint: ApiEndpoint)
        case requestIntercepted(requestId: String, endpoint: ApiEndpoint, urlRequest: URLRequest)
        case responseIntercepted(requestId: String, endpoint: ApiEndpoint, urlResponse: HTTPURLResponse?, data: ResponseDataType?, error: Error?)
        case requestFinished(requestId: String, endpoint: ApiEndpoint, apiResponse: ApiResponse)
    }
    
    public let transport: ApiClientTransport
    public private(set) var configuration: ApiClientConfiguration
    public let requestMiddlewares: [ApiClientRequestMiddleware]
    public let responseMiddlewares: [ApiClientResponseMiddleware]
    
    public let eventsStream: AsyncStream<ApiClient.Event>
    public let eventsStreamContinuation: AsyncStream<ApiClient.Event>.Continuation?
    
    public init(
        transport: ApiClientTransport,
        configuration: ApiClientConfiguration,
        requestMiddlewares: [ApiClientRequestMiddleware] = [],
        responseMiddlewares: [ApiClientResponseMiddleware] = []
    ) {
        self.transport = transport
        self.configuration = configuration
        self.requestMiddlewares = requestMiddlewares
        self.responseMiddlewares = responseMiddlewares
        
        // Create AsyncStream with buffering
        var localContinuation: AsyncStream<ApiClient.Event>.Continuation?
        self.eventsStream = AsyncStream(ApiClient.Event.self, bufferingPolicy: .unbounded) { continuation in
            localContinuation = continuation
        }
        self.eventsStreamContinuation = localContinuation
    }
    
    deinit {
        eventsStreamContinuation?.finish()
    }
    
    public func setConfiguration(_ configuration: ApiClientConfiguration) {
        self.configuration = configuration
    }
    
    public func makeRequestInterceptor(
        next: @Sendable @escaping (ApiEndpoint, Int) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int)
    ) -> @Sendable (ApiEndpoint, Int) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int) {
        var requestNext: @Sendable (ApiEndpoint, Int) async throws -> (ApiEndpoint, URLResponse?, ResponseDataType, Int) = { _endpoint, _attempt in
            try await wrappingErrors {
                return try await next(_endpoint, _attempt)
            } mapError: { error in
                ApiError.map(from: error) {
                    if $0.isUrlSessionTaskCancelledNSError {
                        ApiError.requestCancelled
                    } else {
                        ApiError.generalNetworkError($0)
                    }
                }
            }
        }
        for middleware in requestMiddlewares.reversed() {
            let tmp = requestNext
            requestNext = { _endpoint, _attempt in
                try await wrappingErrors {
                    try await middleware.intercept(_endpoint, attempt: _attempt, next: tmp)
                } mapError: { error in
                    ApiError.map(from: error) {
                        ApiError.requestMiddlewareFailed(middlewareType: type(of: middleware), error: $0)
                    }
                }
            }
        }
        return requestNext
    }
    
    public func makeResponseInterceptor(
        next: @Sendable @escaping (ApiEndpoint, URLResponse?, ResponseDataType, Int) async throws -> (URLResponse?, ResponseDataType, Int),
        retry: @Sendable @escaping (ApiEndpoint, Int) async throws -> (URLResponse?, ResponseDataType, Int)
    ) -> @Sendable (ApiEndpoint, URLResponse?, ResponseDataType, Int) async throws -> (URLResponse?, ResponseDataType, Int) {
        var responseNext: @Sendable (ApiEndpoint, URLResponse?, ResponseDataType, Int) async throws -> (URLResponse?, ResponseDataType, Int) = {
            _endpoint, _response, _data, _attempt in
            return try await next(_endpoint, _response, _data, _attempt)
        }
        for middleware in responseMiddlewares.reversed() {
            let tmp = responseNext
            responseNext = { _endpoint, _response, _data, _attempt in
                try await wrappingErrors {
                    try await middleware.intercept(
                        _endpoint,
                        response: _response,
                        data: _data,
                        attempt: _attempt,
                        next: tmp,
                        retry: retry
                    )
                } mapError: { error in
                    ApiError.map(from: error) {
                        ApiError.responseMiddlewareFailed(middlewareType: type(of: middleware), error: $0)
                    }
                }
            }
        }
        return responseNext
    }
}
