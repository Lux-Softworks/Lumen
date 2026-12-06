import CoreGraphics

nonisolated enum PillState: Equatable {
    case closed
    case open

    static let closedWidth: CGFloat = 80
    static let height: CGFloat = 50
    static let edgeGap: CGFloat = 15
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

    static func width(progress: CGFloat, closedWidth: CGFloat, openWidth: CGFloat) -> CGFloat {
        guard openWidth > closedWidth else { return max(0, openWidth) }
        return closedWidth + (openWidth - closedWidth) * clamped(progress)
    }

    static func edgeInset(progress: CGFloat, openWidth: CGFloat) -> CGFloat {
        let pillWidth = width(progress: progress, closedWidth: closedWidth, openWidth: openWidth)
        return (max(0, openWidth) - pillWidth) / 2
    }

    static func searchTextOffset(
        progress: CGFloat,
        openWidth: CGFloat,
        glassLeadingInset: CGFloat,
        restingInset: CGFloat
    ) -> CGFloat {
        guard openWidth > closedWidth else { return 0 }
        let inset = edgeInset(progress: progress, openWidth: openWidth)
        return inset + (glassLeadingInset - restingInset) * (1 - clamped(progress))
    }

    static func rampOpacity(progress: CGFloat, from start: CGFloat, to end: CGFloat) -> Double {
        guard start != end else { return progress >= end ? 1 : 0 }
        return Double(clamped((progress - start) / (end - start)))
    }

    private static func clamped(_ value: CGFloat) -> CGFloat {
        min(1, max(0, value))
    }
}
