import SwiftUI
import UIKit

struct HomeStar: UIViewRepresentable {
    let pointSize: CGFloat
    let topColor: Color
    let bottomColor: Color
    let reduceMotion: Bool

    func makeUIView(context: Context) -> HomeStarView {
        HomeStarView(reduceMotion: reduceMotion)
    }

    func updateUIView(_ view: HomeStarView, context: Context) {
        view.show(
            pointSize: pointSize,
            topColor: topColor.resolve(in: context.environment).cgColor,
            bottomColor: bottomColor.resolve(in: context.environment).cgColor
        )
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: HomeStarView, context: Context) -> CGSize? {
        uiView.starSize
    }
}

final class HomeStarView: UIView, SettlingStar {
    private static let symbolName = "sparkle"
    private static let rotationKeyPath = "transform.rotation.z"
    private static let spinKey = "spin"
    private static let settleKey = "settle"
    private static let fadeInKey = "fadeIn"
    private static let fadeInSeconds = 0.5
    private static let glowOpacity: Float = 0.4
    private static let glowRadius: CGFloat = 24

    private let reduceMotion: Bool
    private let intro: LaunchIntro
    private let starGroup = CALayer()
    private let glowLayer = CALayer()
    private let gradientLayer = CAGradientLayer()
    private let shapeLayer = CALayer()
    private var shownPointSize: CGFloat?
    private var shownTopColor: CGColor?
    private var spinBeganAt: CFTimeInterval?

    private(set) var starSize: CGSize = .zero

    init(reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        self.intro = LaunchIntro.shared
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        glowLayer.shadowOpacity = Self.glowOpacity
        glowLayer.shadowRadius = Self.glowRadius
        glowLayer.shadowOffset = .zero
        glowLayer.shouldRasterize = true
        gradientLayer.mask = shapeLayer
        starGroup.addSublayer(glowLayer)
        starGroup.addSublayer(gradientLayer)
        layer.addSublayer(starGroup)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HomeStarView is built in code")
    }

    func show(pointSize: CGFloat, topColor: CGColor, bottomColor: CGColor) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradientLayer.colors = [topColor, bottomColor]

        if pointSize != shownPointSize || topColor != shownTopColor {
            redrawShape(pointSize: pointSize, glowColor: topColor)
            shownPointSize = pointSize
            shownTopColor = topColor
        }

        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        for starLayer in [starGroup, glowLayer, gradientLayer] {
            starLayer.bounds = CGRect(origin: .zero, size: starSize)
        }

        starGroup.position = center
        glowLayer.position = CGPoint(x: starSize.width / 2, y: starSize.height / 2)
        gradientLayer.position = glowLayer.position
        shapeLayer.bounds = gradientLayer.bounds
        shapeLayer.position = glowLayer.position
        CATransaction.commit()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()

        guard let window else { return }

        glowLayer.rasterizationScale = window.screen.scale

        guard intro.wantsStar else { return }

        intro.register(star: self)

        guard !reduceMotion else { return }

        beginSpinning()
    }

    func settle(then completion: @escaping @MainActor () -> Void) {
        guard let spinBeganAt else {
            completion()

            return
        }

        let now = CACurrentMediaTime()
        let startAngle = StarSpin.angle(afterSpinning: now - spinBeganAt)
        let settle = StarSpin.settle(fromAngle: startAngle)
        let firstPoint = StarSpin.settleCurveFirstControlPoint
        let secondPoint = StarSpin.settleCurveSecondControlPoint
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock {
            MainActor.assumeIsolated { completion() }
        }

        for turningLayer in [glowLayer, shapeLayer] {
            turningLayer.removeAnimation(forKey: Self.spinKey)
            turningLayer.setValue(settle.targetAngle, forKeyPath: Self.rotationKeyPath)
            let animation = CABasicAnimation(keyPath: Self.rotationKeyPath)
            animation.fromValue = startAngle
            animation.toValue = settle.targetAngle
            animation.duration = settle.duration
            animation.beginTime = turningLayer.convertTime(now, from: nil)

            animation.timingFunction = CAMediaTimingFunction(
                controlPoints: Float(firstPoint.x), Float(firstPoint.y), Float(secondPoint.x), Float(secondPoint.y)
            )

            turningLayer.add(animation, forKey: Self.settleKey)
        }

        CATransaction.commit()
        self.spinBeganAt = nil
    }

    private func beginSpinning() {
        let now = CACurrentMediaTime()
        spinBeganAt = now

        for turningLayer in [glowLayer, shapeLayer] {
            let spin = CABasicAnimation(keyPath: Self.rotationKeyPath)
            spin.fromValue = 0
            spin.toValue = 2 * Double.pi
            spin.duration = StarSpin.secondsPerTurn
            spin.repeatCount = .infinity
            spin.beginTime = turningLayer.convertTime(now, from: nil)
            turningLayer.add(spin, forKey: Self.spinKey)
        }

        let fadeIn = CABasicAnimation(keyPath: "opacity")
        fadeIn.fromValue = 0
        fadeIn.toValue = 1
        fadeIn.duration = Self.fadeInSeconds
        fadeIn.timingFunction = CAMediaTimingFunction(name: .easeOut)
        starGroup.add(fadeIn, forKey: Self.fadeInKey)
    }

    private func redrawShape(pointSize: CGFloat, glowColor: CGColor) {
        let configuration = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        guard let symbol = UIImage(systemName: Self.symbolName, withConfiguration: configuration) else { return }

        starSize = symbol.size
        shapeLayer.contents = Self.render(symbol, in: .black)
        glowLayer.contents = Self.render(symbol, in: UIColor(cgColor: glowColor))
        glowLayer.shadowColor = glowColor
        setNeedsLayout()
    }

    private static func render(_ symbol: UIImage, in color: UIColor) -> CGImage? {
        UIGraphicsImageRenderer(size: symbol.size).image { _ in
            symbol.withTintColor(color, renderingMode: .alwaysOriginal).draw(at: .zero)
        }.cgImage
    }
}
