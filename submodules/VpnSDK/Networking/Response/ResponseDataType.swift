import Foundation

public enum ResponseDataType: Sendable {
    case data(Data?)
    case fileUrl(URL?)
}
