import Foundation
import Observation

struct DockSettingsInputs {
    var trackerCount: Int = 0
    var initialZoom: Int = 100
    var initialDesktopMode: Bool = false
    var onFindOnPage: (() -> Void)?
    var onShare: (() -> Void)?
    var onZoomChanged: ((Int) -> Void)?
    var onRequestDesktopSite: ((Bool) -> Void)?
    var onReloadPage: (() -> Void)?
    var onNavigate: ((String) -> Void)?
}

@Observable
final class DockHostedModel {
    static let typedRowId = "_typed"

    var text: String = ""
    var isFocused: Bool = false
    var state: BottomBarState = .collapsed {
        didSet { latch(state) }
    }
    private(set) var settingsState: BottomBarState?
    private(set) var suggestionsKeepSearchLayout: Bool = false
    var searchSuggestions: [SearchSuggestion] = []
    var tabCount: Int = 1
    var isTabOverlayVisible: Bool = false
    var currentURL: URL?
    var settingsInputs = DockSettingsInputs()
    var activeRowId: String? = DockHostedModel.typedRowId
    var caretActive: Bool = true
    var isActive: [DockBody: Bool] = [:]

    private func latch(_ state: BottomBarState) {
        switch state {
        case .browserSettings, .siteSettings:
            settingsState = state
        case .search, .launchPeek:
            suggestionsKeepSearchLayout = true
        case .hidden, .collapsed, .submittingSearch:
            suggestionsKeepSearchLayout = false
        case .knowledge:
            break
        }
    }
}
