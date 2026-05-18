public protocol VpnSDKProtocol: AnyObject {
    var currentVPNStatus: VPNStatus? { get }

    var onVPNStatusChanged: ((_ oldStatus: VPNStatus?, _ newStatus: VPNStatus) -> Void)? { get set }
    var onVPNError: ((Error) -> Void)? { get set }

    func prepare() async
    func installConfiguration() async throws
    func connect() async throws
    func connectAndWait() async throws
    func disconnect() async
    func disconnectAndWait() async

    func subscribeToVPNStatus()
    func unsubscribeFromVPNStatus()
}
