import Foundation

struct DockCallbacks {
    var onRequestState: (BottomBarState) -> Void
    var onTextChange: (String) -> Void
    var onFocusChange: (Bool) -> Void
    var onSubmitSwap: () -> Void
    var onHaptic: (DockHaptic) -> Void
    var onTabsPressed: () -> Void
    var onTabsLongPress: (() -> Void)?
    var onSettingsPressed: () -> Void
    var onSubmit: () -> Void
    var onHistoryTap: (String) -> Void
    var onSearchPressedInTabOverlay: (() -> Void)?
    var onCopyUrl: () -> Void
    var onReload: () -> Void
    var onBack: () -> Void
    var onForward: () -> Void
    var onSuggestionTap: (String) -> Void
    var onNewIncognitoTab: (() -> Void)?
    var onEditingSuggestionChange: (Bool) -> Void
    var onUserTyped: ((String) -> Void)?
}
