import SwiftUI

struct DockCollapsedControls: View {
    let model: DockHostedModel
    let callbacks: DockCallbacks

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let sideOpacity = model.isTabOverlayVisible ? 0.0 : 1.0

        return HStack(spacing: 0) {
            tabsButton(sideOpacity: sideOpacity)
            Spacer()
            searchButton
            Spacer()
            settingsButton(sideOpacity: sideOpacity)
        }
        .padding(.horizontal, CGFloat(DockLayout.horizontalPadding))
        .frame(height: 80)
        .overlay(alignment: .topTrailing) {
            KnowledgeButton {
                callbacks.onRequestState(.knowledge)
            }
            .padding(.trailing, 16)
            .alignmentGuide(.top) { dimensions in dimensions[.bottom] }
            .opacity(model.isTabOverlayVisible ? 0 : 1)
            .allowsHitTesting(!model.isTabOverlayVisible)
        }
        .animation(reduceMotion ? nil : AppTheme.Motion.micro, value: model.isTabOverlayVisible)
    }

    private func tabsButton(sideOpacity: Double) -> some View {
        Button(action: callbacks.onTabsPressed) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "square.on.square")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(palette.text.opacity(model.tabCount == 0 ? 0.35 : 1.0))
                    .frame(width: 44, height: 44)
                    .background(frostedBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(palette.text.opacity(0.15), lineWidth: 1)
                    )
            }
        }
        .accessibilityIdentifier("bottombar.tabs")
        .disabled(model.tabCount == 0 || model.isTabOverlayVisible)
        .padding(.leading, 8)
        .opacity(sideOpacity)
        .allowsHitTesting(!model.isTabOverlayVisible)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4)
                .onEnded { _ in
                    guard let handler = callbacks.onTabsLongPress else { return }

                    Haptics.fire(.rigid)
                    handler()
                }
        )
    }

    private var searchButton: some View {
        Button {
            if model.isTabOverlayVisible, let handler = callbacks.onSearchPressedInTabOverlay {
                handler()
            } else {
                callbacks.onTextChange("")
                callbacks.onRequestState(.search)
            }
        } label: {
            Color.clear
                .frame(width: 80, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("bottombar.searchOpen")
        .accessibilityLabel("Search")
    }

    private func settingsButton(sideOpacity: Double) -> some View {
        Button(action: callbacks.onSettingsPressed) {
            Image(systemName: "gearshape")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.text)
                .frame(width: 44, height: 44)
                .background(frostedBackground)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(palette.text.opacity(0.15), lineWidth: 1)
                )
        }
        .accessibilityIdentifier("bottombar.settings")
        .padding(.trailing, 8)
        .opacity(sideOpacity)
        .allowsHitTesting(!model.isTabOverlayVisible)
    }

    private var frostedBackground: some View {
        ZStack {
            Rectangle()
                .fill(.thinMaterial)
                .environment(\.colorScheme, palette.isIncognito ? .dark : colorScheme)
            palette.uiElement.opacity(palette.isIncognito ? 0.25 : 0.35)
        }
    }
}
