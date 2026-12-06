import CoreGraphics

nonisolated enum PillState: Equatable {
    case closed
    case open

    static let closedWidth: CGFloat = 80
    static let height: CGFloat = 50
    static let edgeGap: CGFloat = 15
    static var dockCornerRadius: CGFloat { edgeGap + height / 2 }
    static let handoffProgress: CGFloat = 0.25
    static let glassFadedOutProgress: CGFloat = 0.3
    static let searchRowStartProgress: CGFloat = 0.2
    static let searchRowSettledProgress: CGFloat = 0.75

    init(dock: BottomBarState) {
        switch dock {
        case .hidden, .collapsed:
            self = .closed
        case .launchPeek, .search, .browserSettings, .siteSettings, .knowledge, .submittingSearch:
            self = .open
        }
    }

    var progress: CGFloat {
        switch self {
        case .closed: 0
        case .open: 1
        }
    }

    static func width(
        progress: CGFloat,
        closedWidth: CGFloat,
        openWidth: CGFloat,
        isDockDraggingUp: Bool = false
    ) -> CGFloat {
        guard openWidth > closedWidth else { return max(0, openWidth) }
        guard !isDockDraggingUp else { return closedWidth }
        return closedWidth + (openWidth - closedWidth) * clamped(progress)
    }

    static func edgeInset(progress: CGFloat, openWidth: CGFloat, isDockDraggingUp: Bool = false) -> CGFloat {
        let pillWidth = width(
            progress: progress,
            closedWidth: closedWidth,
            openWidth: openWidth,
            isDockDraggingUp: isDockDraggingUp
        )
        return (max(0, openWidth) - pillWidth) / 2
    }

    static func searchTextOffset(
        progress: CGFloat,
        openWidth: CGFloat,
        glassLeadingInset: CGFloat,
        restingInset: CGFloat,
        isDockDraggingUp: Bool = false
    ) -> CGFloat {
        guard openWidth > closedWidth else { return 0 }
        let travel = isDockDraggingUp ? 0 : clamped(progress)
        let inset = edgeInset(progress: progress, openWidth: openWidth, isDockDraggingUp: isDockDraggingUp)
        return inset + (glassLeadingInset - restingInset) * (1 - travel)
    }

    static func endCapInset(contentWidth: CGFloat) -> CGFloat {
        max(0, (height - contentWidth) / 2)
    }

    static func rampOpacity(progress: CGFloat, from start: CGFloat, to end: CGFloat) -> Double {
        guard start != end else { return progress >= end ? 1 : 0 }
        return Double(clamped((progress - start) / (end - start)))
    }

    private static func clamped(_ value: CGFloat) -> CGFloat {
        min(1, max(0, value))
    }
}
