import Foundation

final class VpnApiClientEventHandler {
    private let slug: String
    private var eventHandlingTask: Task<Void, Never>?

    init(slug: String) {
        self.slug = slug
    }

    deinit {
        eventHandlingTask?.cancel()
    }

    func subscribeToEvents(apiClient: ApiClient) {
        eventHandlingTask?.cancel()
        eventHandlingTask = apiClient.subscribeToEvents { [weak self] in
            self?.handle($0)
        }
    }
}

private extension VpnApiClientEventHandler {
    func handle(_ event: ApiClient.Event) {
        switch event {
        case let .requestStarted(requestId, endpoint):
            log("request started: \(requestId) \(endpoint.method.rawValue.uppercased()) \(endpoint.url?.absoluteString ?? endpoint.path ?? "NULL")")

        case let .requestIntercepted(requestId, _, urlRequest):
            let requestLog = logRequest(urlRequest)
            log("request intercepted and sent: \(requestId)\n\(requestLog)\n")

        case let .responseIntercepted(requestId, _, urlResponse, responseData, error):
            let responseLog = logResponse(urlResponse, responseData: responseData, error: error)
            log("response received and intercepted: \(requestId)\n\(responseLog)\n")

        case let .requestFinished(requestId, _, apiResponse):
            if let error = apiResponse.error {
                log("response finished \(requestId) with error: \(error)")
            } else {
                let statusCode = apiResponse.statusCode.map(String.init) ?? "nil"
                log("response finished \(requestId) with status: \(statusCode)")
            }
        }
    }

    func logRequest(_ request: URLRequest) -> String {
        let method = request.httpMethod ?? "UNKNOWN"
        let url = request.url?.absoluteString ?? "UNKNOWN"

        var message = "-> \(method) \(url)\n"

        if let headers = request.allHTTPHeaderFields, !headers.isEmpty {
            message += "-> Headers:\n"
            for header in headers.sorted(by: { $0.key < $1.key }) {
                message += "->   \(header.key): \(maskedHeaderValue(header.value, for: header.key))\n"
            }
        }

        if let data = request.httpBody {
            message += "-> Body:\n"
            if
                let jsonObject = try? JSONSerialization.jsonObject(with: data),
                let maskedJson = maskSensitiveData(in: jsonObject),
                let maskedData = try? JSONSerialization.data(withJSONObject: maskedJson),
                let maskedString = String(data: maskedData, encoding: .utf8)
            {
                message += "->   \(maskedString.truncated(limit: 1024, position: .middle, leader: "\n...\n"))\n"
            } else if let bodyString = String(data: data, encoding: .utf8) {
                message += "->   \(bodyString.truncated(limit: 1024, position: .middle, leader: "\n...\n"))\n"
            }
        }

        message += "-> END \(method)"
        return message
    }

    func logResponse(_ response: HTTPURLResponse?, responseData: ResponseDataType?, error: Error?) -> String {
        let url = response?.url?.absoluteString ?? "UNKNOWN"
        var message = "<- HTTP \(url)\n"

        if let response {
            message += "<- Status: \(response.statusCode)\n"

            if let headers = response.allHeaderFields as? [String: String], !headers.isEmpty {
                message += "<- Headers:\n"
                for header in headers.sorted(by: { $0.key < $1.key }) {
                    message += "<-   \(header.key): \(header.value)\n"
                }
            }
        }

        if let error {
            message += "<- Error: \(error)\n"
        }

        if let responseData {
            switch responseData {
            case let .data(data):
                if let data {
                    message += "<- Body:\n"
                    if
                        let jsonObject = try? JSONSerialization.jsonObject(with: data),
                        let maskedJson = maskSensitiveData(in: jsonObject),
                        let maskedData = try? JSONSerialization.data(withJSONObject: maskedJson),
                        let maskedString = String(data: maskedData, encoding: .utf8)
                    {
                        message += "<-   \(maskedString.truncated(limit: 1024, position: .middle, leader: "\n...\n"))\n"
                    } else if let bodyString = String(data: data, encoding: .utf8) {
                        message += "<-   \(bodyString.truncated(limit: 1024, position: .middle, leader: "\n...\n"))\n"
                    }
                }
            case let .fileUrl(url):
                if let url {
                    message += "<- Downloaded file at local url:\n"
                    message += "<-   \(url.path)\n"
                }
            }
        }

        message += "<- END HTTP"
        return message
    }

    func maskedHeaderValue(_ value: String, for key: String) -> String {
        switch key.lowercased() {
        case "authorization":
            return maskBearerLikeValue(value)
        case "x-device-id":
            return value.truncated(limit: 16, position: .middle, leader: "*****")
        default:
            return value
        }
    }

    func maskBearerLikeValue(_ value: String) -> String {
        var components = value.split(separator: " ").map(String.init)
        if components.count == 2 {
            components[1] = components[1].truncated(limit: 50, position: .middle, leader: "*****")
            return components.joined(separator: " ")
        }
        return value.truncated(limit: 50, position: .middle, leader: "*****")
    }

    func maskSensitiveData(in json: Any) -> Any? {
        switch json {
        case let dict as [String: Any]:
            var maskedDict = [String: Any]()
            for (key, value) in dict {
                let lowercasedKey = key.lowercased()
                if lowercasedKey == "access_token" || lowercasedKey == "refresh_token" || lowercasedKey == "device_id" {
                    maskedDict[key] = (value as? String)?.truncated(limit: 50, position: .middle, leader: "*****") ?? value
                } else {
                    maskedDict[key] = maskSensitiveData(in: value) ?? value
                }
            }
            return maskedDict

        case let array as [Any]:
            return array.map { maskSensitiveData(in: $0) ?? $0 }

        default:
            return json
        }
    }

    func log(_ message: String) {
        print("[VpnSDK][\(slug)] \(message)")
    }
}
