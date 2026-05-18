import Foundation

public enum Uploadable: @unchecked Sendable {
    case data(Data)
    case file(URL)
    case stream(InputStream, contentLength: UInt64)
}
