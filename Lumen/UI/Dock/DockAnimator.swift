import QuartzCore
import UIKit

struct DockLayerTarget {
    let layer: CALayer
    let keyPath: String
    let apply: (CALayer, Double) -> Void

    static func opacity(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "opacity") { layer, value in
            layer.opacity = Float(value)
        }
    }

    static func translationY(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "transform.translation.y") { layer, value in
            layer.setValue(value, forKeyPath: "transform.translation.y")
        }
    }

    static func translationX(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "transform.translation.x") { layer, value in
            layer.setValue(value, forKeyPath: "transform.translation.x")
        }
    }

    static func boundsWidth(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "bounds.size.width") { layer, value in
            layer.bounds.size.width = CGFloat(value)
        }
    }

    static func boundsOriginX(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "bounds.origin.x") { layer, value in
            layer.bounds.origin.x = CGFloat(value)
        }
    }

    static func cornerRadius(of layer: CALayer) -> DockLayerTarget {
        DockLayerTarget(layer: layer, keyPath: "cornerRadius") { layer, value in
            layer.cornerRadius = CGFloat(value)
        }
    }
}

final class DockAnimator {
    private(set) var origin: Double = 0
    private(set) var sequence: DockSequence?
    private(set) var restingFrame: DockFrame?
    private var geometry: DockGeometry?
    private var targets: [DockProperty: [DockLayerTarget]] = [:]
    private let currentTime: () -> Double

    init(currentTime: @escaping () -> Double = { CACurrentMediaTime() }) {
        self.currentTime = currentTime
    }

    var elapsed: Double {
        currentTime() - origin
    }

    var isRunning: Bool {
        guard let sequence else { return false }

        return elapsed < sequence.duration
    }

    var currentFrame: DockFrame? {
        if let sequence {
            return sequence.frame(at: elapsed)
        }

        return restingFrame
    }

    func commit(
        _ sequence: DockSequence,
        elapsedOffset: Double,
        timeBase: DockTimeBase,
        geometry: DockGeometry,
        targets: [DockProperty: [DockLayerTarget]]
    ) {
        let capturedOrigin = currentTime() - elapsedOffset
        let keyframes = DockMotion.keyframes(sequence: sequence, geometry: geometry, from: elapsedOffset)
        let finalAppearance = DockAppearance.make(frame: sequence.finalFrame, geometry: geometry)
        let previousTargets = self.targets
        origin = timeBase.origin(capturedAt: capturedOrigin)
        self.sequence = sequence
        self.geometry = geometry
        self.targets = targets
        restingFrame = nil
        DockSignposts.sequenceStarted(finalState: sequence.finalState)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        Self.removeAnimations(from: previousTargets)
        Self.removeAnimations(from: targets)
        Self.apply(finalAppearance, to: targets)

        for (property, propertyKeyframes) in keyframes {
            for target in targets[property, default: []] {
                let animation = makeAnimation(propertyKeyframes, for: target)
                target.layer.add(animation, forKey: Self.animationKey(for: property))
            }
        }

        CATransaction.commit()
    }

    func present(_ frame: DockFrame, geometry: DockGeometry, targets: [DockProperty: [DockLayerTarget]]) {
        let appearance = DockAppearance.make(frame: frame, geometry: geometry)
        let previousTargets = self.targets
        sequence = nil
        restingFrame = frame
        self.geometry = geometry
        self.targets = targets

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        Self.removeAnimations(from: previousTargets)
        Self.removeAnimations(from: targets)
        Self.apply(appearance, to: targets)
        CATransaction.commit()
    }

    func settle(_ properties: [DockProperty], to frame: DockFrame) {
        guard let geometry else { return }

        let appearance = DockAppearance.make(frame: frame, geometry: geometry)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        for property in properties {
            for target in targets[property, default: []] {
                target.layer.removeAnimation(forKey: Self.animationKey(for: property))
                target.apply(target.layer, appearance[property])
            }
        }

        CATransaction.commit()
    }

    private func makeAnimation(_ keyframes: DockKeyframes, for target: DockLayerTarget) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: target.keyPath)

        animation.isAdditive = true
        animation.calculationMode = .linear
        animation.values = keyframes.offsets.map { NSNumber(value: $0) }
        animation.keyTimes = keyframes.keyTimes.map { NSNumber(value: $0) }
        animation.duration = keyframes.duration
        animation.beginTime = target.layer.convertTime(origin + keyframes.begin, from: nil)
        animation.fillMode = .backwards

        return animation
    }

    private static func apply(_ appearance: DockAppearance, to targets: [DockProperty: [DockLayerTarget]]) {
        for (property, propertyTargets) in targets {
            for target in propertyTargets {
                target.apply(target.layer, appearance[property])
            }
        }
    }

    private static func removeAnimations(from targets: [DockProperty: [DockLayerTarget]]) {
        for (property, propertyTargets) in targets {
            for target in propertyTargets {
                target.layer.removeAnimation(forKey: animationKey(for: property))
            }
        }
    }

    private static func animationKey(for property: DockProperty) -> String {
        "dock.\(property)"
    }
}
