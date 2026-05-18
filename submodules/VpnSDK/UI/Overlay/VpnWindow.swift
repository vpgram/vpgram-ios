import UIKit

final class VpnWindow: UIWindow {
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard let rootView = rootViewController?.view else { return false }
        return containsInteractiveSubview(in: rootView, windowPoint: point, event: event)
    }

    private func containsInteractiveSubview(in view: UIView, windowPoint: CGPoint, event: UIEvent?) -> Bool {
        for subview in view.subviews.reversed() {
            guard isSubviewInteractive(subview) else { continue }

            let pointInSubview = subview.convert(windowPoint, from: self)
            guard subview.point(inside: pointInSubview, with: event) else { continue }

            if containsInteractiveSubview(in: subview, windowPoint: windowPoint, event: event) {
                return true
            }
            return true
        }
        return false
    }

    private func isSubviewInteractive(_ subview: UIView) -> Bool {
        !subview.isHidden && subview.alpha > 0 && subview.isUserInteractionEnabled
    }
}
