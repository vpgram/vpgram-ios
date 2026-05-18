import Foundation

public final class DataApiResponseDeserializer: ApiResponseDeserializer {
    public typealias ResponseType = DataApiResponse
    public let allowDataNil: Bool
    
    public init(allowDataNil: Bool) {
        self.allowDataNil = allowDataNil
    }
    
    public func deserialize(
        endpoint: ApiEndpoint,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: Error?,
        metrics: URLSessionTaskMetrics?
    ) -> DataApiResponse {
        let resultData: Data?
        let apiError: ApiError?

        if let error = error {
            resultData = nil
            apiError = ApiError.map(from: error) { ApiError.generalNetworkError($0) }
        } else if let validData = data {
            resultData = validData
            apiError = nil
        } else {
            if self.allowDataNil {
                resultData = Data()
                apiError = nil
            } else {
                resultData = nil
                apiError = ApiError.responseDeserializationFailed(with: .inputDataNil)
            }
        }

        return DataApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            data: resultData,
            error: apiError,
            metrics: metrics
        )
    }
    
    public func makeErrorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> DataApiResponse {
        return .errorResponse(
            error: error,
            endpoint: endpoint,
            urlResponse: urlResponse,
            metrics: metrics
        )
    }
}
