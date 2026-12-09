import SwiftUI
import UIKit

final class DockSurfaceView: UIView {
    private static let strokeWidth: CGFloat = 0.5
    private static let strokeOpacity: CGFloat = 0.15
    private static let incognitoTintOpacity: CGFloat = 0.85
    private static let darkTintOpacity: CGFloat = 0.28
    private static let lightTintOpacity: CGFloat = 0.22

    let effectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
    let maskContainer = UIView()
    let strokeView = UIView()
    private let opacityFill = UIView()
    private let strokeOpacityContainer = UIView()
    private let tintFill = UIView()
    private var strokeColor = UIColor.clear

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        configureEffectView()
        configureMask()
        configureStroke()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (surface: DockSurfaceView, _) in
            surface.resolveStrokeColor()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        effectView.frame = bounds
        tintFill.frame = effectView.contentView.bounds
        maskContainer.frame = effectView.bounds
        opacityFill.frame = maskContainer.bounds
        strokeOpacityContainer.frame = bounds
        strokeView.frame = strokeOpacityContainer.bounds
    }

    func apply(palette: ActivePalette) {
        effectView.effect = UIBlurEffect(style: palette.isIncognito ? .systemThinMaterialDark : .systemThinMaterial)
        effectView.overrideUserInterfaceStyle = palette.isIncognito ? .dark : .unspecified
        tintFill.backgroundColor = Self.tintColor(palette: palette)
        strokeColor = UIColor(palette.text).withAlphaComponent(Self.strokeOpacity)
        resolveStrokeColor()
    }

    func apply(surfaceOpacity: Double) {
        opacityFill.alpha = CGFloat(surfaceOpacity)
        strokeOpacityContainer.alpha = CGFloat(surfaceOpacity)
    }

    private func configureEffectView() {
        effectView.clipsToBounds = true
        effectView.layer.cornerCurve = .circular
        effectView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        effectView.contentView.addSubview(tintFill)
        addSubview(effectView)
    }

    private func configureMask() {
        opacityFill.backgroundColor = .black
        maskContainer.backgroundColor = .clear
        maskContainer.addSubview(opacityFill)
        effectView.mask = maskContainer
    }

    private func configureStroke() {
        strokeOpacityContainer.backgroundColor = .clear
        strokeView.backgroundColor = .clear
        strokeView.layer.borderWidth = Self.strokeWidth
        strokeView.layer.cornerCurve = .circular
        strokeView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        strokeOpacityContainer.addSubview(strokeView)
        addSubview(strokeOpacityContainer)
    }

    private func resolveStrokeColor() {
        strokeView.layer.borderColor = strokeColor.resolvedColor(with: effectView.traitCollection).cgColor
    }

    private static func tintColor(palette: ActivePalette) -> UIColor {
        if palette.isIncognito {
            return UIColor(palette.background).withAlphaComponent(incognitoTintOpacity)
        }

        return UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.black.withAlphaComponent(darkTintOpacity)
                : UIColor.white.withAlphaComponent(lightTintOpacity)
        }
    }
}
