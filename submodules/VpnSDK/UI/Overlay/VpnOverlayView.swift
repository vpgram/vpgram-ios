import UIKit

protocol VpnOverlayViewDelegate: AnyObject {
    func view(_ view: VpnOverlayView, didTap: Void)
}

final class VpnOverlayView: UIView, UIGestureRecognizerDelegate {
    weak var delegate: VpnOverlayViewDelegate?

    private let label: UILabel = {
        let label = UILabel()
        label.text = "VPN"
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = UIColor.white.withAlphaComponent(0.5)
        label.textAlignment = .center
        return label
    }()

    private let toggleSwitch: UISwitch = {
        let control = UISwitch()
        control.onTintColor = UIColor.systemGreen.withAlphaComponent(0.9)
        control.tintColor = UIColor.white.withAlphaComponent(0.5)
        control.thumbTintColor = .white
        control.backgroundColor = UIColor.white.withAlphaComponent(0.18)
        control.layer.cornerRadius = 16
        control.layer.cornerCurve = .continuous
        control.clipsToBounds = true
        return control
    }()

    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = .white
        indicator.hidesWhenStopped = true
        return indicator
    }()

    private let dragger: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.white.withAlphaComponent(0.4)
        view.layer.cornerRadius = 2
        return view
    }()

    private var panGesture: UIPanGestureRecognizer!
    private var overlayTapGesture: UITapGestureRecognizer!
    private var isCollapsed = false
    private(set) var currentStatus: VPNStatus = .disconnected

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUI()
        updateToggleAppearance()
    }

    convenience init() {
        self.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        updatePositionForContainer()
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        if super.point(inside: point, with: event) { return true }

        guard isCollapsed else { return false }

        let extendedTapBounds = CGRect(
            x: -Constants.collapsedAdditionalTapWidth,
            y: 0,
            width: bounds.width + Constants.collapsedAdditionalTapWidth,
            height: bounds.height
        )
        return extendedTapBounds.contains(point)
    }

    @objc private func handleSwitchToggle() {
        delegate?.view(self, didTap: ())
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let superview else { return }

        let translation = gesture.translation(in: superview)
        var updatedFrame = frame
        updatedFrame.origin.y += translation.y
        updatedFrame.origin.y = clampedY(updatedFrame.origin.y, in: superview.bounds.height, viewHeight: updatedFrame.height)
        frame = updatedFrame

        gesture.setTranslation(.zero, in: superview)
    }

    @objc private func handleTap() {
        if isCollapsed {
            expand()
        } else {
            collapse()
        }
    }

    func setStatus(_ newStatus: VPNStatus) {
        guard currentStatus != newStatus else { return }
        currentStatus = newStatus
        updateToggleAppearance()
    }

    func updatePositionForContainer(animated: Bool = false) {
        guard let superview else { return }

        var updatedFrame = self.frame
        updatedFrame.size = CGSize(width: Constants.expandedWidth, height: Constants.expandedHeight)
        updatedFrame.origin.x = superview.bounds.width - (isCollapsed ? Constants.collapsedVisibleWidth : Constants.expandedWidth)
        updatedFrame.origin.y = clampedY(updatedFrame.origin.y, in: superview.bounds.height, viewHeight: updatedFrame.height)

        let updates = {
            self.frame = updatedFrame
        }

        if animated {
            UIView.animate(withDuration: Constants.animationDuration, animations: updates)
        } else {
            updates()
        }
    }

    func show() {
        isHidden = false
    }

    func hide() {
        isHidden = true
    }
}

extension VpnOverlayView {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gestureRecognizer === overlayTapGesture else {
            return true
        }

        var currentView: UIView? = touch.view
        while let view = currentView {
            if view is UIControl {
                return false
            }
            currentView = view.superview
        }

        return true
    }
}

// MARK: Private

private extension VpnOverlayView {
    enum Constants {
        static let expandedWidth: CGFloat = 118
        static let expandedHeight: CGFloat = 72
        static let collapsedVisibleWidth: CGFloat = 20
        static let collapsedTapWidth: CGFloat = 48
        static let collapsedAdditionalTapWidth: CGFloat = collapsedTapWidth - collapsedVisibleWidth
        static let cornerRadius: CGFloat = 16
        static let toggleCornerRadius: CGFloat = 20
        static let minYInset: CGFloat = 40
        static let maxYInset: CGFloat = 40
        static let animationDuration: TimeInterval = 0.25

        enum C {
            static let draggerLeadingInset: CGFloat = 4
            static let draggerWidth: CGFloat = 4
            static let draggerHeight: CGFloat = 32
            static let labelTopInset: CGFloat = 10
            static let controlBottomInset: CGFloat = 12
        }
    }

    func configureUI() {
        backgroundColor = UIColor.black.withAlphaComponent(0.75)
        clipsToBounds = true
        layer.cornerRadius = Constants.cornerRadius
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]

        addSubview(label)
        addSubview(toggleSwitch)
        addSubview(activityIndicator)
        addSubview(dragger)

        label.translatesAutoresizingMaskIntoConstraints = false
        toggleSwitch.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        dragger.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            dragger.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Constants.C.draggerLeadingInset),
            dragger.centerYAnchor.constraint(equalTo: centerYAnchor),
            dragger.widthAnchor.constraint(equalToConstant: Constants.C.draggerWidth),
            dragger.heightAnchor.constraint(equalToConstant: Constants.C.draggerHeight),

            label.topAnchor.constraint(equalTo: topAnchor, constant: Constants.C.labelTopInset),
            label.centerXAnchor.constraint(equalTo: centerXAnchor),

            toggleSwitch.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Constants.C.controlBottomInset),
            toggleSwitch.centerXAnchor.constraint(equalTo: centerXAnchor),

            activityIndicator.centerXAnchor.constraint(equalTo: toggleSwitch.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: toggleSwitch.centerYAnchor)
        ])

        toggleSwitch.addTarget(self, action: #selector(handleSwitchToggle), for: .valueChanged)

        panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan))
        panGesture.cancelsTouchesInView = false
        addGestureRecognizer(panGesture)

        overlayTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        overlayTapGesture.delegate = self
        overlayTapGesture.cancelsTouchesInView = false
        addGestureRecognizer(overlayTapGesture)
    }

    func updateToggleAppearance() {
        switch currentStatus {
        case .disconnected:
            toggleSwitch.isEnabled = true
            toggleSwitch.isOn = false
            toggleSwitch.isHidden = false
            activityIndicator.stopAnimating()
        case .connected:
            toggleSwitch.isEnabled = true
            toggleSwitch.isOn = true
            toggleSwitch.isHidden = false
            activityIndicator.stopAnimating()
        case .connecting, .disconnecting:
            toggleSwitch.isEnabled = false
            toggleSwitch.isHidden = true
            activityIndicator.startAnimating()
        }
    }

    func collapse(animated: Bool = true) {
        isCollapsed = true
        guard superview != nil else { return }
        updatePositionForContainer(animated: animated)
    }

    func expand(animated: Bool = true) {
        isCollapsed = false
        guard superview != nil else { return }
        updatePositionForContainer(animated: animated)
    }

    func clampedY(_ y: CGFloat, in containerHeight: CGFloat, viewHeight: CGFloat) -> CGFloat {
        let minY = Constants.minYInset
        let maxY = max(minY, containerHeight - viewHeight - Constants.maxYInset)
        return max(minY, min(y, maxY))
    }

}
