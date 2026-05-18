import Foundation

public final class StringApiResponseDeserializer: ApiResponseDeserializer {
    public typealias ResponseType = StringApiResponse
    public let encoding: String.Encoding?
    public let allowDataNil: Bool
    
    public init(
        encoding: String.Encoding?,
        allowDataNil: Bool
    ) {
        self.encoding = encoding
        self.allowDataNil = allowDataNil
    }
    
    public func deserialize(
        endpoint: ApiEndpoint,
        urlResponse: HTTPURLResponse?,
        data: Data?,
        error: Error?,
        metrics: URLSessionTaskMetrics?
    ) -> StringApiResponse {
        let string: String?
        let apiError: ApiError?

        if let error = error {
            string = nil
            apiError = ApiError.map(from: error) { ApiError.generalNetworkError($0) }
        } else if let validData = data {
            let detectedEncoding: String.Encoding
            // If provided use provided, otherwise detect from response
            if let encoding {
                detectedEncoding = encoding
            } else if let encodingName = urlResponse?.textEncodingName as CFString? {
                detectedEncoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringConvertIANACharSetNameToEncoding(encodingName)
                ))
            } else {
                detectedEncoding = String.Encoding.isoLatin1
            }
            if let decodedString = String(data: validData, encoding: detectedEncoding) {
                string = decodedString
                apiError = nil
            } else {
                string = nil
                apiError = ApiError.responseDeserializationFailed(with: .stringDeserializationFailed(encoding: detectedEncoding))
            }
        } else {
            if self.allowDataNil {
                string = ""
                apiError = nil
            } else {
                string = nil
                apiError = ApiError.responseDeserializationFailed(with: .inputDataNil)
            }
        }

        return StringApiResponse(
            endpoint: endpoint,
            urlResponse: urlResponse,
            string: string,
            error: apiError,
            metrics: metrics
        )
    }
    
    public func makeErrorResponse(
        error: ApiError,
        endpoint: ApiEndpoint?,
        urlResponse: HTTPURLResponse?,
        metrics: URLSessionTaskMetrics?
    ) -> StringApiResponse {
        return .errorResponse(
            error: error,
            endpoint: endpoint,
            urlResponse: urlResponse,
            metrics: metrics
        )
    }
}

