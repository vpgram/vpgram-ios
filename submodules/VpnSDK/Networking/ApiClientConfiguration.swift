import Foundation

public final class ApiClientConfiguration: Sendable {
    public let baseUrl: @Sendable () -> URL
    public let defaultRequestTimeoutInterval: TimeInterval
    public let jsonEncoder: JSONEncoder
    public let jsonDecoder: JSONDecoder
    public let formUrlEncodingBoolEncoding: URLEncoding.BoolEncoding
    public let formUrlEncodingArrayEncoding: URLEncoding.ArrayEncoding
    public let queryStringUrlEncoding: URLEncoding
    public let parametersUrlEncoding: URLEncoding
    public let parametersJsonEncodingOptions: JSONSerialization.WritingOptions
    public let parametersJsonEncoding: JSONEncoding
    
    public init(
        baseUrl: @Sendable @escaping () -> URL,
        defaultRequestTimeoutInterval: TimeInterval = 30,
        jsonEncoder: JSONEncoder = .defaultApiJsonEncoder,
        jsonDecoder: JSONDecoder = .defaultApiJsonDecoder,
        formUrlEncodingBoolEncoding: URLEncoding.BoolEncoding = .literal,
        formUrlEncodingArrayEncoding: URLEncoding.ArrayEncoding = .brackets,
        parametersJsonEncodingOptions: JSONSerialization.WritingOptions = [.sortedKeys]
    ) {
        self.baseUrl = baseUrl
        self.defaultRequestTimeoutInterval = defaultRequestTimeoutInterval
        self.jsonEncoder = jsonEncoder
        self.jsonDecoder = jsonDecoder
        self.formUrlEncodingBoolEncoding = formUrlEncodingBoolEncoding
        self.formUrlEncodingArrayEncoding = formUrlEncodingArrayEncoding
        self.queryStringUrlEncoding = URLEncoding(
            destination: .queryString,
            arrayEncoding: formUrlEncodingArrayEncoding,
            boolEncoding: formUrlEncodingBoolEncoding
        )
        self.parametersUrlEncoding = URLEncoding(
            destination: .methodDependent,
            arrayEncoding: formUrlEncodingArrayEncoding,
            boolEncoding: formUrlEncodingBoolEncoding
        )
        self.parametersJsonEncodingOptions = parametersJsonEncodingOptions
        self.parametersJsonEncoding = JSONEncoding(options: parametersJsonEncodingOptions)
    }
}

public extension JSONEncoder {
    static var defaultApiJsonEncoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

public extension JSONDecoder {
    /// Regular JSONDecoder with snake_case to camelCase keys strategy and iso8601 for dates
    static var defaultApiJsonDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601Fallback
        return decoder
    }
}

private let formatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.calendar = Calendar(identifier: .iso8601)
    return formatter
}()

private let dateDecodingSyncQueue = DispatchQueue(label: "com.DateDecodingStrategy.queue", attributes: .concurrent)

public extension JSONDecoder.DateDecodingStrategy {
    static var iso8601Fallback: JSONDecoder.DateDecodingStrategy {
        return .custom { decoder in
            return try dateDecodingSyncQueue.sync(flags: .barrier) {
                let container = try decoder.singleValueContainer()
                let dateString = try container.decode(String.self)
                
                formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX"
                if let date = formatter.date(from: dateString) {
                    return date
                }
                formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
                if let date = formatter.date(from: dateString) {
                    return date
                }
                formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
                if let date = formatter.date(from: dateString) {
                    return date
                }
                // Example: 2024-01-01T23:59:59.000+00:00
                let isoDateFormatter = ISO8601DateFormatter()
                isoDateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                if let date = isoDateFormatter.date(from: dateString) {
                    return date
                }
                throw ApiError.responseDeserializationFailed(with: .dateDecodingFailed(dateString: dateString))
            }
        }
    }
}
