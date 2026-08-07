import Foundation

final class VpnSDKDependencies {
    public static let shared = VpnSDKDependencies()

    public let keychainProvider: KeychainProvider
    public let deviceIdProvider: DeviceIdProvider
    public let vpGramApiClient: ApiClient
    private let vpnApiEventHandler: VpnApiClientEventHandler?

    init() {
        let keychainProvider = KeychainProvider()
        self.keychainProvider = keychainProvider

        let deviceProvider = DeviceIdProvider(keychainProvider: keychainProvider)
        self.deviceIdProvider = deviceProvider

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 240
        let urlSession = URLSession(configuration: configuration)
        let sdkConfig = VpnSDKConfig.current

        let apiClientConfiguration = ApiClientConfiguration(
            baseUrl: { URL(string: sdkConfig.apiBaseUrl)! },
            jsonDecoder: .defaultApiJsonDecoder
        )

        self.vpGramApiClient = ApiClient(
            transport: URLSessionTransport(urlSession: urlSession),
            configuration: apiClientConfiguration,
            requestMiddlewares: [
                GlobalParamsRequestMiddleware(
                    userAgent: { "vpGram-ios/\(Bundle.main.versionNumber)" },
                    deviceId: { deviceProvider.getDeviceId() }
                )
            ],
            responseMiddlewares: []
        )

#if DEBUG
        let eventHandler = VpnApiClientEventHandler(slug: "vpGramApiClient")
        eventHandler.subscribeToEvents(apiClient: vpGramApiClient)
        self.vpnApiEventHandler = eventHandler
#else
        self.vpnApiEventHandler = nil
#endif
    }
}
