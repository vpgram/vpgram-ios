import Foundation

public extension ApiClient {
    
    // MARK: Generic Request
    
    func request<Deserializer>(
        endpoint: ApiEndpoint,
        deserializer: Deserializer
    ) async -> Deserializer.ResponseType where Deserializer: ApiResponseDeserializer {
        let configuration = self.configuration
        let transport = self.transport
        let sessionTaskDelegate = ApiSessionTaskDelegate()
        let requestId = UUID().uuidString
        
        // Intercept request middlewares, prepare recursive closures chain
        let interceptRequest = makeRequestInterceptor { _endpoint, _attempt in
            let urlRequest = try _endpoint.asURLRequest(configuration: configuration)
            try urlRequest.validate()
            let (urlResponse, data) = try await transport.data(
                for: urlRequest,
                delegate: sessionTaskDelegate
            )
            
            // Send requestIntercepted event
            self.emitEvent(.requestIntercepted(
                requestId: requestId,
                endpoint: _endpoint,
                urlRequest: urlRequest
            ))
            
            return (_endpoint, urlResponse, .data(data), _attempt)
        }
        // Intercept response middlewares, prepare recursive closures chain
        let interceptResponse = makeResponseInterceptor(
            next: { _, _response, _data, _attempt in
                return (_response, _data, _attempt)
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
        let apiResponse: Deserializer.ResponseType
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
            // On this step we go into each response middleware which can modify received response or data.
            // Last interception step is to call transport and receive response and data.
            let responseInterceptionResult = try await interceptResponse(endpoint, urlResponse, localResponseData, attempt)
            urlResponse = responseInterceptionResult.0
            localResponseData = responseInterceptionResult.1
            attempt = responseInterceptionResult.2
            responseData = localResponseData
            
            // Deserialize response with provided deserialize closure
            guard
                let httpUrlResponse = urlResponse as? HTTPURLResponse,
                case let .data(data) = localResponseData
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
            
            apiResponse = deserializer.deserialize(
                endpoint: endpoint,
                urlResponse: httpUrlResponse,
                data: data,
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
            
            apiResponse = deserializer.makeErrorResponse(
                error: ApiError.map(from: error) { ApiError.generalNetworkError($0) },
                endpoint: endpoint,
                urlResponse: urlResponse as? HTTPURLResponse,
                metrics: sessionTaskDelegate.metrics
            )
        }
        
        // Send requestFinished event
        emitEvent(.requestFinished(
            requestId: requestId,
            endpoint: endpoint,
            apiResponse: apiResponse
        ))
        
        return apiResponse
    }
    
    @discardableResult
    func request<Deserializer>(
        endpoint: ApiEndpoint,
        deserializer: Deserializer,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (Deserializer.ResponseType) -> Void
    ) -> Task<Void, Never> where Deserializer: ApiResponseDeserializer {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await request(
                endpoint: endpoint,
                deserializer: deserializer
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    // MARK: Request String
    
    func requestString(
        endpoint: ApiEndpoint,
        encoding: String.Encoding? = nil,
        allowDataNil: Bool = true
    ) async -> StringApiResponse {
        return await request(
            endpoint: endpoint,
            deserializer: StringApiResponseDeserializer(
                encoding: encoding,
                allowDataNil: allowDataNil
            )
        )
    }
    
    @discardableResult
    func requestString(
        endpoint: ApiEndpoint,
        encoding: String.Encoding? = nil,
        allowDataNil: Bool = true,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (StringApiResponse) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestString(
                endpoint: endpoint,
                encoding: encoding,
                allowDataNil: allowDataNil
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    // MARK: Request Data
    
    func requestData(
        endpoint: ApiEndpoint,
        allowDataNil: Bool = true
    ) async -> DataApiResponse {
        return await request(
            endpoint: endpoint,
            deserializer: DataApiResponseDeserializer(allowDataNil: allowDataNil)
        )
    }
    
    @discardableResult
    func requestData(
        endpoint: ApiEndpoint,
        allowDataNil: Bool = true,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (DataApiResponse) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestData(
                endpoint: endpoint,
                allowDataNil: allowDataNil
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    // MARK: Request Json
    
    func requestJsonObject(
        endpoint: ApiEndpoint,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true
    ) async -> JsonApiResponse<[String: Any]> {
        return await requestJson(
            endpoint: endpoint,
            jsonType: [String: Any].self,
            options: options,
            allowDataNilOrZeroLength: allowDataNilOrZeroLength
        )
    }
    
    func requestJsonArray(
        endpoint: ApiEndpoint,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true
    ) async -> JsonApiResponse<[Any]> {
        return await requestJson(
            endpoint: endpoint,
            jsonType: [Any].self,
            options: options,
            allowDataNilOrZeroLength: allowDataNilOrZeroLength
        )
    }
    
    func requestJson<T>(
        endpoint: ApiEndpoint,
        jsonType: T.Type,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true
    ) async -> JsonApiResponse<T> {
        return await request(
            endpoint: endpoint,
            deserializer: JsonApiResponseDeserializer<T>(
                options: options,
                allowDataNilOrZeroLength: allowDataNilOrZeroLength
            )
        )
    }
    
    @discardableResult
    func requestJsonObject(
        endpoint: ApiEndpoint,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (JsonApiResponse<[String: Any]>) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestJsonObject(
                endpoint: endpoint,
                options: options,
                allowDataNilOrZeroLength: allowDataNilOrZeroLength
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    @discardableResult
    func requestJsonArray(
        endpoint: ApiEndpoint,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (JsonApiResponse<[Any]>) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestJsonArray(
                endpoint: endpoint,
                options: options,
                allowDataNilOrZeroLength: allowDataNilOrZeroLength
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    @discardableResult
    func requestJson<T>(
        endpoint: ApiEndpoint,
        jsonType: T.Type,
        options: JSONSerialization.ReadingOptions = .allowFragments,
        allowDataNilOrZeroLength: Bool = true,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (JsonApiResponse<T>) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestJson(
                endpoint: endpoint,
                jsonType: jsonType,
                options: options,
                allowDataNilOrZeroLength: allowDataNilOrZeroLength
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
    
    // MARK: - Request Decodable
    
    func requestCodable<T>(
        endpoint: ApiEndpoint,
        codableType: T.Type,
        jsonDecoder: JSONDecoder? = nil
    ) async -> CodableApiResponse<T> {
        return await request(
            endpoint: endpoint,
            deserializer: CodableApiResponseDeserializer<T>(jsonDecoder: jsonDecoder ?? configuration.jsonDecoder)
        )
    }
    
    @discardableResult
    func requestCodable<T>(
        endpoint: ApiEndpoint,
        codableType: T.Type,
        jsonDecoder: JSONDecoder? = nil,
        callbackQueue: DispatchQueue = .main,
        completion: @escaping (CodableApiResponse<T>) -> Void
    ) -> Task<Void, Never> {
        return Task.detached { [weak self] in
            guard let self else { return }
            let response = await requestCodable(
                endpoint: endpoint,
                codableType: codableType,
                jsonDecoder: jsonDecoder
            )
            callbackQueue.async {
                completion(response)
            }
        }
    }
}
