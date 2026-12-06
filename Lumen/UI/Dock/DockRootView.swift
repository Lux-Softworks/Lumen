import UIKit

final class DockRootView: UIView {
    let cover = DockCoverView()
    let backdrop = UIView()
    let sheet = DockSheetView()
    var onEscape: (() -> Bool)?
    var state: BottomBarState = .collapsed {
        didSet {
            sheet.acceptsKnowledgeBand = state == .collapsed
            sheet.accessibilityViewIsModal = DockVoiceOver.isModal(state)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        backdrop.backgroundColor = .black
        backdrop.layer.opacity = 0
        addSubview(cover)
        addSubview(backdrop)
        addSubview(sheet)
        sheet.acceptsKnowledgeBand = state == .collapsed
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func layout(for geometry: DockGeometry, suggestionsHaveInput: Bool) {
        backdrop.frame = CGRect(x: 0, y: 0, width: geometry.screenWidth, height: geometry.screenHeight)
        cover.layout(for: geometry)
        sheet.layout(for: geometry, suggestionsHaveInput: suggestionsHaveInput)
    }

    override func accessibilityPerformEscape() -> Bool {
        onEscape?() ?? false
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard state != .launchPeek else { return nil }
        let sheetTop = (sheet.layer.presentation() ?? sheet.layer).frame.minY
        let pointInSheet = CGPoint(x: point.x, y: point.y - sheetTop)
        let isOnSheet = point.y >= sheetTop
        let isOnKnowledgeBand = sheet.acceptsKnowledgeBand && sheet.knowledgeBandContains(pointInSheet)
        if isOnSheet || isOnKnowledgeBand {
            let hit = super.hitTest(point, with: event)
            return hit === self ? nil : hit
        }
        if (backdrop.layer.presentation() ?? backdrop.layer).opacity > 0 {
            return backdrop
        }
        return nil
    }
}
