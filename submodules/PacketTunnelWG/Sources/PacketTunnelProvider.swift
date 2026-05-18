import NetworkExtension
import TunnelKitWireGuardAppExtension

enum WGProviderError: Error {
    case timeLimitExceeded
}

class PacketTunnelProvider: WireGuardTunnelProvider {
    private lazy var timeOutCheckingQueue = DispatchQueue(
        label: "PacketTunnelProvider.timeOutCheckingQueue",
        qos: .utility
    )
    private let timeOutCheckingIntervalSeconds = 1
    private var stopTunnelInitiated = false

    override func startTunnel(options: [String: NSObject]? = nil) async throws {
        stopTunnelInitiated = false
        dataCountInterval = 3
        try await super.startTunnel(options: options)
    }

    // Probaby there is no need to implement this method, cause after stop tunnel the extension process will dead
    override func stopTunnel(with reason: NEProviderStopReason) async {
        stopTunnelInitiated = true
        await super.stopTunnel(with: reason)
        self.stopTask = nil
    }

    var stopTask: Task<Void, Never>?
    private func stop() {
        stopTask = Task {
            self.cancelTunnelWithError(WGProviderError.timeLimitExceeded)
#if os(macOS)
// HACK: This is a filthy hack to work around Apple bug 32073323 (dup'd by us as 47526107).
// Remove it when they finally fix this upstream and the fix has been rolled out to
// sufficient quantities of users.
exit(0)
#endif
        }
    }
}
