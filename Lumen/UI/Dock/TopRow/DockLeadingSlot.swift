import SwiftUI
import UIKit

final class DockLeadingSlot: UIView {
    private static let height: CGFloat = 44
    private static let siteGroupWidth: CGFloat = 96
    private static let siteButtonSide: CGFloat = 28
    private static let linkToChevronsSpacing: CGFloat = 6
    private static let chevronSpacing: CGFloat = 2
    private static let chevronPadding: CGFloat = 2
    private static let settingsButtonSide: CGFloat = 44
    private static let linkOpacity: CGFloat = 0.8
    private static let disabledChevronOpacity: CGFloat = 0.2
    private static let settingsOpacity: CGFloat = 0.6

    var onCopyURL: () -> Void = {}
    var onBack: () -> Void = {}
    var onForward: () -> Void = {}
    var onSettings: () -> Void = {}

    private let siteGroup = UIView()
    private let copyButton = DockGlyphButton(accessibilityLabel: "Copy URL")
    private let backButton = DockGlyphButton(accessibilityLabel: "Back")
    private let forwardButton = DockGlyphButton(accessibilityLabel: "Forward")
    private let settingsButton = DockGlyphButton(accessibilityLabel: "Settings")
    private let linkGlyph = UIImageView()
    private let backGlyph = UIImageView()
    private let forwardGlyph = UIImageView()
    private let gearGlyph = UIImageView()
    private let folderGlyph = UIImageView()
    private var palette = ActivePalette.standard
    private var canGoBack = false
    private var canGoForward = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        layer.anchorPoint = CGPoint(x: 0, y: 0.5)
        layer.masksToBounds = true
        configureSiteGroup()
        configureSettingsButton()
        addSubview(siteGroup)
        addSubview(settingsButton)
        renderColors()
        renderScaledSizes()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (slot: DockLeadingSlot, _) in
            slot.renderScaledSizes()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = Self.siteButtonSide
        let buttonY = (Self.height - side) / 2
        let backX = side + Self.linkToChevronsSpacing + Self.chevronPadding
        let forwardX = backX + side + Self.chevronSpacing
        place(siteGroup, in: CGRect(x: 0, y: 0, width: Self.siteGroupWidth, height: Self.height))
        place(copyButton, in: CGRect(x: 0, y: buttonY, width: side, height: side))
        place(backButton, in: CGRect(x: backX, y: buttonY, width: side, height: side))
        place(forwardButton, in: CGRect(x: forwardX, y: buttonY, width: side, height: side))

        for glyph in [linkGlyph, backGlyph, forwardGlyph] {
            place(glyph, in: CGRect(x: 0, y: 0, width: side, height: side))
        }

        let settingsSide = Self.settingsButtonSide
        let settingsFrame = CGRect(x: 0, y: (Self.height - settingsSide) / 2, width: settingsSide, height: settingsSide)
        place(settingsButton, in: settingsFrame)

        for glyph in [gearGlyph, folderGlyph] {
            place(glyph, in: CGRect(x: 0, y: 0, width: settingsSide, height: settingsSide))
        }
    }

    func apply(palette: ActivePalette) {
        self.palette = palette
        renderColors()
    }

    func apply(state: DockState, canGoBack: Bool, canGoForward: Bool) {
        siteGroup.isUserInteractionEnabled = state == .siteSettings
        settingsButton.isUserInteractionEnabled = state == .browserSettings || state == .knowledge

        guard canGoBack != self.canGoBack || canGoForward != self.canGoForward else { return }

        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
        backButton.isEnabled = canGoBack
        forwardButton.isEnabled = canGoForward
        renderColors()
    }

    func layerTargets() -> [DockProperty: [DockLayerTarget]] {
        [
            .leadingSlotWidth: [.boundsWidth(of: layer)],
            .siteGroupAlpha: [.opacity(of: siteGroup.layer)],
            .gearAlpha: [.opacity(of: gearGlyph.layer)],
            .folderAlpha: [.opacity(of: folderGlyph.layer)]
        ]
    }

    private func configureSiteGroup() {
        siteGroup.backgroundColor = .clear
        siteGroup.layer.opacity = 0
        siteGroup.isUserInteractionEnabled = false
        configure(copyButton, glyph: linkGlyph, symbol: "link", textStyle: .callout) { [weak self] in
            self?.onCopyURL()
        }
        configure(backButton, glyph: backGlyph, symbol: "chevron.left", textStyle: .subheadline) { [weak self] in
            self?.onBack()
        }
        configure(forwardButton, glyph: forwardGlyph, symbol: "chevron.right", textStyle: .subheadline) { [weak self] in
            self?.onForward()
        }
        backButton.isEnabled = false
        forwardButton.isEnabled = false

        for button in [copyButton, backButton, forwardButton] {
            siteGroup.addSubview(button)
        }
    }

    private func configure(
        _ button: DockGlyphButton,
        glyph: UIImageView,
        symbol: String,
        textStyle: UIFont.TextStyle,
        action: @escaping () -> Void
    ) {
        glyph.image = UIImage(systemName: symbol)
        glyph.contentMode = .center
        glyph.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: textStyle)
            .applying(UIImage.SymbolConfiguration(weight: .bold))
        button.content.addSubview(glyph)
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    private func configureSettingsButton() {
        settingsButton.accessibilityIdentifier = "bottombar.settings.expanded"
        settingsButton.isUserInteractionEnabled = false

        for (glyph, symbol) in [(gearGlyph, "gearshape.fill"), (folderGlyph, "folder.fill")] {
            glyph.image = UIImage(systemName: symbol)
            glyph.contentMode = .center
            glyph.layer.opacity = 0
            settingsButton.content.addSubview(glyph)
        }

        settingsButton.addAction(UIAction { [weak self] _ in self?.onSettings() }, for: .touchUpInside)
    }

    private func renderColors() {
        linkGlyph.tintColor = UIColor(palette.text.opacity(Self.linkOpacity))
        backGlyph.tintColor = chevronColor(isEnabled: canGoBack)
        forwardGlyph.tintColor = chevronColor(isEnabled: canGoForward)
        let settingsColor = UIColor(palette.text.opacity(Self.settingsOpacity))
        gearGlyph.tintColor = settingsColor
        folderGlyph.tintColor = settingsColor
    }

    private func chevronColor(isEnabled: Bool) -> UIColor {
        UIColor(isEnabled ? palette.text : palette.text.opacity(Self.disabledChevronOpacity))
    }

    private func renderScaledSizes() {
        let iconSize = DockScaledSize.historyIcon.value { [traitCollection] base in
            UIFontMetrics.default.scaledValue(for: base, compatibleWith: traitCollection)
        }
        let configuration = UIImage.SymbolConfiguration(pointSize: iconSize, weight: .medium)
        gearGlyph.preferredSymbolConfiguration = configuration
        folderGlyph.preferredSymbolConfiguration = configuration
    }

    private func place(_ view: UIView, in frame: CGRect) {
        view.bounds = CGRect(origin: .zero, size: frame.size)
        view.center = CGPoint(x: frame.midX, y: frame.midY)
    }
}
