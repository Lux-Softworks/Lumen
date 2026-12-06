import SwiftUI
import UIKit

struct DockInputs {
    var state: BottomBarState
    var text: String
    var isLoading: Bool
    var progress: Double
    var searchSuggestions: [SearchSuggestion]
    var currentURL: URL?
    var tabCount: Int
    var isTabOverlayVisible: Bool
    var canGoBack: Bool
    var canGoForward: Bool
    var isIncognitoActive: Bool
    var surfaceOpacity: Double
    var isNavigationCoverVisible: Bool
    var ambientTint: UIColor?
    var unfocusRequest: Int
    var settings: DockSettingsInputs
}

struct DockEnvironment {
    var palette: ActivePalette
    var openKnowledgeSource: ((URL) -> Void)?
}
