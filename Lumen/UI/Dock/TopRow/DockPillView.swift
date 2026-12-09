import SwiftUI
import UIKit

final class DockPillView: UIView {
    private static let cornerRadius: CGFloat = PillState.height / 2
    private static let strokeWidth: CGFloat = 1
    private static let textStrokeOpacity: CGFloat = 0.15
    private static let tintOpacity: CGFloat = 0.35
    private static let incognitoTintOpacity: CGFloat = 0.25
    private static let ambientFillOpacity: CGFloat = 0.10
    private static let lightAmbientStrokeOpacity: CGFloat = 0.18
    private static let darkAmbientStrokeOpacity: CGFloat = 0.35

    private let blurClip = UIView()
    private let effectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
    private let tintFill = UIView()
    private let effectMask = UIView()
    private let fillView = UIView()
    private let ambientStrokeView = UIView()
    private var palette = ActivePalette.standard
    private var ambientTint: UIColor?
    private var textStrokeColor = UIColor.clear
    private var ambientStrokeColor = UIColor.clear

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        configureBlur()
        configureOutline(fillView)
        configureOutline(ambientStrokeView)
        addSubview(fillView)
        addSubview(ambientStrokeView)
        render()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (pill: DockPillView, _) in
            pill.resolveStrokeColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func layout(openWidth: CGFloat) {
        let openBounds = CGRect(x: 0, y: 0, width: openWidth, height: PillState.height)
        let centre = CGPoint(x: openBounds.midX, y: openBounds.midY)

        for shape in [blurClip, fillView, ambientStrokeView] {
            shape.bounds = openBounds
            shape.center = centre
        }

        effectView.frame = openBounds
        tintFill.frame = openBounds
        effectMask.frame = openBounds
    }

    func apply(palette: ActivePalette) {
        self.palette = palette
        render()
    }

    func apply(ambientTint: UIColor?) {
        self.ambientTint = ambientTint
        render()
    }

    func layerTargets() -> [DockProperty: [DockLayerTarget]] {
        [
            .pillWidth: [
                .boundsWidth(of: blurClip.layer),
                .boundsWidth(of: fillView.layer),
                .boundsWidth(of: ambientStrokeView.layer)
            ],
            .leadingRiderX: [.boundsOriginX(of: blurClip.layer)],
            .pillMaskAlpha: [
                .opacity(of: effectMask.layer),
                .opacity(of: fillView.layer),
                .opacity(of: ambientStrokeView.layer)
            ]
        ]
    }

    private func configureBlur() {
        blurClip.backgroundColor = .clear
        blurClip.layer.cornerRadius = Self.cornerRadius
        blurClip.layer.cornerCurve = .circular
        blurClip.layer.masksToBounds = true
        effectMask.backgroundColor = .black
        effectView.contentView.addSubview(tintFill)
        effectView.mask = effectMask
        blurClip.addSubview(effectView)
        addSubview(blurClip)
    }

    private func configureOutline(_ outline: UIView) {
        outline.backgroundColor = .clear
        outline.layer.cornerRadius = Self.cornerRadius
        outline.layer.cornerCurve = .circular
        outline.layer.borderWidth = Self.strokeWidth
    }

    private func render() {
        let isIncognito = palette.isIncognito
        effectView.effect = UIBlurEffect(style: isIncognito ? .systemThinMaterialDark : .systemThinMaterial)
        effectView.overrideUserInterfaceStyle = isIncognito ? .dark : .unspecified
        tintFill.backgroundColor = UIColor(palette.uiElement)
            .withAlphaComponent(isIncognito ? Self.incognitoTintOpacity : Self.tintOpacity)
        fillView.backgroundColor = ambientTint?.withAlphaComponent(Self.ambientFillOpacity) ?? .clear
        textStrokeColor = UIColor(palette.text).withAlphaComponent(Self.textStrokeOpacity)
        ambientStrokeColor = Self.ambientStrokeColor(tint: ambientTint, isIncognito: isIncognito)
        resolveStrokeColors()
    }

    private func resolveStrokeColors() {
        fillView.layer.borderColor = textStrokeColor.resolvedColor(with: traitCollection).cgColor
        ambientStrokeView.layer.borderColor = ambientStrokeColor.resolvedColor(with: traitCollection).cgColor
    }

    private static func ambientStrokeColor(tint: UIColor?, isIncognito: Bool) -> UIColor {
        guard let tint, !isIncognito else { return .clear }

        let opacity = ContrastForeground.isLight(tint) ? lightAmbientStrokeOpacity : darkAmbientStrokeOpacity

        return tint.withAlphaComponent(opacity)
    }
}
