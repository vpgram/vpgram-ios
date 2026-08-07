import UIKit

public final class VpnOverlay {
    public static let shared = VpnOverlay()

    private let vpnSDK: VpnSDKProtocol = VpnSDK.shared

    private var window: UIWindow?
    private var actionTask: Task<Void, Never>?
    private var didBindVPNCallbacks = false
    private var orientationObserver: NSObjectProtocol?

    private weak var overlayView: VpnOverlayView?
    private weak var onboardingView: VpnOnboardingView?

    public init() {}
}

// MARK: VpnOverlayViewDelegate
extension VpnOverlay: VpnOverlayViewDelegate {
    func view(_ view: VpnOverlayView, didTap: Void) {
        handleToggleTap()
    }
}

// MARK: Public
public extension VpnOverlay {
    func show() {
        ensureOverlayWindow()
        overlayView?.show()
    }

    func hide() {
        overlayView?.hide()
    }

    func ensureVPNEnabled(autoConnectIfNeeded: Bool = false) {
        ensureOverlayWindow()
        if onboardingView == nil {
            overlayView?.show()
        } else {
            overlayView?.hide()
        }

        bindVPNCallbacksIfNeeded()
        refreshStateFromVPNStatus()

        guard autoConnectIfNeeded else { return }
        guard actionTask == nil else { return }

        let status = vpnSDK.currentVPNStatus ?? .disconnected
        guard status == .disconnected else { return }

        overlayView?.setStatus(.connecting)
        startConnectTask()
    }

    func showOnboardingIfNeeded() {
        guard shouldShowOnboarding else {
            return
        }

        ensureOverlayWindow()
        overlayView?.hide()

        guard onboardingView == nil else {
            return
        }

        guard let rootView = window?.rootViewController?.view else {
            return
        }

        let view = VpnOnboardingView(frame: rootView.bounds)
        view.translatesAutoresizingMaskIntoConstraints = false
        view.alpha = 0
        view.onDismissTap = { [weak self, weak view] in
            guard let self else { return }
            VpnSDKDefaults.isVpGramOnboardingHasShown = true
            view?.removeFromSuperview()
            self.onboardingView = nil
            self.show()
            self.refreshStateFromVPNStatus()
        }

        rootView.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
            view.topAnchor.constraint(equalTo: rootView.topAnchor),
            view.bottomAnchor.constraint(equalTo: rootView.bottomAnchor)
        ])

        onboardingView = view
        UIView.animate(withDuration: 0.2) {
            view.alpha = 1
        }
    }

    func setOnboardingHighlightedFeature(index: Int?) {
        onboardingView?.setHighlightedFeature(index: index)
    }
}

// MARK: Ptivate
private extension VpnOverlay {
    enum Constants {
        static let windowLevelIncrement: CGFloat = 1
        static let overlayWidth: CGFloat = 118
        static let overlayHeight: CGFloat = 72
        static let overlayTopInset: CGFloat = 200
        static let minimumLoadingDuration: TimeInterval = 2.0
    }

    var shouldShowOnboarding: Bool { return !VpnSDKDefaults.isVpGramOnboardingHasShown }

    func ensureOverlayWindow() {
        guard window == nil else { return }

        let window = makeWindow()
        let overlayView = VpnOverlayView()
        let rootViewController = makeRootViewController(with: overlayView)

        overlayView.delegate = self
        overlayView.hide()

        window.rootViewController = rootViewController
        window.isHidden = false

        self.window = window
        self.overlayView = overlayView

        bindVPNCallbacksIfNeeded()
        bindLayoutObserverIfNeeded()
        refreshStateFromVPNStatus()
    }

    func handleToggleTap() {
        guard let overlayView, actionTask == nil else { return }

        switch overlayView.currentStatus {
        case .connecting, .disconnecting:
            return
        case .disconnected:
            overlayView.setStatus(.connecting)
            startConnectTask()
        case .connected:
            overlayView.setStatus(.disconnecting)
            startDisconnectTask()
        }
    }

    func bindVPNCallbacksIfNeeded() {
        guard !didBindVPNCallbacks else { return }
        didBindVPNCallbacks = true

        vpnSDK.onVPNStatusChanged = { [weak self] _, newStatus in
            DispatchQueue.main.async {
                guard let self else { return }
                guard self.actionTask == nil else { return }
                self.overlayView?.setStatus(newStatus)
            }
        }

        vpnSDK.onVPNError = { _ in }
        vpnSDK.subscribeToVPNStatus()
    }

    func bindLayoutObserverIfNeeded() {
        guard orientationObserver == nil else { return }
        orientationObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.overlayView?.updatePositionForContainer()
        }
    }

    func refreshStateFromVPNStatus() {
        let status = vpnSDK.currentVPNStatus ?? .disconnected
        DispatchQueue.main.async { [weak self] in
            self?.overlayView?.setStatus(status)
        }
    }

    func makeWindow() -> UIWindow {
        let window = VpnWindow(frame: UIScreen.main.bounds)
        window.windowLevel = .alert + Constants.windowLevelIncrement
        window.backgroundColor = .clear
        return window
    }

    func makeRootViewController(with overlayView: VpnOverlayView) -> UIViewController {
        let viewController = UIViewController()
        viewController.view.backgroundColor = .clear
        viewController.view.addSubview(overlayView)
        overlayView.autoresizingMask = [.flexibleLeftMargin]

        overlayView.frame = CGRect(
            x: UIScreen.main.bounds.width - Constants.overlayWidth,
            y: Constants.overlayTopInset,
            width: Constants.overlayWidth,
            height: Constants.overlayHeight
        )
        overlayView.updatePositionForContainer()

        return viewController
    }

    func startConnectTask() {
        actionTask = Task { [weak self] in
            guard let self else { return }
            let startedAt = Date()

            do {
                await vpnSDK.prepare()
                try await vpnSDK.connectAndWait()
                await ensureMinimumLoadingDuration(from: startedAt)
                refreshStateFromVPNStatus()
            } catch {
                await ensureMinimumLoadingDuration(from: startedAt)
                await MainActor.run {
                    self.overlayView?.setStatus(.disconnected)
                }
            }

            self.actionTask = nil
        }
    }

    func startDisconnectTask() {
        actionTask = Task { [weak self] in
            guard let self else { return }
            let startedAt = Date()
            await vpnSDK.disconnectAndWait()
            await ensureMinimumLoadingDuration(from: startedAt)
            refreshStateFromVPNStatus()
            self.actionTask = nil
        }
    }

    func ensureMinimumLoadingDuration(from startDate: Date) async {
        let elapsed = Date().timeIntervalSince(startDate)
        let remaining = Constants.minimumLoadingDuration - elapsed
        guard remaining > 0 else {
            return
        }
        try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
    }
}
