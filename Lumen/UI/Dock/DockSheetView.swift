import UIKit

final class DockSheetView: UIView {
    static let knowledgeBandHeight: CGFloat = 18
    static let suggestionsTopWithInput: CGFloat = 14
    static let progressHostHeight: CGFloat = 60
    static let suggestionsMaskBandHeight: CGFloat = 18

    private static let knowledgeButtonWidth: CGFloat = 85
    private static let knowledgeButtonTrailingPadding: CGFloat = 16

    let surface = DockSurfaceView()
    let topRow = DockTopRowView()
    var acceptsKnowledgeBand = false

    private var progressView: UIView?
    private var collapsedControlsView: UIView?
    private var bodyViews: [DockBody: UIView] = [:]
    private let suggestionsContainer = UIView()
    private let suggestionsMask = UIView()
    private let suggestionsMaskFill = UIView()
    private var geometry: DockGeometry?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        clipsToBounds = false
        suggestionsContainer.backgroundColor = .clear
        suggestionsMask.backgroundColor = .clear
        suggestionsMaskFill.backgroundColor = .black
        suggestionsMask.addSubview(suggestionsMaskFill)
        addSubview(surface)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func install(progress: UIView, collapsedControls: UIView, bodies: [DockBody: UIView]) {
        var placedBodies = bodies

        if let suggestionsHost = bodies[.suggestions] {
            suggestionsHost.frame = suggestionsContainer.bounds
            suggestionsHost.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            suggestionsContainer.addSubview(suggestionsHost)
            suggestionsContainer.mask = suggestionsMask
            placedBodies[.suggestions] = suggestionsContainer
        }

        for body in DockBody.allCases {
            guard let bodyView = placedBodies[body] else { continue }

            addSubview(bodyView)
        }

        addSubview(topRow)
        addSubview(collapsedControls)
        addSubview(progress)
        progressView = progress
        collapsedControlsView = collapsedControls
        bodyViews = placedBodies
    }

    func layout(for geometry: DockGeometry, suggestionsHaveInput: Bool) {
        self.geometry = geometry
        let width = CGFloat(geometry.screenWidth)
        let screenHeight = geometry.screenHeight
        let size = CGSize(width: width, height: CGFloat(screenHeight + DockLayout.overscroll))
        bounds = CGRect(origin: .zero, size: size)
        center = CGPoint(x: size.width / 2, y: size.height / 2)
        surface.frame = bounds
        progressView?.frame = CGRect(x: 0, y: 0, width: width, height: Self.progressHostHeight)

        collapsedControlsView?.frame = CGRect(
            x: 0,
            y: -Self.knowledgeBandHeight,
            width: width,
            height: CGFloat(DockLayout.collapsedHeight) + Self.knowledgeBandHeight
        )

        topRow.frame = CGRect(
            x: CGFloat(DockLayout.horizontalPadding),
            y: PillState.edgeGap,
            width: CGFloat(geometry.rowWidth),
            height: PillState.height
        )

        topRow.layout(for: geometry)
        layoutBody(.settings, top: DockLayout.collapsedHeight, state: .browserSettings, screenHeight: screenHeight)
        layoutBody(.knowledge, top: DockLayout.collapsedHeight, state: .knowledge, screenHeight: screenHeight)
        moveSuggestions(haveInput: suggestionsHaveInput)
    }

    func adoptKeyboardHeight(_ keyboardHeight: Double?, suggestionsHaveInput: Bool) {
        geometry?.keyboardHeight = keyboardHeight
        moveSuggestions(haveInput: suggestionsHaveInput)
    }

    func moveSuggestions(haveInput: Bool) {
        guard let suggestionsView = bodyViews[.suggestions], let geometry else { return }

        let top = haveInput ? Self.suggestionsTopWithInput : CGFloat(DockLayout.collapsedHeight)
        let band = haveInput ? Self.suggestionsMaskBandHeight : 0

        suggestionsView.frame = CGRect(
            x: CGFloat(DockLayout.horizontalPadding),
            y: top,
            width: CGFloat(geometry.rowWidth),
            height: max(0, CGFloat(DockLayout.suggestionsBottom(geometry: geometry)) - top)
        )

        let size = suggestionsView.bounds.size
        suggestionsMask.frame = CGRect(origin: .zero, size: size)
        suggestionsMaskFill.frame = CGRect(x: 0, y: band, width: size.width, height: max(0, size.height - band))
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        if acceptsKnowledgeBand && knowledgeBand.contains(point) {
            return true
        }

        return super.point(inside: point, with: event)
    }

    func knowledgeBandContains(_ point: CGPoint) -> Bool {
        knowledgeBand.contains(point)
    }

    private var knowledgeBand: CGRect {
        CGRect(
            x: bounds.width - Self.knowledgeButtonTrailingPadding - Self.knowledgeButtonWidth,
            y: -Self.knowledgeBandHeight,
            width: Self.knowledgeButtonWidth,
            height: Self.knowledgeBandHeight
        )
    }

    private func layoutBody(_ body: DockBody, top: Double, state: DockState, screenHeight: Double) {
        guard let bodyView = bodyViews[body], let geometry else { return }

        let visibleHeight = DockLayout.visibleHeight(for: state, screenHeight: screenHeight)

        bodyView.frame = CGRect(
            x: CGFloat(DockLayout.horizontalPadding),
            y: CGFloat(top),
            width: CGFloat(geometry.rowWidth),
            height: CGFloat(max(0, visibleHeight - top))
        )
    }
}
