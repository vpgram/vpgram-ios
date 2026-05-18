import Foundation

public protocol VPNApiProtocol {
    func downloadAnonymousAWGKey(
        keyType: String?,
        countryCode: String?
    ) async -> DownloadApiResponse
}
