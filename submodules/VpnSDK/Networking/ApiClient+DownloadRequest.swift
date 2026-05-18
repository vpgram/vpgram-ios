import Foundation

public extension ApiClient {
    
    func download(
        endpoint: ApiEndpoint
    ) async -> DownloadApiResponse {
        let configuration = self.configuration
        let transport = self.transport
        let sessionTaskDelegate = ApiSessionTaskDelegate()
        let requestId = UUID().uuidString
        
        // Intercept request middlewares, prepare recursive closures chain
        let interceptRequest = makeRequestInterceptor { _endpoint, _attempt in
            let urlRequest = try _endpoint.asURLRequest(configuration: configuration)
            try urlRequest.validate()
            let (urlResponse, url) = try await transport.download(
                for: urlRequest,
                delegate: sessionTaskDelegate
            )
            
            // Send requestIntercepted event
            self.emitEvent(.requestIntercepted(
                requestId: requestId,
                endpoint: _endpoint,
                urlRequest: urlRequest
            ))
            
            return (_endpoint, urlResponse, .fileUrl(url), _attempt)
        }
        // Intercept response middlewares, prepare recursive closures chain
        let interceptResponse = makeResponseInterceptor(
            next: { _, _response, _url, _attempt in
                return (_response, _url, _attempt)
            },
            retry: { _endpoint, _attempt in
                let retriedResult = try await interceptRequest(_endpoint, _attempt + 1)
                return (retriedResult.1, retriedResult.2, retriedResult.3)
            }
        )
        
        var attempt = 1
        var endpoint = endpoint
        var urlResponse: URLResponse?
        var responseData: ResponseDataType?
        let apiResponse: DownloadApiResponse
        do {
            // Send requestStarted event
            emitEvent(.requestStarted(
                requestId: requestId,
                endpoint: endpoint
            ))
            
            var localResponseData: ResponseDataType
            // First intercept through all request middlewares.
            // On this step we go into each request middleware which can modify original endpoint or return response and interrupt chain.
            // Last interception step is to call transport and receive response and data.
            let requestInterceptionResult = try await interceptRequest(endpoint, attempt)
            endpoint = requestInterceptionResult.0
            urlResponse = requestInterceptionResult.1
            localResponseData = requestInterceptionResult.2
            attempt = requestInterceptionResult.3
            responseData = localResponseData
            
            // Then intercept through all response middlewares
            // On this step we go into each response middleware which can modify received response or file url.
            // Last interception step is to call transport and receive response and file url.
            let responseInterceptionResult = try await interceptResponse(endpoint, urlResponse, localResponseData, attempt)
            urlResponse = responseInterceptionResult.0
            localResponseData = responseInterceptionResult.1
            attempt = responseInterceptionResult.2
            responseData = localResponseData
            
            // Deserialize response with provided deserialize closure
            guard
                let httpUrlResponse = urlResponse as? HTTPURLResponse,
                case let .fileUrl(url) = localResponseData,
                let url
            else {
                throw ApiError.unexpectedResponse
            }
            
            // Send responseIntercepted event in case of success
            emitEvent(.responseIntercepted(
                requestId: requestId,
                endpoint: endpoint,
                urlResponse: urlResponse as? HTTPURLResponse,
                data: localResponseData,
                error: nil
            ))
            
            apiResponse = DownloadApiResponse(
                endpoint: endpoint,
                urlResponse: httpUrlResponse,
                localFileUrl: url,
                error: nil,
                metrics: sessionTaskDelegate.metrics
            )
        } catch {
            // Send responseIntercepted event in case of error
            emitEvent(.responseIntercepted(
                requestId: requestId,
                endpoint: endpoint,
                urlResponse: urlResponse as? HTTPURLResponse,
                data: responseData,
                error: error
            ))
            
            apiResponse = .errorResponse(
                error: ApiError.map(from: error) { ApiError.generalNetworkError($0) },
                endpoint: endpoint,
                urlResponse: urlResponse as? HTTPURLResponse,
                metrics: sessionTaskDelegate.metrics
            )
        }
        
        return apiResponse
    }
    
    @discardableResult
    func download(
        endpoint: ApiEndpoint,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (DownloadApiResponse) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let result = await download(endpoint: endpoint)
            callbackQueue.async {
                completion(result)
            }
        }
    }
}
