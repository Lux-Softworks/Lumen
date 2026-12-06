import Foundation

nonisolated enum DockVoiceOverFocus: Equatable, Sendable {
    case searchField
    case body(DockBody)
    case collapsedControls
}

nonisolated enum DockVoiceOver {
    static func isModal(_ state: BottomBarState) -> Bool {
        switch state {
        case .search, .knowledge, .browserSettings, .siteSettings:
            true
        case .hidden, .collapsed, .launchPeek, .submittingSearch:
            false
        }
    }

    static func focus(from previous: BottomBarState, to next: BottomBarState) -> DockVoiceOverFocus? {
        guard next != previous, isModal(previous) || isModal(next) else { return nil }
        switch next {
        case .search:
            return .searchField
        case .knowledge:
            return .body(.knowledge)
        case .browserSettings, .siteSettings:
            return .body(.settings)
        case .hidden, .collapsed, .launchPeek, .submittingSearch:
            return .collapsedControls
        }
    }
}
