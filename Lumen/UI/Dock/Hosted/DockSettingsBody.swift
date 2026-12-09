import SwiftUI

struct DockSettingsBody: View {
    let model: DockHostedModel
    let callbacks: DockCallbacks

    var body: some View {
        if model.isActive[.settings, default: false] {
            settingsPage
        } else {
            EmptyView()
        }
    }

    private var settingsPage: some View {
        let inputs = model.settingsInputs

        return SettingsPage(
            type: model.settingsState == .browserSettings ? .browser : .site,
            currentURL: model.currentURL,
            onDismiss: { callbacks.onRequestState(.collapsed) },
            trackerCount: inputs.trackerCount,
            initialZoom: inputs.initialZoom,
            initialDesktopMode: inputs.initialDesktopMode,
            onFindOnPage: inputs.onFindOnPage,
            onShare: inputs.onShare,
            onZoomChanged: inputs.onZoomChanged,
            onRequestDesktopSite: inputs.onRequestDesktopSite,
            onReloadPage: inputs.onReloadPage,
            onNavigate: inputs.onNavigate
        )
        .id(model.settingsState)
    }
}
