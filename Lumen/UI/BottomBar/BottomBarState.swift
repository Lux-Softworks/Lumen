import Foundation

nonisolated enum BottomBarState: Equatable {
    case hidden
    case collapsed
    case launchPeek
    case search
    case browserSettings
    case siteSettings
    case knowledge
    case submittingSearch

    var keepsSearchFieldFocused: Bool {
        self == .launchPeek || self == .search
    }

    static func focusesSearchField(from oldState: Self, to newState: Self) -> Bool {
        newState.keepsSearchFieldFocused && !oldState.keepsSearchFieldFocused
    }
}
