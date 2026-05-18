import Foundation

public final class VPNApi: VPNApiProtocol {
    private let apiClient: ApiClient = VpnSDKDependencies.shared.vpGramApiClient

    public init() {}

    public func downloadAnonymousAWGKey(
        keyType: String?,
        countryCode: String?
    ) async -> DownloadApiResponse {
        await apiClient.download(
            endpoint: .downloadAnonymousAWGKey(
                keyType: keyType,
                countryCode: countryCode
            )
        )
    }
}
