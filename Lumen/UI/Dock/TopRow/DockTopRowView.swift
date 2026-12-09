import SwiftUI
import UIKit

final class DockTopRowView: UIView {
    private static let shapeCornerRadius: CGFloat = PillState.height / 2

    let leadingSlot = DockLeadingSlot()
    let fieldContainer = UIView()
    let trailingCluster = DockTrailingCluster()
    let searchField = DockSearchField()
    var isSearchRowInteractive = false {
        didSet { searchRowClip.accessibilityElementsHidden = !isSearchRowInteractive }
    }

    private let pill = DockPillView()
    private let searchRowClip = UIView()
    private let leadingInsetOffset = UIView()
    private let leadingRiderOffset = UIView()
    private let fieldSlotWidthOffset = UIView()
    private let fieldSlotPaddingOffset = UIView()
    private let trailingInsetOffset = UIView()
    private let trailingRiderOffset = UIView()
    private let fieldMask = UIView()
    private let fieldFadeOffset = UIView()
    private let fieldSolidMask = UIView()
    private let fieldFadeMask = DockFadeMaskView()
    private let magGlass = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        configureSearchRow()
        configureFieldMask()
        configureMagGlass()
        addSubview(pill)
        addSubview(searchRowClip)
        addSubview(magGlass)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func layout(for geometry: DockGeometry) {
        let frames = DockTopRowLayout.frames(for: geometry)
        let openWidth = CGFloat(geometry.rowWidth)
        let openBounds = CGRect(x: 0, y: 0, width: openWidth, height: PillState.height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        place(pill, in: openBounds)
        pill.layout(openWidth: openWidth)

        for view in [searchRowClip] + offsetViews {
            place(view, in: openBounds)
        }

        placeLeadingAnchored(leadingSlot, in: frames.leadingSlot)
        place(fieldContainer, in: frames.fieldContainer)
        place(searchField, in: fieldContainer.bounds)
        place(trailingCluster, in: frames.trailingCluster)
        trailingCluster.layout(magGlassSize: CGFloat(geometry.magGlassSize))
        place(magGlass, in: frames.magGlass)
        layoutFieldMask(frames: frames)

        magGlass.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: CGFloat(geometry.magGlassSize),
            weight: .bold
        )

        CATransaction.commit()
    }

    func apply(palette: ActivePalette) {
        pill.apply(palette: palette)
        searchField.apply(palette: palette)
        leadingSlot.apply(palette: palette)
        trailingCluster.apply(palette: palette)
        magGlass.tintColor = UIColor(palette.text)
    }

    func apply(ambientTint: UIColor?) {
        pill.apply(ambientTint: ambientTint)
    }

    func apply(_ inputs: DockInputs, animated: Bool) {
        searchField.apply(state: inputs.state, text: inputs.text, currentURL: inputs.currentURL)
        leadingSlot.apply(state: inputs.state, canGoBack: inputs.canGoBack, canGoForward: inputs.canGoForward)
        trailingCluster.apply(state: inputs.state, isLoading: inputs.isLoading, animated: animated)
    }

    func applyTrailingContent(
        isIncognitoActive: Bool,
        editingFieldWidth: CGFloat,
        fadeOffset: CGFloat,
        animatesIncognito: Bool
    ) {
        let changes = { [self] in
            trailingCluster.setIncognitoActive(isIncognitoActive)
            fieldFadeOffset.transform = .identity
            searchField.editingTrailingInset = max(fieldContainer.bounds.width - editingFieldWidth, 0)
        }

        guard animatesIncognito else {
            UIView.performWithoutAnimation(changes)

            return
        }

        UIView.performWithoutAnimation { [fieldFadeOffset] in
            fieldFadeOffset.transform = CGAffineTransform(translationX: fadeOffset, y: 0)
        }
        UIView.animate(AppTheme.Motion.snappy, changes: changes)
    }

    func layerTargets() -> [DockProperty: [DockLayerTarget]] {
        let targets: [DockProperty: [DockLayerTarget]] = [
            .pillWidth: [.boundsWidth(of: searchRowClip.layer)],
            .leadingRiderX: [
                .boundsOriginX(of: searchRowClip.layer),
                .translationX(of: leadingRiderOffset.layer)
            ],
            .trailingRiderX: [.translationX(of: trailingRiderOffset.layer)],
            .searchRowAlpha: [.opacity(of: searchRowClip.layer)],
            .leadingContentInset: [.translationX(of: leadingInsetOffset.layer)],
            .leadingSlotWidth: [.translationX(of: fieldSlotWidthOffset.layer)],
            .leadingSlotPadding: [.translationX(of: fieldSlotPaddingOffset.layer)],
            .searchTextX: [.translationX(of: fieldContainer.layer)],
            .searchTextEncroachment: [.boundsOriginX(of: fieldMask.layer)],
            .trailingContentInset: [.boundsOriginX(of: trailingInsetOffset.layer)],
            .magGlassAlpha: [.opacity(of: magGlass.layer)]
        ]

        let childTargets = [pill.layerTargets(), leadingSlot.layerTargets(), trailingCluster.layerTargets()]

        return childTargets.reduce(targets) { merged, added in
            merged.merging(added) { rowTargets, addedTargets in rowTargets + addedTargets }
        }
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isSearchRowInteractive, isUserInteractionEnabled, !isHidden else { return nil }
        guard displayedBoundsContain(point, of: searchRowClip) else { return nil }

        for slot in [trailingCluster, leadingSlot] as [UIView] {
            if let hit = slot.hitTest(displayedPoint(point, in: slot), with: event), hit !== slot {
                return hit
            }
        }

        return fieldContainer.hitTest(displayedPoint(point, in: fieldContainer), with: event) ?? self
    }

    private var offsetViews: [UIView] {
        [
            leadingInsetOffset,
            leadingRiderOffset,
            fieldSlotWidthOffset,
            fieldSlotPaddingOffset,
            trailingInsetOffset,
            trailingRiderOffset
        ]
    }

    private func configureSearchRow() {
        searchRowClip.backgroundColor = .clear
        searchRowClip.layer.cornerRadius = Self.shapeCornerRadius
        searchRowClip.layer.cornerCurve = .circular
        searchRowClip.layer.masksToBounds = true
        searchRowClip.layer.opacity = 0

        for view in offsetViews + [leadingSlot, fieldContainer, trailingCluster] as [UIView] {
            view.backgroundColor = .clear
        }

        leadingRiderOffset.addSubview(leadingSlot)
        fieldContainer.addSubview(searchField)
        fieldSlotPaddingOffset.addSubview(fieldContainer)
        fieldSlotWidthOffset.addSubview(fieldSlotPaddingOffset)
        leadingInsetOffset.addSubview(leadingRiderOffset)
        leadingInsetOffset.addSubview(fieldSlotWidthOffset)
        trailingRiderOffset.addSubview(trailingCluster)
        trailingInsetOffset.addSubview(trailingRiderOffset)
        searchRowClip.addSubview(leadingInsetOffset)
        searchRowClip.addSubview(trailingInsetOffset)
    }

    private func configureFieldMask() {
        fieldMask.backgroundColor = .clear
        fieldFadeOffset.backgroundColor = .clear
        fieldSolidMask.backgroundColor = .black
        fieldFadeOffset.addSubview(fieldSolidMask)
        fieldFadeOffset.addSubview(fieldFadeMask)
        fieldMask.addSubview(fieldFadeOffset)
        fieldContainer.mask = fieldMask
    }

    private func configureMagGlass() {
        magGlass.image = UIImage(systemName: "magnifyingglass")
        magGlass.contentMode = .center
        magGlass.isUserInteractionEnabled = false
        magGlass.layer.opacity = 0
    }

    private func layoutFieldMask(frames: DockTopRowFrames) {
        let maskBounds = frames.fieldSolidMask.union(frames.fieldFadeMask)
        let solid = frames.fieldSolidMask
        place(fieldMask, in: maskBounds)
        place(fieldFadeOffset, in: maskBounds)

        place(
            fieldSolidMask,
            in: CGRect(x: solid.minX - solid.width, y: solid.minY, width: 2 * solid.width, height: solid.height))

        place(fieldFadeMask, in: frames.fieldFadeMask)
    }

    private func place(_ view: UIView, in frame: CGRect) {
        view.bounds = CGRect(origin: .zero, size: frame.size)
        view.center = CGPoint(x: frame.midX, y: frame.midY)
    }

    private func placeLeadingAnchored(_ view: UIView, in frame: CGRect) {
        view.bounds = CGRect(origin: .zero, size: frame.size)
        view.center = CGPoint(x: frame.minX, y: frame.midY)
    }

    private func displayedPoint(_ point: CGPoint, in view: UIView) -> CGPoint {
        guard let rowPresentation = layer.presentation(), let viewPresentation = view.layer.presentation() else {
            return view.convert(point, from: self)
        }

        return viewPresentation.convert(point, from: rowPresentation)
    }

    private func displayedBoundsContain(_ point: CGPoint, of view: UIView) -> Bool {
        guard let rowPresentation = layer.presentation(), let viewPresentation = view.layer.presentation() else {
            return view.bounds.contains(view.convert(point, from: self))
        }

        return viewPresentation.bounds.contains(viewPresentation.convert(point, from: rowPresentation))
    }
}

private final class DockFadeMaskView: UIView {
    override static var layerClass: AnyClass {
        CAGradientLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        guard let gradient = layer as? CAGradientLayer else { return }

        gradient.colors = [UIColor.black.cgColor, UIColor.clear.cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
