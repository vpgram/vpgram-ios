import Foundation
import TunnelKitManager
import TunnelKitWireGuard

public final class VpnSDK: VpnSDKProtocol {
    public static let shared = VpnSDK()
    public var onVPNStatusChanged: ((_ oldStatus: VPNStatus?, _ newStatus: VPNStatus) -> Void)?
    public var onVPNError: ((Error) -> Void)?

    public private(set) var currentVPNStatus: VPNStatus?
    public private(set) var lastUsedWgClientIP: String?
    public private(set) var lastUsedWgServerIP: String?

    private var buildConfig: VpnSDKBuildConfig
    private var connections: [Connection] = VpnSDK.defaultConnections
    private var selectedConnectionIndex: Int = 0
    private var countryCodeOverride: String?
    private var isSubscribedToVPNStatus = false
    private let vpn = NetworkExtensionVPN()
    private let vpnApi: VPNApiProtocol
    private let statusPolling = Polling<VPNStatus>(
        config: .init(
            interval: 0.25,
            timeout: 20
        )
    )

    public init() {
        self.buildConfig = VpnSDK.defaultBuildConfig
        self.vpnApi = VPNApi()
    }

    deinit {
        unsubscribeFromVPNStatus()
    }
}

// MARK: Public

public extension VpnSDK {
    func setConnections(_ connections: [Connection]) {
        guard !connections.isEmpty else { return }
        self.connections = connections
        self.selectedConnectionIndex = min(self.selectedConnectionIndex, max(0, connections.count - 1))
    }

    func selectConnection(index: Int) {
        guard index >= 0, index < connections.count else { return }
        self.selectedConnectionIndex = index
    }

    func setCountryCodeOverride(_ countryCode: String?) {
        self.countryCodeOverride = countryCode?.uppercased()
    }

    func prepare() async {
        subscribeToVPNStatus()
        await vpn.prepare()
    }

    func installConfiguration() async throws {
        let selectedConnection = getSelectedConnection()
        guard selectedConnection.vpnType == .wg else {
            throw VpnSDKError.unsupportedVPNType
        }

        let providerConfiguration = try await getAnonymousConfiguration(for: selectedConnection)
        try await vpn.install(
            buildConfig.tunnelBundleIdWG,
            configuration: providerConfiguration,
            extra: NetworkExtensionExtra()
        )
        VpnSDKDefaults.isTunnelConfigurationEstablished = true
    }

    func connect() async throws {
        do {
            // Publish .connecting immediately while configuration is being prepared.
            publishStatus(.connecting)

            let selectedConnection = getSelectedConnection()
            guard selectedConnection.vpnType == .wg else {
                throw VpnSDKError.unsupportedVPNType
            }

            let providerConfiguration = try await getAnonymousConfiguration(for: selectedConnection)
            try await vpn.reconnect(
                buildConfig.tunnelBundleIdWG,
                configuration: providerConfiguration,
                extra: NetworkExtensionExtra(),
                after: .seconds(2)
            )
            VpnSDKDefaults.isTunnelConfigurationEstablished = true
        } catch {
            publishStatus(.disconnected)
            print("Error during connection \(error.localizedDescription)")
            throw error
        }
    }

    func connectAndWait() async throws {
        try await connect()
        try await waitForStatus(
            .connected,
            failWhenDisconnectedAfterConnecting: true
        )
    }

    func disconnect() async {
        publishStatus(.disconnecting)
        await vpn.disconnect()
    }

    func disconnectAndWait() async {
        await disconnect()
        do {
            try await waitForStatus(
                .disconnected,
                failWhenDisconnectedAfterConnecting: false
            )
        } catch {
            // Fallback to avoid hanging in disconnecting state if status notifications are delayed.
            publishStatus(.disconnected)
        }
    }
}

// MARK: Private
private extension VpnSDK {
    func publishStatus(_ newStatus: VPNStatus) {
        let oldStatus = currentVPNStatus
        guard oldStatus != newStatus else {
            return
        }
        currentVPNStatus = newStatus
        print("VPN status changed: \(newStatus)")
        onVPNStatusChanged?(oldStatus, newStatus)
    }

    func waitForStatus(
        _ expected: VPNStatus,
        failWhenDisconnectedAfterConnecting: Bool
    ) async throws {
        var sawConnecting = currentVPNStatus == .connecting

        do {
            _ = try await statusPolling.poll(
                action: { [weak self] in
                    self?.currentVPNStatus ?? .disconnected
                },
                isComplete: { status in
                    if status == expected {
                        return true
                    }
                    if status == .connecting {
                        sawConnecting = true
                    }
                    if failWhenDisconnectedAfterConnecting && sawConnecting && status == .disconnected {
                        throw VpnSDKError.connectionFailed
                    }
                    return false
                }
            )
        } catch let error as PollingError {
            switch error {
            case .pollInProgress:
                throw VpnSDKError.statusPollingInProgress
            case .timeout:
                throw VpnSDKError.statusTransitionTimedOut(expected: expected)
            }
        }
    }

    func getAnonymousConfiguration(for connection: Connection) async throws -> NetworkExtensionConfiguration {
        let configuration: NetworkExtensionConfiguration

        let response = await vpnApi.downloadAnonymousAWGKey(
            keyType: connection.keyType,
            countryCode: nil
        )
        switch response.result {
        case .success(let downloadedConfigurationUrl):
            let fileContents = try String(contentsOf: downloadedConfigurationUrl)
            let wgConfig = try WireGuard.Configuration(wgQuickConfig: fileContents)
            lastUsedWgClientIP = wgConfig.addresses.first
            lastUsedWgServerIP = wgConfig.endpointRepresentation
            configuration = WireGuard.ProviderConfiguration(
                buildConfig.vpnDisplayNameInIOSSettings,
                appGroup: buildConfig.appGroup,
                configuration: wgConfig
            )
        case .failure(let error):
            throw error
        }

        return configuration
    }

    func getSelectedConnection() -> Connection {
        guard !connections.isEmpty else {
            return VpnSDK.defaultConnections[0]
        }
        if selectedConnectionIndex >= 0, selectedConnectionIndex < connections.count {
            return connections[selectedConnectionIndex]
        }
        if let wildcardIndex = connections.firstIndex(where: { $0.countryCode == "*" }) {
            return connections[wildcardIndex]
        }
        return connections[0]
    }

    func fileContents(from response: Result<URL, Error>) throws -> String {
        switch response {
        case let .success(url):
            do {
                return try String(contentsOf: url)
            } catch {
                throw VpnSDKError.downloadedConfigUnreadable
            }
        case let .failure(error):
            throw error
        }
    }

    static let defaultConnections: [Connection] = [
        Connection(
            countryCode: "*",
            title: "Telegram",
            configurationUrl: nil,
            vpnType: .wg,
            isApiBasicAuthEnabled: false,
            relativePath: nil,
            anonymousRelativePath: "client-api/v1/download-anonymous-key",
            keyType: nil
        )
    ]

    static let defaultBuildConfig = VpnSDKBuildConfig(
        appGroup: VpnSDKConfig.current.groupBundleId,
        vpnDisplayNameInIOSSettings: VpnSDKConfig.current.vpnDisplayNameInIOSSettings,
        tunnelBundleIdWG: VpnSDKConfig.current.tunnelBundleWGId,
        shouldDebug: VpnSDKConfig.current.shouldDebug
    )
}

// MARK: - VPNStatus Listener
extension VpnSDK {
    public func subscribeToVPNStatus() {
        guard !isSubscribedToVPNStatus else { return }
        isSubscribedToVPNStatus = true

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(VPNStatusDidChange(notification:)),
            name: VPNNotification.didChangeStatus,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(VPNDidFail(notification:)),
            name: VPNNotification.didFail,
            object: nil
        )
    }

    public func unsubscribeFromVPNStatus() {
        guard isSubscribedToVPNStatus else { return }
        isSubscribedToVPNStatus = false

        NotificationCenter.default.removeObserver(
            self,
            name: VPNNotification.didChangeStatus,
            object: nil
        )
        NotificationCenter.default.removeObserver(
            self,
            name: VPNNotification.didFail,
            object: nil
        )
    }

    @objc
    private func VPNStatusDidChange(notification: Notification) {
        let newStatus = VPNStatus.fromTunnelKitVPNStatus(notification.vpnStatus)
        publishStatus(newStatus)
        if
            newStatus == .connected,
            let connectionDate = notification.connectionDate
        {
            print("Connection date: \(connectionDate)")
        }
    }

    @objc
    private func VPNDidFail(notification: Notification) {
        print("VPN status failed: \(notification.vpnError.localizedDescription)")
        onVPNError?(notification.vpnError)
    }
}

fileprivate struct VpnSDKBuildConfig {
    let appGroup: String
    let vpnDisplayNameInIOSSettings: String
    let tunnelBundleIdWG: String
    let shouldDebug: Bool

    init(
        appGroup: String,
        vpnDisplayNameInIOSSettings: String,
        tunnelBundleIdWG: String,
        shouldDebug: Bool = false
    ) {
        self.appGroup = appGroup
        self.vpnDisplayNameInIOSSettings = vpnDisplayNameInIOSSettings
        self.tunnelBundleIdWG = tunnelBundleIdWG
        self.shouldDebug = shouldDebug
    }
}
