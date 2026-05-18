import Foundation

public final class CodableApiResponseDeserializer<R: Codable & Sendable>: ApiResponseDeserializer {
    public typealias ResponseType = CodableApiResponse<R>
    public let jsonDecoder: JSONDecoder
    
    public init(jsonDecoder: JSONDecoder) {
        self.jsonDecoder = jsonDecoder
    }
    
    public func deserialize(
        endpoint: ApiEndpoint,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: Error?,
        metrics: URLSessionTaskMetrics?
    ) -> CodableApiResponse<R> {
        let codable: R?
        let apiError: ApiError?

        if let error = error {
            codable = nil
            apiError = ApiError.map(from: error) { ApiError.generalNetworkError($0) }
        } else if let data {
            do {
                codable = try jsonDecoder.decode(R.self, from: data)
                apiError = nil
            } catch {
                codable = nil
                apiError = ApiError.responseDeserializationFailed(with: .codableDeserializationFailed(error: error))
            }
        } else {
            codable = nil
            apiError = ApiError.responseDeserializationFailed(with: .inputDataNilOrZeroLength)
        }

        return CodableApiResponse<R>(
            endpoint: endpoint,
            urlResponse: urlResponse,
            codable: codable,
            error: apiError,
            metrics: metrics
        )
    }
    
    public func makeErrorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> CodableApiResponse<R> {
        return .errorResponse(
            error: error,
            endpoint: endpoint,
            urlResponse: urlResponse,
            metrics: metrics
        )
    }
}
