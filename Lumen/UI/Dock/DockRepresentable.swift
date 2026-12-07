import Observation
import SwiftUI
import UIKit

struct DockRepresentable: UIViewControllerRepresentable {
    let inputs: DockInputs
    let callbacks: DockCallbacks
    let scrollLink: DockScrollLink

    func makeUIViewController(context: Context) -> DockViewController {
        let controller = DockViewController(callbacks: callbacks)
        scrollLink.dock = controller
        return controller
    }

    func updateUIViewController(_ controller: DockViewController, context: Context) {
        let animation = context.transaction.animation
        
        scrollLink.dock = controller
        controller.callbacks = callbacks
        controller.applyEnvironment(
            DockEnvironment(
                palette: context.environment.palette,
                openKnowledgeSource: context.environment.openKnowledgeSource
            ),
            animation: animation
        )
        controller.apply(inputs, animation: animation)
    }
}

struct DockCallbackShape: Equatable {
    let hasTabsLongPress: Bool
    let hasSearchPressedInTabOverlay: Bool
    let hasNewIncognitoTab: Bool
    let hasUserTyped: Bool
    let hasOpenKnowledgeSource: Bool
}

final class DockCallbackRelay {
    var callbacks: DockCallbacks
    var openKnowledgeSource: ((URL) -> Void)?

    init(callbacks: DockCallbacks) {
        self.callbacks = callbacks
    }

    var shape: DockCallbackShape {
        DockCallbackShape(
            hasTabsLongPress: callbacks.onTabsLongPress != nil,
            hasSearchPressedInTabOverlay: callbacks.onSearchPressedInTabOverlay != nil,
            hasNewIncognitoTab: callbacks.onNewIncognitoTab != nil,
            hasUserTyped: callbacks.onUserTyped != nil,
            hasOpenKnowledgeSource: openKnowledgeSource != nil
        )
    }

    func forwardingOpenKnowledgeSource() -> ((URL) -> Void)? {
        guard openKnowledgeSource != nil else { return nil }
        return { [self] url in openKnowledgeSource?(url) }
    }

    func forwardingCallbacks() -> DockCallbacks {
        DockCallbacks(
            onRequestState: { [self] state in callbacks.onRequestState(state) },
            onTextChange: { [self] text in callbacks.onTextChange(text) },
            onFocusChange: { [self] isFocused in callbacks.onFocusChange(isFocused) },
            onSubmitSwap: { [self] in callbacks.onSubmitSwap() },
            onHaptic: { [self] haptic in callbacks.onHaptic(haptic) },
            onTabsPressed: { [self] in callbacks.onTabsPressed() },
            onTabsLongPress: callbacks.onTabsLongPress.map { _ in { [self] in callbacks.onTabsLongPress?() } },
            onSettingsPressed: { [self] in callbacks.onSettingsPressed() },
            onSubmit: { [self] in callbacks.onSubmit() },
            onHistoryTap: { [self] url in callbacks.onHistoryTap(url) },
            onSearchPressedInTabOverlay: callbacks.onSearchPressedInTabOverlay.map { _ in
                { [self] in callbacks.onSearchPressedInTabOverlay?() }
            },
            onCopyUrl: { [self] in callbacks.onCopyUrl() },
            onReload: { [self] in callbacks.onReload() },
            onBack: { [self] in callbacks.onBack() },
            onForward: { [self] in callbacks.onForward() },
            onSuggestionTap: { [self] text in callbacks.onSuggestionTap(text) },
            onNewIncognitoTab: callbacks.onNewIncognitoTab.map { _ in { [self] in callbacks.onNewIncognitoTab?() } },
            onEditingSuggestionChange: { [self] isEditing in callbacks.onEditingSuggestionChange(isEditing) },
            onUserTyped: callbacks.onUserTyped.map { _ in { [self] text in callbacks.onUserTyped?(text) } }
        )
    }
}

@Observable
final class DockHostEnvironment {
    var palette: ActivePalette = .standard
    var callbacks: DockCallbacks
    var openKnowledgeSource: ((URL) -> Void)?

    init(callbacks: DockCallbacks) {
        self.callbacks = callbacks
    }
}

@Observable
final class DockProgressModel {
    var progress: Double = 0
    var isLoading: Bool = false
    var width: CGFloat = 0
    var cornerRadius: CGFloat = 0
}

struct DockHostedRoot<Content: View>: View {
    let environment: DockHostEnvironment
    let content: (DockCallbacks) -> Content

    var body: some View {
        content(environment.callbacks)
            .environment(\.palette, environment.palette)
            .environment(\.openKnowledgeSource, environment.openKnowledgeSource)
            .dynamicTypeSize(.xSmall ... .accessibility3)
    }
}

struct DockProgressContent: View {
    let model: DockProgressModel

    var body: some View {
        ProgressView(
            progress: model.progress,
            isLoading: model.isLoading,
            width: model.width,
            cornerRadius: model.cornerRadius
        )
        .frame(width: model.width, height: DockSheetView.progressHostHeight, alignment: .top)
    }
}
