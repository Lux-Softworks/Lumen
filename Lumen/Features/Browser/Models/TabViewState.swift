import Foundation

enum TabViewState: Equatable {
    case fullScreen
    case shrinking
    case shrunk
    case expanding

    var isTransitioning: Bool {
        self == .shrinking || self == .expanding
    }

    func dismissesKeyboardOnActiveTabChange(tabsRemaining: Int) -> Bool {
        tabsRemaining > 0 && self != .shrunk
    }
}
