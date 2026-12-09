import Foundation

nonisolated struct DockScrollHide: Equatable, Sendable {
    static let travel = DockLayout.collapsedHeight - DockLayout.hiddenHeight
    static let revealZone: Double = 100
    static let flickSpeed: Double = 100

    let amount: Double

    init(amount: Double) {
        self.amount = min(1, max(0, amount))
    }

    init(visibleHeight: Double) {
        self.init(amount: (DockLayout.collapsedHeight - visibleHeight) / Self.travel)
    }

    static func isStripMotion(from start: DockFrame, to end: DockFrame) -> Bool {
        start[.pillProgress] == 0
            && start[.sheetVisibleHeight] <= DockLayout.collapsedHeight
            && end[.sheetVisibleHeight] <= DockLayout.collapsedHeight
    }

    func scrolled(to offset: Double, by delta: Double, maxOffset: Double) -> DockScrollHide {
        if offset < Self.revealZone { return DockScrollHide(amount: 0) }
        if offset > maxOffset { return self }

        return DockScrollHide(amount: amount + delta / Self.travel)
    }

    func released(pageVelocity: Double, at offset: Double) -> DockState {
        if offset < Self.revealZone { return .collapsed }
        if pageVelocity > Self.flickSpeed { return .hidden }
        if pageVelocity < -Self.flickSpeed { return .collapsed }

        return amount > 0.5 ? .hidden : .collapsed
    }

    func frame(
        geometry: DockGeometry,
        carryingCoverFrom previous: DockFrame?,
        content: DockTrailingContent = .empty
    ) -> DockFrame {
        let shown = DockLayout.frame(for: .collapsed, geometry: geometry, carryingCoverFrom: previous, content: content)
        let hidden = DockLayout.frame(for: .hidden, geometry: geometry, carryingCoverFrom: previous, content: content)
        var frame = shown

        for channel in DockChannel.allCases {
            frame[channel] = shown[channel] + (hidden[channel] - shown[channel]) * amount
        }

        return frame
    }
}
