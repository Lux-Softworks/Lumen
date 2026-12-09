import QuartzCore
import UIKit
import os

@MainActor
enum DockKeyboardSpring {
    private static let keyboardCurveRawValue = 7
    private static let startupProbeDuration: TimeInterval = 0.5
    private static let probeTravel: CGFloat = 100
    private static let logger = AppLogger.make("dock.keyboard")

    static func measureAtStartup(in host: UIView) -> DockCurve? {
        guard let spring = probeSpring(in: host, duration: startupProbeDuration, curveRawValue: keyboardCurveRawValue)
        else { return nil }

        return curve(from: spring)
    }

    static func measure(from notification: Notification, in host: UIView) -> DockCurve? {
        let userInfo = notification.userInfo
        guard let duration = userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
            duration > 0,
            let curveRawValue = userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int,
            let spring = probeSpring(in: host, duration: duration, curveRawValue: curveRawValue)
        else { return nil }

        return curve(from: spring)
    }

    private static func probeSpring(in host: UIView, duration: TimeInterval, curveRawValue: Int) -> CASpringAnimation? {
        let probe = UIView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        probe.isHidden = true
        host.addSubview(probe)
        defer { probe.removeFromSuperview() }
        let options = UIView.AnimationOptions(rawValue: UInt(curveRawValue) << 16)
        UIView.animate(withDuration: duration, delay: 0, options: options) {
            probe.center.y += probeTravel
        }
        let spring = probe.layer.animation(forKey: "position") as? CASpringAnimation
        probe.layer.removeAllAnimations()

        guard let spring, spring.mass > 0, spring.stiffness > 0, spring.damping >= 0 else {
            logger.info("keyboard spring unavailable for curve \(curveRawValue, privacy: .public)")

            return nil
        }

        return spring
    }

    private static func curve(from spring: CASpringAnimation) -> DockCurve {
        .physicalSpring(
            DockSpring(
                mass: Double(spring.mass),
                stiffness: Double(spring.stiffness),
                damping: Double(spring.damping),
                initialVelocity: Double(spring.initialVelocity),
                duration: Double(spring.settlingDuration)
            ))
    }
}
