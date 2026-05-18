import Foundation

public struct ApiError: Error {
    public var code: ApiErrorCode
    public var reasonError: Error?
    public var message: String?
    public var info: [String: Any]?
    
    public init(
        code: ApiErrorCode,
        reasonError: Error? = nil,
        message: String? = nil,
        info: [String: Any]? = nil
    ) {
        self.code = code
        self.reasonError = reasonError
        self.message = message
        self.info = info
    }
    
    public static func map(
        from error: any Error,
        mapError: ((any Error) -> ApiError)? = nil
    ) -> ApiError {
        if let apiError = error as? ApiError {
            return apiError
        } else {
            if let mapError {
                return mapError(error)
            } else {
                return ApiError.generalNetworkError(error)
            }
        }
    }
}

public struct ApiErrorCode: RawRepresentable, Equatable, Hashable, Comparable {
    public static func < (lhs: ApiErrorCode, rhs: ApiErrorCode) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
    
    public private(set) var rawValue: String
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
    
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

public extension ApiErrorCode {
    static let generalNetworkError = ApiErrorCode("generalNetworkError")
    static let requestCancelled = ApiErrorCode("requestCancelled")
    static let unexpectedResponse = ApiErrorCode("unexpectedResponse")
    static let encodingRequestFailed = ApiErrorCode("encodingRequestFailed")
    static let decodingResponseFailed = ApiErrorCode("decodingResponseFailed")
    static let responseDeserializationFailed = ApiErrorCode("responseDeserializationFailed")
    static let wrongStatus = ApiErrorCode("wrongStatus")
    static let requestMiddlewareFailed = ApiErrorCode("requestMiddlewareFailed")
    static let responseMiddlewareFailed = ApiErrorCode("responseMiddlewareFailed")
    static let urlRequestValidationBodyDataInGETRequest = ApiErrorCode("urlRequestValidationBodyDataInGETRequest")
    static let parameterEncodingFailed = ApiErrorCode("parameterEncodingFailed")
    static let uploadRequestSerializationFailed = ApiErrorCode("uploadRequestSerializationFailed")
}

public extension ApiError {
    static func generalNetworkError(_ error: any Error) -> ApiError {
        ApiError(code: .generalNetworkError, reasonError: error)
    }
    
    static var requestCancelled: ApiError {
        ApiError(code: .requestCancelled)
    }
    
    static var unexpectedResponse: ApiError {
        ApiError(code: .unexpectedResponse)
    }
    
    static func encodingRequestFailed(with error: (any Error)? = nil) -> ApiError {
        ApiError(code: .encodingRequestFailed, reasonError: error)
    }
    
    static func decodingResponseFailed(with error: any Error) -> ApiError {
        ApiError(code: .decodingResponseFailed, reasonError: error)
    }
    
    static func responseDeserializationFailed(with error: ApiResponseDeserializationError) -> ApiError {
        ApiError(code: .responseDeserializationFailed, reasonError: error)
    }
    
    static func wrongStatus(_ status: Int) -> ApiError {
        ApiError(code: .wrongStatus, info: ["status": status])
    }
    
    static func requestMiddlewareFailed(middlewareType: Any.Type, error: any Error) -> ApiError {
        ApiError(
            code: .requestMiddlewareFailed,
            reasonError: error,
            info: ["middlewareType": middlewareType]
        )
    }
    
    static func responseMiddlewareFailed(middlewareType: Any.Type, error: any Error) -> ApiError {
        ApiError(code: .responseMiddlewareFailed, info: ["middlewareType": middlewareType])
    }
    
    static var urlRequestValidationBodyDataInGETRequest: ApiError {
        ApiError(code: .urlRequestValidationBodyDataInGETRequest)
    }
    
    static func parameterEncodingFailed(with error: ParameterEncodingFailureError) -> ApiError {
        ApiError(code: .parameterEncodingFailed, reasonError: error)
    }
    
    static var uploadRequestSerializationFailed: ApiError {
        ApiError(code: .uploadRequestSerializationFailed)
    }
}

public extension Error {
    func isApiError(withCode code: ApiErrorCode) -> Bool {
        if
            let apiError = self as? ApiError,
            apiError.code == code
        {
            return true
        } else {
            return false
        }
    }
}
