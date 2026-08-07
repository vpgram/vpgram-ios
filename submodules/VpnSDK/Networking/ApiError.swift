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

extension ApiError: LocalizedError {
    public var errorDescription: String? {
        if let message, !message.isEmpty { return message }

        switch code {
        case .generalNetworkError:
            if let reasonError {
                return ApiError.networkErrorDescription(for: reasonError)
            } else {
                return "Network request failed."
            }
        case .requestCancelled:
            return "Request was cancelled."
        case .unexpectedResponse:
            return "Unexpected response received from the server."
        case .encodingRequestFailed:
            if let reasonError {
                return "Failed to encode request: \(ApiError.describe(reasonError))"
            } else {
                return "Failed to encode request."
            }
        case .decodingResponseFailed:
            if let reasonError {
                return "Failed to decode response: \(ApiError.describe(reasonError))"
            } else {
                return "Failed to decode response."
            }
        case .responseDeserializationFailed:
            if let reasonError {
                return "Failed to deserialize response: \(ApiError.describe(reasonError))"
            } else {
                return "Failed to deserialize response."
            }
        case .wrongStatus:
            if let status = info?["status"] as? Int {
                return "Server returned HTTP \(status)."
            } else {
                return "Server returned an unexpected HTTP status."
            }
        case .requestMiddlewareFailed:
            let middlewareName = (info?["middlewareType"] as? Any.Type).map(String.init(describing:)) ?? "UnknownMiddleware"
            if let reasonError {
                return "Request middleware \(middlewareName) failed: \(ApiError.describe(reasonError))"
            } else {
                return "Request middleware \(middlewareName) failed."
            }
        case .responseMiddlewareFailed:
            let middlewareName = (info?["middlewareType"] as? Any.Type).map(String.init(describing:)) ?? "UnknownMiddleware"
            if let reasonError {
                return "Response middleware \(middlewareName) failed: \(ApiError.describe(reasonError))"
            } else {
                return "Response middleware \(middlewareName) failed."
            }
        case .urlRequestValidationBodyDataInGETRequest:
            return "GET request cannot contain HTTP body data."
        case .parameterEncodingFailed:
            if let reasonError {
                return "Failed to encode request parameters: \(ApiError.describe(reasonError))"
            } else {
                return "Failed to encode request parameters."
            }
        case .uploadRequestSerializationFailed:
            return "Failed to serialize upload request."
        default:
            if let reasonError {
                return "\(code.rawValue): \(ApiError.describe(reasonError))"
            } else {
                return code.rawValue
            }
        }
    }
}

extension ApiError: CustomNSError {
    public static var errorDomain: String {
        "VpnSDK.ApiError"
    }

    public var errorCode: Int {
        code.rawValue.hashValue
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
        ApiError(
            code: .responseMiddlewareFailed,
            reasonError: error,
            info: ["middlewareType": middlewareType]
        )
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

private extension ApiError {
    static func networkErrorDescription(for error: Error) -> String {
        let nsError = error as NSError

        if nsError.domain == NSURLErrorDomain {
            switch nsError.code {
            case NSURLErrorNotConnectedToInternet:
                return "Network request failed: no Internet connection. (domain: \(nsError.domain), code: \(nsError.code))"
            case NSURLErrorTimedOut:
                return "Network request failed: request timed out. (domain: \(nsError.domain), code: \(nsError.code))"
            case NSURLErrorCannotFindHost:
                return "Network request failed: DNS lookup failed for the backend host. (domain: \(nsError.domain), code: \(nsError.code))"
            case NSURLErrorCannotConnectToHost:
                return "Network request failed: could not connect to the backend host. (domain: \(nsError.domain), code: \(nsError.code))"
            case NSURLErrorNetworkConnectionLost:
                return "Network request failed: network connection was lost. (domain: \(nsError.domain), code: \(nsError.code))"
            case NSURLErrorSecureConnectionFailed,
                 NSURLErrorServerCertificateHasBadDate,
                 NSURLErrorServerCertificateUntrusted,
                 NSURLErrorServerCertificateHasUnknownRoot,
                 NSURLErrorServerCertificateNotYetValid,
                 NSURLErrorClientCertificateRejected,
                 NSURLErrorClientCertificateRequired:
                return "Network request failed: TLS/certificate validation failed. (domain: \(nsError.domain), code: \(nsError.code))"
            default:
                break
            }
        }

        return "Network request failed: \(describe(error))"
    }

    static func describe(_ error: Error) -> String {
        let nsError = error as NSError
        var details = nsError.localizedDescription

        let rawDescription = String(describing: error)
        if rawDescription != details {
            details += " [\(rawDescription)]"
        }

        details += " (domain: \(nsError.domain), code: \(nsError.code))"
        return details
    }
}
