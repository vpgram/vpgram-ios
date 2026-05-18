import Foundation

public final class JsonApiResponseDeserializer<R: Any & Sendable>: ApiResponseDeserializer {
    public typealias ResponseType = JsonApiResponse<R>
    public let options: JSONSerialization.ReadingOptions
    public let allowDataNilOrZeroLength: Bool
    
    public init(
        options: JSONSerialization.ReadingOptions,
        allowDataNilOrZeroLength: Bool
    ) {
        self.options = options
        self.allowDataNilOrZeroLength = allowDataNilOrZeroLength
    }
    
    public func deserialize(
        endpoint: ApiEndpoint,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: Error?,
        metrics: URLSessionTaskMetrics?
    ) -> JsonApiResponse<R> {
        let json: R?
        let apiError: ApiError?

        if let error = error {
            json = nil
            apiError = ApiError.map(from: error) { ApiError.generalNetworkError($0) }
        } else if
            let validData = data,
            validData.isEmpty == false
        {
            do {
                let jsonAny = try JSONSerialization.jsonObject(with: validData, options: self.options)
                if let jsonCasted = jsonAny as? R {
                    json = jsonCasted
                    apiError = nil
                } else {
                    json = nil
                    apiError = ApiError.responseDeserializationFailed(with: .jsonUnexpectedCastedObject)
                }
            } catch {
                json = nil
                apiError = ApiError.responseDeserializationFailed(with: .jsonDeserializationFailed(error: error))
            }
        } else {
            if self.allowDataNilOrZeroLength {
                json = nil
                apiError = nil
            } else {
                json = nil
                apiError = ApiError.responseDeserializationFailed(with: .inputDataNilOrZeroLength)
            }
        }

        return JsonApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            json: json,
            error: apiError,
            metrics: metrics
        )
    }
    
    public func makeErrorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> JsonApiResponse<R> {
        return .errorResponse(
            error: error,
            endpoint: endpoint,
            urlResponse: urlResponse,
            metrics: metrics
        )
    }
}
