import Foundation

public enum ApiResponseDeserializationError: Error {
    case inputDataNil
    case inputDataNilOrZeroLength
    case jsonDeserializationFailed(error: Error)
    case jsonUnexpectedCastedObject
    case stringDeserializationFailed(encoding: String.Encoding)
    case codableDeserializationFailed(error: Error)
    case dateDecodingFailed(dateString: String)
}
