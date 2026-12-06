import SwiftUI
import UIKit

final class DockTrailingCluster: UIView {
    private static let buttonSide = CGFloat(DockTopRowLayout.trailingButtonWidth)
    private static let reloadGlyphBaseSide: CGFloat = 18
    private static let reloadOpacity: CGFloat = 0.8
    private static let clearOpacity: CGFloat = 0.6
    private static let incognitoLabelSpacing = CGFloat(DockTopRowLayout.incognitoLabelSpacing)
    private static let idleToggleOpacity: CGFloat = 0.6
    private static let activeToggleOpacity: CGFloat = 0.95
    private static let swappedOutEyesScale: CGFloat = 0.85
    private static let spinStiffness: CGFloat = 100
    private static let spinDamping: CGFloat = 10

    var onReload: () -> Void = {}
    var onClear: () -> Void = {}
    var onIncognito: () -> Void = {}
    private(set) var isIncognitoActive = false

    private let reloadButton = DockGlyphButton(accessibilityLabel: "Reload page")
    private let reloadGlyph = UIImageView()
    private let clearButton = DockGlyphButton(accessibilityLabel: "Clear search")
    private let clearGlyph = UIImageView()
    private let incognitoToggle = DockGlyphButton(accessibilityLabel: "Open incognito tab")
    private let toggleTone = UIView()
    private let incognitoLabelClip = UIView()
    private let incognitoLabel = UILabel()
    private let eyesGlyph = UIImageView()
    private let closedEyes = DockClosedEyesView()
    private var palette = ActivePalette.standard
    private var magGlassSize: CGFloat = DockScaledSize.magGlass.base
    private var isLoading = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        configureReload()
        configureClear()
        configureIncognitoToggle()
        addSubview(reloadButton)
        addSubview(clearButton)
        addSubview(incognitoToggle)
        renderPalette()
        renderScaledSizes()
        renderIncognito()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cluster: DockTrailingCluster, _) in
            cluster.renderScaledSizes()
            cluster.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let toggleWidth = self.toggleWidth
        let side = Self.buttonSide
        place(incognitoToggle, in: CGRect(x: bounds.width - toggleWidth, y: 0, width: toggleWidth, height: side))
        place(reloadButton, in: CGRect(x: bounds.width - side, y: 0, width: side, height: side))
        place(clearButton, in: CGRect(x: bounds.width - toggleWidth - side, y: 0, width: side, height: side))
        layoutReloadGlyph()
        place(clearGlyph, in: CGRect(x: 0, y: 0, width: side, height: side))
        layoutToggleContent(toggleWidth: toggleWidth)
    }

    func layout(magGlassSize: CGFloat) {
        guard magGlassSize != self.magGlassSize else { return }
        self.magGlassSize = magGlassSize
        renderScaledSizes()
        setNeedsLayout()
    }

    func apply(palette: ActivePalette) {
        self.palette = palette
        renderPalette()
    }

    func incognitoLabelShare(isIncognitoActive: Bool) -> Double {
        DockTopRowLayout.incognitoLabelShare(
            labelWidth: Double(incognitoLabel.intrinsicContentSize.width),
            padding: Double(scaled(.incognitoPadding)),
            isIncognitoActive: isIncognitoActive
        )
    }

    func apply(state: BottomBarState, isLoading: Bool, animated: Bool) {
        reloadButton.isUserInteractionEnabled = state == .siteSettings
        incognitoToggle.isUserInteractionEnabled = state == .search
        updateSpin(isLoading: isLoading, animated: animated)
    }

    func setIncognitoActive(_ isActive: Bool) {
        guard isActive != isIncognitoActive else { return }
        isIncognitoActive = isActive
        renderIncognito()
        setNeedsLayout()
        layoutIfNeeded()
    }

    func layerTargets() -> [DockProperty: [DockLayerTarget]] {
        [
            .reloadAlpha: [.opacity(of: reloadButton.layer)],
            .clearAlpha: [.opacity(of: clearButton.layer)],
            .incognitoToggleAlpha: [.opacity(of: incognitoToggle.layer)]
        ]
    }

    private func configureReload() {
        reloadButton.layer.opacity = 0
        reloadButton.isUserInteractionEnabled = false
        reloadGlyph.image = UIImage(systemName: "arrow.clockwise")
        reloadGlyph.contentMode = .scaleAspectFit
        reloadButton.content.addSubview(reloadGlyph)
        reloadButton.addAction(UIAction { [weak self] _ in self?.onReload() }, for: .touchUpInside)
    }

    private func configureClear() {
        clearGlyph.image = UIImage(systemName: "xmark.circle.fill")
        clearGlyph.contentMode = .center
        clearGlyph.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
        clearButton.content.addSubview(clearGlyph)
        clearButton.layer.opacity = 0
        clearButton.addAction(UIAction { [weak self] _ in self?.onClear() }, for: .touchUpInside)
    }

    private func configureIncognitoToggle() {
        incognitoToggle.layer.opacity = 0
        incognitoToggle.isUserInteractionEnabled = false
        incognitoLabel.text = "Incognito"
        incognitoLabel.numberOfLines = 1
        incognitoLabelClip.clipsToBounds = true
        incognitoLabelClip.isUserInteractionEnabled = false
        incognitoLabelClip.addSubview(incognitoLabel)
        eyesGlyph.image = UIImage(systemName: "eyes")
        eyesGlyph.contentMode = .center
        toggleTone.isUserInteractionEnabled = false
        toggleTone.addSubview(incognitoLabelClip)
        toggleTone.addSubview(eyesGlyph)
        toggleTone.addSubview(closedEyes)
        incognitoToggle.content.addSubview(toggleTone)
        incognitoToggle.addAction(UIAction { [weak self] _ in self?.onIncognito() }, for: .touchUpInside)
    }

    private func renderPalette() {
        reloadGlyph.tintColor = UIColor(palette.text.opacity(Self.reloadOpacity))
        clearGlyph.tintColor = UIColor(palette.text.opacity(Self.clearOpacity))
        toggleTone.tintColor = UIColor(palette.text)
        incognitoLabel.textColor = UIColor(palette.text)
    }

    private func renderScaledSizes() {
        reloadGlyph.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: reloadGlyphSide(), weight: .bold)
        let eyesPointSize = DockTopRowLayout.incognitoEyesPointSize(magGlassSize: Double(magGlassSize))
        eyesGlyph.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: CGFloat(eyesPointSize),
            weight: .semibold
        )
        incognitoLabel.font = UIFont.systemFont(ofSize: scaled(.incognitoFont), weight: .semibold)
    }

    private func renderIncognito() {
        let isActive = isIncognitoActive
        let swappedOut = CGAffineTransform(scaleX: Self.swappedOutEyesScale, y: Self.swappedOutEyesScale)
        toggleTone.alpha = isActive ? Self.activeToggleOpacity : Self.idleToggleOpacity
        eyesGlyph.alpha = isActive ? 0 : 1
        eyesGlyph.transform = isActive ? swappedOut : .identity
        closedEyes.alpha = isActive ? 1 : 0
        closedEyes.transform = isActive ? .identity : swappedOut
        incognitoLabel.alpha = isActive ? 1 : 0
        incognitoLabel.transform = isActive
            ? .identity
            : CGAffineTransform(translationX: incognitoLabel.intrinsicContentSize.width, y: 0)
        incognitoToggle.accessibilityLabel = isActive ? "Switch to regular tab" : "Open incognito tab"
    }

    private func updateSpin(isLoading: Bool, animated: Bool) {
        let startedLoading = isLoading && !self.isLoading
        self.isLoading = isLoading
        guard startedLoading, animated, !UIAccessibility.isReduceMotionEnabled else { return }
        let spin = CASpringAnimation(keyPath: "transform.rotation.z")
        spin.mass = 1
        spin.stiffness = Self.spinStiffness
        spin.damping = Self.spinDamping
        spin.fromValue = 0
        spin.toValue = 2 * Double.pi
        spin.isAdditive = true
        spin.duration = spin.settlingDuration
        reloadGlyph.layer.add(spin, forKey: nil)
    }

    private func layoutReloadGlyph() {
        let side = reloadGlyphSide()
        let origin = (Self.buttonSide - side) / 2
        place(reloadGlyph, in: CGRect(x: origin, y: origin, width: side, height: side))
    }

    private func layoutToggleContent(toggleWidth: CGFloat) {
        let height = Self.buttonSide
        let iconWidth = magGlassSize * CGFloat(DockTopRowLayout.incognitoToggleScale)
        let trailingPadding = isIncognitoActive ? 2 * scaled(.incognitoPadding) : 0
        let iconBox = CGRect(
            x: toggleWidth - trailingPadding - iconWidth,
            y: (height - magGlassSize) / 2,
            width: iconWidth,
            height: magGlassSize
        )
        let labelWidth = incognitoLabel.intrinsicContentSize.width
        place(toggleTone, in: CGRect(x: 0, y: 0, width: toggleWidth, height: height))
        place(eyesGlyph, in: iconBox)
        let closedEyesSize = DockTopRowLayout.closedEyesSize(magGlassSize: Double(magGlassSize))
        place(closedEyes, in: CGRect(
            x: iconBox.midX - closedEyesSize.width / 2,
            y: iconBox.midY - closedEyesSize.height / 2,
            width: closedEyesSize.width,
            height: closedEyesSize.height
        ))
        place(incognitoLabelClip, in: CGRect(
            x: iconBox.minX - Self.incognitoLabelSpacing - labelWidth,
            y: 0,
            width: labelWidth,
            height: height
        ))
        place(incognitoLabel, in: CGRect(x: 0, y: 0, width: labelWidth, height: height))
    }

    private var toggleWidth: CGFloat {
        CGFloat(DockTopRowLayout.incognitoToggleWidth(
            magGlassSize: Double(magGlassSize),
            labelWidth: Double(incognitoLabel.intrinsicContentSize.width),
            padding: Double(scaled(.incognitoPadding)),
            isIncognitoActive: isIncognitoActive
        ))
    }

    private func reloadGlyphSide() -> CGFloat {
        UIFontMetrics.default.scaledValue(for: Self.reloadGlyphBaseSide, compatibleWith: traitCollection)
    }

    private func scaled(_ size: DockScaledSize) -> CGFloat {
        size.value { UIFontMetrics.default.scaledValue(for: $0, compatibleWith: traitCollection) }
    }

    private func place(_ view: UIView, in frame: CGRect) {
        view.bounds = CGRect(origin: .zero, size: frame.size)
        view.center = CGPoint(x: frame.midX, y: frame.midY)
    }
}

final class DockGlyphButton: UIControl {
    private static let highlightedOpacity: CGFloat = 0.5

    let content = UIView()

    override var isHighlighted: Bool {
        didSet { content.alpha = isHighlighted ? Self.highlightedOpacity : 1 }
    }

    override var isEnabled: Bool {
        didSet { accessibilityTraits = isEnabled ? .button : [.button, .notEnabled] }
    }

    init(accessibilityLabel: String) {
        super.init(frame: .zero)
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .button
        self.accessibilityLabel = accessibilityLabel
        content.isUserInteractionEnabled = false
        addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        content.bounds = CGRect(origin: .zero, size: bounds.size)
        content.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
}

private final class DockClosedEyesView: UIView {
    private static let eyeWidth: CGFloat = 9
    private static let eyeArc: CGFloat = 4
    private static let eyeGap: CGFloat = 4
    private static let lashLength: CGFloat = 3
    private static let baseLineDrop: CGFloat = 1.5
    private static let lashRootLift: CGFloat = 0.3
    private static let lashReach: CGFloat = 0.65
    private static let lashRise: CGFloat = 0.85
    private static let designLineWidth: CGFloat = 2

    override static var layerClass: AnyClass { CAShapeLayer.self }

    private var shapeLayer: CAShapeLayer {
        guard let shapeLayer = layer as? CAShapeLayer else {
            preconditionFailure("DockClosedEyesView must be backed by a CAShapeLayer")
        }
        return shapeLayer
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        shapeLayer.fillColor = nil
        shapeLayer.lineCap = .round
        shapeLayer.lineJoin = .round
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: DockClosedEyesView, _) in
            view.resolveStrokeColor()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let designSize = DockTopRowLayout.closedEyesDesignSize
        let scale = bounds.width / designSize.width
        var toBounds = CGAffineTransform(scaleX: scale, y: scale)
        shapeLayer.path = Self.path(in: CGRect(origin: .zero, size: designSize)).copy(using: &toBounds)
        shapeLayer.lineWidth = Self.designLineWidth * scale
    }

    override func tintColorDidChange() {
        super.tintColorDidChange()
        resolveStrokeColor()
    }

    private func resolveStrokeColor() {
        shapeLayer.strokeColor = tintColor.resolvedColor(with: traitCollection).cgColor
    }

    private static func path(in rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        let totalWidth = eyeWidth * 2 + eyeGap
        let startX = (rect.width - totalWidth) / 2
        let baseY = rect.height / 2 + baseLineDrop
        for i in 0..<2 {
            let isLeftEye = i == 0
            let leftX = startX + CGFloat(i) * (eyeWidth + eyeGap)
            let rightX = leftX + eyeWidth
            path.move(to: CGPoint(x: leftX, y: baseY))
            path.addQuadCurve(
                to: CGPoint(x: rightX, y: baseY),
                control: CGPoint(x: leftX + eyeWidth / 2, y: baseY - eyeArc)
            )
            let outerX = isLeftEye ? leftX : rightX
            let direction: CGFloat = isLeftEye ? -1 : 1
            path.move(to: CGPoint(x: outerX, y: baseY - lashRootLift))
            path.addLine(to: CGPoint(
                x: outerX + direction * lashLength * lashReach,
                y: baseY - lashLength * lashRise
            ))
        }
        return path
    }
}
