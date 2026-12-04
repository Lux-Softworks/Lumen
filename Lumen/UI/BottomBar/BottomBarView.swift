import SwiftUI
import UIKit

struct BottomBarView: View {
    @Binding var text: String
    @Binding var state: BottomBarState
    @FocusState.Binding var isFocused: Bool
    var isLoading: Bool
    var progress: Double

    var searchSuggestions: [SearchSuggestion] = []
    var themeColor: UIColor?
    var currentURL: URL?

    var tabCount: Int = 1
    var isTabOverlayVisible: Bool = false
    var onTabsPressed: () -> Void
    var onTabsLongPress: (() -> Void)?
    var onSettingsPressed: () -> Void
    var onSubmit: () -> Void
    var onHistoryTap: (String) -> Void
    var onSearchPressedInTabOverlay: (() -> Void)?

    var onCopyUrl: () -> Void
    var onReload: () -> Void
    var onBack: () -> Void = {}
    var onForward: () -> Void = {}
    var canGoBack: Bool = false
    var canGoForward: Bool = false
    var onSuggestionTap: (String) -> Void

    var trackerCount: Int = 0
    var initialZoom: Int = 100
    var initialDesktopMode: Bool = false
    var onFindOnPage: (() -> Void)?
    var onShare: (() -> Void)?
    var onZoomChanged: ((Int) -> Void)?
    var onRequestDesktopSite: ((Bool) -> Void)?
    var onReloadPage: (() -> Void)?
    var onNavigate: ((String) -> Void)?
    var onNewIncognitoTab: (() -> Void)?
    var isIncognitoActive: Bool = false
    var backdropOpacity: CGFloat = 1
    var sheetInstantCollapse: Bool = false
    var sheetMotion: Animation = AppTheme.Motion.sheet
    var onTabsEmpty: (() -> Void)?
    var editingSuggestion: Binding<Bool>?
    var onUserTyped: ((String) -> Void)?

    @ObservedObject private var historyStore = HistoryStore.shared
    @ObservedObject private var searchHistoryStore = SearchHistoryStore.shared
    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var ambientTint: Color?

    @Namespace private var animation

    @State private var isSpinning = false
    @State private var reloadRotation: Double = 0

    @State private var pillProgress: CGFloat = 0
    @State private var pillWidthProgress: CGFloat = 0
    @State private var isDockDraggingUp = false
    @State private var searchTextRestingInset: CGFloat = 0
    private static let pillRowSpace = "pillRow"
    @State private var pillOpenWidth: CGFloat = 0
    @State private var magGlassOpacity: Double = 1.0
    @State private var gearIconOpacity: Double = 0.0
    @State private var folderIconOpacity: Double = 0.0

    @State private var activeRowId: String? = "_typed"
    @State private var caretActive: Bool = true
    @State private var ghostCompletion: String = ""

    @ScaledMetric(relativeTo: .body) private var dtFactor: CGFloat = 1.0
    @ScaledMetric(relativeTo: .body) private var smallIcon: CGFloat = 18

    private func scaled(_ base: CGFloat, max: CGFloat) -> CGFloat {
        min(base * dtFactor, max)
    }

    private var expandedCapsuleHeight: CGFloat { scaled(52, max: 58) }
    private var rowFaviconSize: CGFloat { scaled(21, max: 24) }
    private var eyesIconHeight: CGFloat { scaled(17, max: 20) }
    private var incognitoPadding: CGFloat { scaled(4, max: 6) }
    private var magGlassSize: CGFloat { scaled(19, max: 22) }
    private var urlFontSize: CGFloat { scaled(20, max: 24) }
    private var historyFontSize: CGFloat { scaled(19, max: 24) }
    private var historyIconSize: CGFloat { scaled(20, max: 24) }
    private var incognitoFontSize: CGFloat { scaled(14, max: 17) }

    var isExpanded: Bool {
        state == .launchPeek || state == .search || state == .browserSettings
            || state == .siteSettings || state == .knowledge || state == .submittingSearch
    }

    var showsMagnifier: Bool {
        state == .collapsed || state == .hidden || state == .launchPeek
            || state == .search || state == .submittingSearch
    }

    private var showsSearchLayout: Bool {
        state == .search || state == .launchPeek
    }

    private var showsIncognitoToggle: Bool {
        showsSearchLayout || PillState(dock: state) == .closed
    }

    private var leadingSlotWidth: CGFloat {
        switch state {
        case .siteSettings: 96
        case .browserSettings, .knowledge: 44
        case .hidden, .collapsed, .launchPeek, .search, .submittingSearch: 0
        }
    }

    private var leadingContentInset: CGFloat {
        switch state {
        case .siteSettings: PillState.endCapInset(contentWidth: 28)
        case .browserSettings, .knowledge: PillState.endCapInset(contentWidth: 44)
        case .hidden, .collapsed, .launchPeek, .search, .submittingSearch:
            PillState.endCapInset(contentWidth: magGlassSize)
        }
    }

    private var trailingContentInset: CGFloat {
        PillState.endCapInset(contentWidth: showsIncognitoToggle ? magGlassSize * 1.5 : 44)
    }

    private let launchPeekHeightRatio: CGFloat = 0.38

    var expandedHeightRatio: CGFloat {
        if state == .submittingSearch { return 1.0 }
        return state == .knowledge ? 0.9 : 0.67
    }

    private var isExpandedBinding: Binding<Bool> {
        Binding(
            get: { isExpanded },
            set: { expanded in
                if expanded {
                    if state == .collapsed || state == .hidden {
                        text = ""
                        state = .search
                    }
                } else {
                    state = .collapsed
                }
            }
        )
    }

    private var isCollapsedBinding: Binding<Bool> {
        Binding(
            get: { state == .hidden },
            set: { collapsed in
                if collapsed {
                    state = .hidden
                } else if state == .hidden {
                    state = .collapsed
                }
            }
        )
    }

    @ViewBuilder
    private var sheetContent: some View {
        let showsSuggestions = state == .search && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        ZStack(alignment: .top) {
            sheetBody
                .padding(.top, showsSuggestions ? 14 : 80)
                .mask(
                    VStack(spacing: 0) {
                        Color.clear.frame(height: showsSuggestions ? 18 : 0)
                        Rectangle()
                    }
                )
            sheetTopRow
        }
    }

    static let autoFocusesSearch = true

    private var capsuleH: CGFloat { PillState.height }

    private var dragRevealProgress: CGFloat {
        min(1, pillProgress * 2.0)
    }

    private var sheetTopRow: some View {
        ZStack(alignment: .top) {
            URLPillChrome(
                isIncognito: palette.isIncognito,
                paletteUiElement: palette.uiElement,
                paletteText: palette.text,
                colorScheme: colorScheme,
                ambientTint: ambientTint,
                progress: pillWidthProgress,
                isDockDraggingUp: isDockDraggingUp,
                capsuleH: capsuleH
            )
            .zIndex(0)

            collapsedContent
                .modifier(
                    ProgressRampOpacity(progress: pillProgress, from: PillState.handoffProgress, to: 0)
                )
                .allowsHitTesting(!isExpanded)
                .zIndex(1)

            searchBarRow
                .modifier(
                    PillMask(
                        progress: pillWidthProgress,
                        openWidth: pillOpenWidth,
                        isDockDraggingUp: isDockDraggingUp,
                        height: capsuleH,
                        topInset: PillState.edgeGap
                    )
                )
                .modifier(
                    ProgressRampOpacity(
                        progress: pillWidthProgress,
                        from: PillState.searchRowStartProgress,
                        to: PillState.searchRowSettledProgress
                    )
                )
                .allowsHitTesting(isExpanded)
                .zIndex(2)

            Image(systemName: "magnifyingglass")
                .font(.system(size: magGlassSize, weight: .bold))
                .foregroundStyle(palette.text)
                .frame(width: magGlassSize, height: magGlassSize)
                .frame(height: 80)
                .modifier(ProgressRampOpacity(progress: pillWidthProgress, from: PillState.glassFadedOutProgress, to: 0))
                .opacity(magGlassOpacity)
                .allowsHitTesting(false)
        }
        .coordinateSpace(.named(Self.pillRowSpace))
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            pillOpenWidth = width
        }
    }

    @ViewBuilder
    private var sheetBody: some View {
        if state == .knowledge {
            knowledgeContent
                .id(state)
                .transition(
                    reduceMotion
                        ? .identity
                        : .asymmetric(
                            insertion: .opacity.animation(AppTheme.Motion.fade.delay(0.15)),
                            removal: .opacity.animation(.easeOut(duration: 0.08))
                        )
                )
        } else if state == .browserSettings || state == .siteSettings {
            SettingsPage(
                type: state == .browserSettings ? .browser : .site,
                currentURL: currentURL,
                onDismiss: { state = .collapsed },
                trackerCount: trackerCount,
                initialZoom: initialZoom,
                initialDesktopMode: initialDesktopMode,
                onFindOnPage: onFindOnPage,
                onShare: onShare,
                onZoomChanged: onZoomChanged,
                onRequestDesktopSite: onRequestDesktopSite,
                onReloadPage: onReloadPage,
                onNavigate: onNavigate
            )
            .id(state)
            .transition(
                reduceMotion
                    ? .identity
                    : .asymmetric(
                        insertion: .opacity.animation(.smooth(duration: 0.25).delay(0.15)),
                        removal: .opacity.animation(.smooth(duration: 0.05))
                    )
            )
        } else {
            searchSuggestionsArea
                .allowsHitTesting(state == .search)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .opacity(dragRevealProgress)
                .background(GeometryReader { _ in Color.clear })
        }
    }

    private func handleSheetDragStart() {
        if state == .collapsed || state == .hidden {}
    }

    private func handleSheetExpand() {
        isDockDraggingUp = false
        let stateWillChange = state == .collapsed || state == .hidden
        if stateWillChange {
            text = ""
            state = .search
        } else if pillProgress != 1.0 || pillWidthProgress != 1.0 {
            withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
                pillProgress = 1.0
                pillWidthProgress = 1.0
            }
        }

        if !stateWillChange, state == .search, Self.autoFocusesSearch {
            isFocused = true
        }
    }

    private func handleSheetCollapse() {
        isFocused = false
        isDockDraggingUp = false
        if (pillProgress != 0 || pillWidthProgress != 0) && state == .collapsed {
            withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
                pillProgress = 0
                pillWidthProgress = 0
            }
        }
    }

    private func handleSheetDismissFocused() {
        isFocused = false
    }

    private func handleSheetDragProgress(_ fraction: CGFloat) {
        let isDraggingUp = !isExpanded
        isDockDraggingUp = isDraggingUp
        if fraction == 0 {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
                pillProgress = 0
                if !isDraggingUp { pillWidthProgress = 0 }
            }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                pillProgress = fraction
                if !isDraggingUp { pillWidthProgress = fraction }
            }
        }
    }

    var body: some View {
        ResizableSheetContainer(
            isExpanded: isExpandedBinding,
            isCollapsed: isCollapsedBinding,
            isLoading: isLoading,
            progress: progress,
            expandedHeightRatio: expandedHeightRatio,
            themeColor: themeColor,
            backdropOpacity: backdropOpacity,
            hideProgressBar: isTabOverlayVisible,
            instantCollapse: sheetInstantCollapse,
            peekHeightRatio: state == .launchPeek ? launchPeekHeightRatio : nil,
            stateMotion: sheetMotion,
            onDragStart: handleSheetDragStart,
            onExpand: handleSheetExpand,
            onCollapse: handleSheetCollapse,
            onDismissFocused: handleSheetDismissFocused,
            onDragProgress: handleSheetDragProgress
        ) {
            sheetContent
        }
        .animation(reduceMotion ? nil : sheetMotion, value: state)
        .dynamicTypeSize(.xSmall ... .accessibility3)
        .ignoresSafeArea(.keyboard)
        .onChange(of: tabCount) { oldCount, newCount in
            handleTabCountChange(oldCount, newCount)
        }
        .onAppear {
            pillProgress = PillState(dock: state).progress
            pillWidthProgress = pillProgress
        }
        .onChange(of: state) { oldState, newState in
            handleStateChange(oldState, newState)
            recomputeGhostCompletion()
        }
        .onChange(of: text) {
            recomputeGhostCompletion()
        }
        .onChange(of: isFocused) {
            recomputeGhostCompletion()
        }
        .onChange(of: searchSuggestions) { _, newSuggestions in
            if let active = activeRowId, active != "_typed",
                !newSuggestions.contains(where: { $0.id == active }) {
                withTransaction(Transaction(animation: nil)) {
                    activeRowId = "_typed"
                }
            }
        }
        .onChange(of: sheetInstantCollapse) { _, instant in
            if instant {
                withTransaction(Transaction(animation: nil)) {
                    pillProgress = 0
                    pillWidthProgress = 0
                }
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
        ) { notification in
            handleKeyboardWillShow(notification)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
        ) { notification in
            handleKeyboardWillHide(notification)
        }
    }

    private func handleTabCountChange(_ oldCount: Int, _ newCount: Int) {
        guard newCount == 0, oldCount > 0 else { return }
        if let onTabsEmpty {
            onTabsEmpty()
        } else {
            state = .search
        }
    }

    private func handleStateChange(_ oldState: BottomBarState, _ newState: BottomBarState) {
        let showsMag =
            newState == .collapsed || newState == .hidden || newState == .launchPeek
            || newState == .search || newState == .submittingSearch
        let showsGear = newState == .browserSettings
        let showsFolder = newState == .knowledge

        withAnimation(reduceMotion ? nil : sheetMotion) {
            magGlassOpacity = showsMag ? 1.0 : 0.0
        }
        if !showsGear { gearIconOpacity = 0.0 }
        if !showsFolder { folderIconOpacity = 0.0 }

        if showsGear || showsFolder {
            withAnimation(reduceMotion ? nil : .easeIn(duration: 0.22).delay(0.12)) {
                if showsGear { gearIconOpacity = 1.0 }
                if showsFolder { folderIconOpacity = 1.0 }
            }
        }

        isDockDraggingUp = false
        let targetProgress = PillState(dock: newState).progress
        if pillProgress != targetProgress || pillWidthProgress != targetProgress {
            withAnimation(reduceMotion ? nil : sheetMotion) {
                pillProgress = targetProgress
                pillWidthProgress = targetProgress
            }
        }

        if !newState.keepsSearchFieldFocused {
            DispatchQueue.main.async {
                isFocused = false
            }
        }
    }

    private func handleKeyboardWillShow(_ notification: Notification) {
        guard let info = notification.userInfo,
            let frame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
        else { return }
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
            keyboardHeight = frame.height
        }
    }

    private func handleKeyboardWillHide(_ notification: Notification) {
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
            keyboardHeight = 0
        }
    }

    var searchBarRow: some View {
        HStack(spacing: 0) {

            ZStack(alignment: .leading) {
                HStack(spacing: 6) {
                    Button {
                        Haptics.fire(.tap)
                        onCopyUrl()
                    } label: {
                        Image(systemName: "link")
                            .font(.callout.weight(.bold))
                            .foregroundStyle(palette.text.opacity(0.8))
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Copy URL")

                    HStack(spacing: 2) {
                        Button {
                            Haptics.fire(.tap)
                            onBack()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(
                                    canGoBack ? palette.text : palette.text.opacity(0.2)
                                )
                                .frame(width: 28, height: 28)
                        }
                        .disabled(!canGoBack)
                        .accessibilityLabel("Back")

                        Button {
                            Haptics.fire(.tap)
                            onForward()
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(
                                    canGoForward ? palette.text : palette.text.opacity(0.2)
                                )
                                .frame(width: 28, height: 28)
                        }
                        .disabled(!canGoForward)
                        .accessibilityLabel("Forward")
                    }
                    .padding(.horizontal, 2)
                    .clipShape(Capsule())
                }
                .frame(width: 96, alignment: .leading)
                .opacity(state == .siteSettings ? 1 : 0)
                .allowsHitTesting(state == .siteSettings)

                Button {
                    Haptics.fire(.tap)
                    onSettingsPressed()
                } label: {
                    ZStack {
                        Color.clear
                            .frame(width: magGlassSize, height: magGlassSize)
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: historyIconSize, weight: .medium))
                            .foregroundStyle(palette.text.opacity(0.6))
                            .opacity(gearIconOpacity)
                        Image(systemName: "folder.fill")
                            .font(.system(size: historyIconSize, weight: .medium))
                            .foregroundStyle(palette.text.opacity(0.6))
                            .opacity(folderIconOpacity)
                    }
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("bottombar.settings.expanded")
                .accessibilityLabel("Settings")
                .opacity(state == .siteSettings ? 0 : 1)
                .allowsHitTesting(state == .browserSettings || state == .knowledge)
            }
            .frame(width: leadingSlotWidth, height: 44, alignment: .leading)
            .clipped()
            .padding(.trailing, leadingSlotWidth > 0 ? 12 : 0)
            .modifier(
                PillEdgeRider(
                    progress: pillWidthProgress,
                    openWidth: pillOpenWidth,
                    isDockDraggingUp: isDockDraggingUp,
                    edge: .leading
                )
            )

            ZStack(alignment: .leading) {
                if isFocused && state == .search && !ghostCompletion.isEmpty {
                    HStack(spacing: 0) {
                        Text(text)
                            .displayURL()
                            .foregroundStyle(.clear)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                        Text(ghostCompletion)
                            .displayURL()
                            .foregroundStyle(palette.text)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .background(
                                Rectangle()
                                    .fill(palette.accent.opacity(0.30))
                            )
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .clipped()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(.opacity.animation(reduceMotion ? .linear(duration: 0) : .easeOut(duration: 0.05)))
                }
                TextField("Search...", text: displayBinding)
                    .accessibilityIdentifier("browser.urlField")
                    .font(.displayURL)
                    .textFieldStyle(.plain)
                    .foregroundStyle(palette.text)
                    .tint(caretActive ? palette.accent : .clear)
                    .focused($isFocused)
                    .submitLabel(.go)
                    .onSubmit {
                        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                        Haptics.fire(.tap)
                        onSubmit()
                    }
                    .lineLimit(1)
            }
            .frame(height: 44)
            .modifier(
                SearchTextRider(
                    progress: pillWidthProgress,
                    openWidth: pillOpenWidth,
                    isDockDraggingUp: isDockDraggingUp,
                    glassLeadingInset: PillState.closedWidth / 2 - magGlassSize / 2,
                    restingInset: searchTextRestingInset
                )
            )
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .named(Self.pillRowSpace)).minX
            } action: { minX in
                searchTextRestingInset = minX
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if activeRowId != "_typed" {
                    withTransaction(Transaction(animation: nil)) {
                        activeRowId = "_typed"
                    }
                }
                isFocused = true
            }

            HStack(spacing: 0) {
                ZStack {
                    Button {
                        Haptics.fire(.tap)
                        onReload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .resizable()
                            .antialiased(true)
                            .scaledToFit()
                            .font(.system(size: urlFontSize, weight: .bold))
                            .foregroundStyle(palette.text.opacity(0.8))
                            .frame(width: smallIcon, height: smallIcon)
                            .rotationEffect(.degrees(reloadRotation), anchor: .center)
                            .frame(width: 44, height: 44)
                    }
                    .matchedGeometryEffect(id: "reloadButton", in: animation, isSource: isExpanded)
                    .opacity(state == .siteSettings ? 1 : 0)
                    .allowsHitTesting(state == .siteSettings)
                    .accessibilityLabel("Reload page")

                    Button { text = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(palette.text.opacity(0.6))
                            .frame(width: 44, height: 44)
                    }
                    .opacity(state == .search && !text.isEmpty ? 1 : 0)
                    .allowsHitTesting(state == .search && !text.isEmpty)
                    .accessibilityLabel("Clear search")
                }
                .frame(
                    width: state == .siteSettings || (state == .search && !text.isEmpty) ? 44 : 0,
                    height: 44)

                Button {
                    Haptics.fire(.rigid)
                    onNewIncognitoTab?()
                } label: {
                    ZStack(alignment: .trailing) {
                        HStack(spacing: 6) {
                            if isIncognitoActive {
                                Text("Incognito")
                                    .font(.system(size: incognitoFontSize, weight: .semibold))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .transition(
                                        .asymmetric(
                                            insertion: .move(edge: .trailing)
                                                .combined(with: .opacity),
                                            removal: .move(edge: .trailing)
                                                .combined(with: .opacity)
                                        )
                                    )
                            }
                            Color.clear.frame(width: magGlassSize * 1.5, height: magGlassSize)
                        }
                        .mask(alignment: .leading) {
                            GeometryReader { geo in
                                Rectangle()
                                    .fill(.black)
                                    .frame(width: max(0, geo.size.width - (magGlassSize * 1.5 + 6)))
                            }
                        }

                        ZStack {
                            Image(systemName: "eyes")
                                .opacity(isIncognitoActive ? 0 : 1)
                                .scaleEffect(isIncognitoActive ? 0.85 : 1)
                            ClosedEyes()
                                .opacity(isIncognitoActive ? 1 : 0)
                                .scaleEffect(isIncognitoActive ? 1 : 0.85)
                        }
                        .frame(width: magGlassSize * 1.5, height: magGlassSize)
                    }
                    .font(.system(size: magGlassSize, weight: .semibold))
                    .foregroundStyle(palette.text.opacity(isIncognitoActive ? 0.95 : 0.6))
                    .padding(.horizontal, isIncognitoActive ? incognitoPadding : 0)
                    .padding(.trailing, isIncognitoActive ? incognitoPadding : 0)
                    .frame(height: 44)
                    .animation(reduceMotion ? nil : AppTheme.Motion.snappy, value: isIncognitoActive)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    isIncognitoActive ? "Switch to regular tab" : "Open incognito tab"
                )
                .opacity(showsIncognitoToggle ? 1 : 0)
                .allowsHitTesting(state == .search)
                .fixedSize(horizontal: true, vertical: false)
                .frame(width: showsIncognitoToggle ? nil : 0, alignment: .trailing)
            }
            .padding(.leading, 12)
            .modifier(
                PillEdgeRider(
                    progress: pillWidthProgress,
                    openWidth: pillOpenWidth,
                    isDockDraggingUp: isDockDraggingUp,
                    edge: .trailing
                )
            )
        }
        .padding(.leading, leadingContentInset)
        .padding(.trailing, trailingContentInset)
        .frame(height: capsuleH)
        .padding(.top, PillState.edgeGap)
        .onChange(of: isLoading) { _, loading in
            if loading {
                if !isSpinning {
                    isSpinning = true
                    triggerSpin()
                }
            } else {
                isSpinning = false
            }
        }
    }

    var searchSuggestionsArea: some View {
        suggestionsList
    }

    private var suggestionsList: some View {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasInput = !trimmed.isEmpty

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                if hasInput {
                    Color.clear
                        .frame(height: 52)
                        .id("_typed")
                    ForEach(searchSuggestions) { suggestion in
                        SearchSuggestionRow(
                            suggestion: suggestion,
                            query: trimmed,
                            onTap: { onSuggestionTap(suggestion.text) }
                        )
                        .frame(height: 52)
                        .id(suggestion.id)
                    }
                } else {
                    ForEach(searchHistoryStore.entries.prefix(3)) { entry in
                        autofillRow(
                            icon: "clock.arrow.circlepath",
                            title: entry.query,
                            query: "",
                            onTap: { onSuggestionTap(entry.query) }
                        )
                    }
                    ForEach(historyStore.entries.prefix(4)) { entry in
                        autofillURLRow(
                            url: URL(string: entry.url),
                            title: entry.title.isEmpty ? entry.url : entry.title,
                            query: "",
                            onTap: { onHistoryTap(entry.url) }
                        )
                    }
                }
            }
            .scrollTargetLayout()
            .frame(minHeight: 10)
            .transaction { $0.animation = nil }
        }
        .scrollTargetBehavior(RowSnapBehavior(rowHeight: 52))
        .scrollPosition(id: $activeRowId)
        .scrollDismissesKeyboard(.never)
        .onScrollPhaseChange { _, newPhase in
            caretActive = (newPhase == .idle)
        }
        .onChange(of: activeRowId) { oldId, newId in
            if oldId != nil && oldId != newId {
                Haptics.fire(.tap)
            }
            let isEditing = (newId != nil && newId != "_typed")
            if editingSuggestion?.wrappedValue != isEditing {
                editingSuggestion?.wrappedValue = isEditing
            }
            if let newId, newId != "_typed",
                let suggestion = searchSuggestions.first(where: { $0.id == newId }) {
                withTransaction(Transaction(animation: nil)) {
                    text = suggestion.text
                }
            }
        }
        .padding(.top, showsSearchLayout ? 0 : 12)
        .scrollContentBackground(.hidden)
        .contentMargins(
            .bottom,
            (isFocused ? keyboardHeight + 60 : 0) + (hasInput ? 500 : 0),
            for: .scrollContent
        )
    }

    @ViewBuilder
    private func autofillRow(
        icon: String,
        title: String,
        query: String,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: historyIconSize, weight: .medium))
                    .foregroundStyle(palette.text.opacity(0.6))
                    .frame(width: max(22, rowFaviconSize + 4))

                Text(autofillBolded(title, matching: query))
                    .font(.system(size: urlFontSize, weight: .bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .background(GeometryReader { _ in Color.clear })
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func autofillURLRow(
        url: URL?,
        title: String,
        query: String,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                FaviconView(url: url, size: rowFaviconSize, cornerRadius: 4)
                    .frame(width: max(22, rowFaviconSize + 4))

                Text(autofillBolded(title, matching: query))
                    .font(.system(size: urlFontSize, weight: .bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .background(GeometryReader { _ in Color.clear })
        }
        .buttonStyle(.plain)
    }

    private func recomputeGhostCompletion() {
        guard state == .search, isFocused else {
            if !ghostCompletion.isEmpty { ghostCompletion = "" }
            return
        }
        let typed = text
        let typedCount = typed.count
        guard typedCount >= 1 else {
            if !ghostCompletion.isEmpty { ghostCompletion = "" }
            return
        }

        var result = ""
        for entry in searchHistoryStore.entries {
            if entry.query.count > typedCount, entry.query.hasPrefix(typed) {
                result = String(entry.query.dropFirst(typedCount))
                break
            }
        }
        if result.isEmpty {
            for entry in historyStore.entries {
                let urlStr = entry.url
                if urlStr.count > typedCount, urlStr.hasPrefix(typed) {
                    result = String(urlStr.dropFirst(typedCount))
                    break
                }
                let stripped = stripURLChrome(urlStr, lower: urlStr.lowercased())
                if stripped.display.count > typedCount, stripped.display.hasPrefix(typed) {
                    result = String(stripped.display.dropFirst(typedCount))
                    break
                }
            }
        }

        if ghostCompletion != result { ghostCompletion = result }
    }

    private func stripURLChrome(_ url: String, lower: String) -> (display: String, lower: String) {
        if lower.hasPrefix("https://www.") {
            return (String(url.dropFirst(12)), String(lower.dropFirst(12)))
        }
        if lower.hasPrefix("http://www.") {
            return (String(url.dropFirst(11)), String(lower.dropFirst(11)))
        }
        if lower.hasPrefix("https://") {
            return (String(url.dropFirst(8)), String(lower.dropFirst(8)))
        }
        if lower.hasPrefix("http://") {
            return (String(url.dropFirst(7)), String(lower.dropFirst(7)))
        }
        return (url, lower)
    }

    private func autofillBolded(_ text: String, matching query: String) -> AttributedString {
        var result = AttributedString(text)
        guard !query.isEmpty else { return result }
        var searchRange = text.startIndex..<text.endIndex
        while let range = text.range(of: query, options: .caseInsensitive, range: searchRange) {
            if let attrRange = Range(range, in: result) {
                result[attrRange].foregroundColor = palette.accent
            }
            searchRange = range.upperBound..<text.endIndex
        }
        return result
    }

    @State private var keyboardHeight: CGFloat = 0

    private var frostedBackground: some View {
        FrostedPillBackground(
            isIncognito: palette.isIncognito,
            colorScheme: colorScheme,
            tint: palette.uiElement,
            tintOpacity: palette.isIncognito ? 0.45 : 0.65
        )
    }

    private func triggerSpin() {
        guard isSpinning else { return }

        if reduceMotion {
            return
        }

        withAnimation(.interpolatingSpring(stiffness: 100, damping: 10)) {
            reloadRotation += 360
        } completion: {
            reloadRotation = reloadRotation.truncatingRemainder(dividingBy: 360)
        }
    }

    var collapsedContent: some View {
        let sideOpacity = isTabOverlayVisible ? 0.0 : 1.0

        return HStack(spacing: 0) {
            Button(action: onTabsPressed) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "square.on.square")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(palette.text.opacity(tabCount == 0 ? 0.35 : 1.0))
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
            .disabled(tabCount == 0 || isTabOverlayVisible)
            .padding(.leading, 8)
            .opacity(sideOpacity)
            .allowsHitTesting(!isTabOverlayVisible)
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.4)
                    .onEnded { _ in
                        guard let handler = onTabsLongPress else { return }
                        Haptics.fire(.rigid)
                        handler()
                    }
            )

            Spacer()

            Button {
                if isTabOverlayVisible, let handler = onSearchPressedInTabOverlay {
                    handler()
                } else {
                    text = ""
                    state = .search
                }
            } label: {
                ZStack {
                    Color.clear
                        .frame(width: magGlassSize, height: magGlassSize)

                    Image(systemName: "arrow.clockwise")
                        .resizable()
                        .scaledToFit()
                        .font(.system(size: urlFontSize, weight: .bold))
                        .foregroundStyle(palette.text)
                        .frame(width: smallIcon, height: smallIcon)
                        .rotationEffect(.degrees(0))
                        .opacity(0)
                        .matchedGeometryEffect(
                            id: "reloadButton", in: animation, isSource: !isExpanded)
                }
                .frame(width: 80, height: 44)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("bottombar.searchOpen")
            .accessibilityLabel("Search")

            Spacer()

            Button(action: onSettingsPressed) {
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
            .allowsHitTesting(!isTabOverlayVisible)
        }
        .frame(height: 80)
        .overlay(alignment: .topTrailing) {
            KnowledgeButton {
                state = .knowledge
            }
            .padding(.trailing, 16)
            .alignmentGuide(.top) { d in d[.bottom] }
            .opacity(isTabOverlayVisible ? 0 : 1)
            .allowsHitTesting(!isTabOverlayVisible)
        }
        .animation(reduceMotion ? nil : AppTheme.Motion.micro, value: isTabOverlayVisible)
    }

    private var knowledgeContent: some View {
        KnowledgePanelView()
    }

    private var displayBinding: Binding<String> {
        Binding(
            get: {
                switch state {
                case .browserSettings:
                    return "Browser Settings"
                case .siteSettings:
                    return neaten(url: currentURL?.absoluteString ?? text)
                case .knowledge:
                    return "Knowledge"
                default:
                    return text
                }
            },
            set: { newValue in
                guard state == .search else { return }
                text = newValue
                onUserTyped?(newValue)
            }
        )
    }

    private func neaten(url: String) -> String {
        guard let urlComponents = URLComponents(string: url),
            let host = urlComponents.host
        else {
            return url.isEmpty ? "Search..." : url
        }

        var cleanHost = host
        if cleanHost.hasPrefix("www.") {
            cleanHost.removeFirst(4)
        }
        return cleanHost
    }
}

private struct SearchSuggestionRow: View {
    let suggestion: SearchSuggestion
    let query: String
    let onTap: () -> Void
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var rowFontSize: CGFloat = 20
    @ScaledMetric(relativeTo: .body) private var rowIconSize: CGFloat = 20

    @State private var cachedAttr: AttributedString = AttributedString("")

    private var fontSize: CGFloat { min(rowFontSize, 24) }
    private var iconSize: CGFloat { min(rowIconSize, 24) }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: iconSize, weight: .medium))
                    .foregroundStyle(palette.text.opacity(0.6))
                    .frame(width: max(22, iconSize + 4))

                Text(cachedAttr)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear { recomputeAttr() }
        .onChange(of: query) { recomputeAttr() }
        .onChange(of: suggestion.text) { recomputeAttr() }
    }

    private func recomputeAttr() {
        var result = AttributedString(suggestion.text)
        if !query.isEmpty {
            var searchRange = suggestion.text.startIndex..<suggestion.text.endIndex
            while let range = suggestion.text.range(of: query, options: .caseInsensitive, range: searchRange) {
                if let attrRange = Range(range, in: result) {
                    result[attrRange].foregroundColor = palette.accent
                }
                searchRange = range.upperBound..<suggestion.text.endIndex
            }
        }
        cachedAttr = result
    }
}

private struct ClosedEyesShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let eyeWidth: CGFloat = 9
        let eyeArc: CGFloat = 4
        let gap: CGFloat = 4
        let lashLen: CGFloat = 3
        let totalWidth = eyeWidth * 2 + gap
        let startX = (rect.width - totalWidth) / 2
        let baseY = rect.height / 2 + 1.5

        for i in 0..<2 {
            let leftX = startX + CGFloat(i) * (eyeWidth + gap)
            let rightX = leftX + eyeWidth

            path.move(to: CGPoint(x: leftX, y: baseY))
            path.addQuadCurve(
                to: CGPoint(x: rightX, y: baseY),
                control: CGPoint(x: leftX + eyeWidth / 2, y: baseY - eyeArc)
            )

            let outerX = (i == 0) ? leftX : rightX
            let direction: CGFloat = (i == 0) ? -1 : 1
            let lashStart = CGPoint(x: outerX, y: baseY - 0.3)
            let lashTip = CGPoint(
                x: outerX + direction * lashLen * 0.65,
                y: baseY - lashLen * 0.85
            )
            path.move(to: lashStart)
            path.addLine(to: lashTip)
        }
        return path
    }
}

private struct ClosedEyes: View {
    var body: some View {
        ClosedEyesShape()
            .stroke(style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))
            .frame(width: 24, height: 16)
            .contentShape(Rectangle())
    }
}

private struct FrostedPillBackground: View, Equatable {
    let isIncognito: Bool
    let colorScheme: ColorScheme
    let tint: Color
    let tintOpacity: Double

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
                .environment(\.colorScheme, isIncognito ? .dark : colorScheme)
            tint.opacity(tintOpacity)
        }
    }
}

private struct URLPillChrome: View, Animatable {
    let isIncognito: Bool
    let paletteUiElement: Color
    let paletteText: Color
    let colorScheme: ColorScheme
    let ambientTint: Color?
    var progress: CGFloat
    let isDockDraggingUp: Bool
    let capsuleH: CGFloat

    private var topPad: CGFloat { PillState.edgeGap }

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        GeometryReader { geo in
            let width = PillState.width(
                progress: progress,
                closedWidth: PillState.closedWidth,
                openWidth: geo.size.width,
                isDockDraggingUp: isDockDraggingUp
            )
            ZStack {
                FrostedPillBackground(
                    isIncognito: isIncognito,
                    colorScheme: colorScheme,
                    tint: paletteUiElement,
                    tintOpacity: isIncognito ? 0.45 : 0.65
                )
                .frame(width: geo.size.width, height: capsuleH)
                .mask {
                    Capsule().frame(width: width, height: capsuleH)
                }
                Group {
                    Capsule()
                        .fill((ambientTint ?? .clear).opacity(ambientTint == nil ? 0 : 0.10))
                    Capsule().stroke(paletteText.opacity(0.15), lineWidth: 1)
                    Capsule().stroke(ambientTintStroke, lineWidth: 1)
                }
                .frame(width: width, height: capsuleH)
            }
            .frame(width: geo.size.width, height: capsuleH)
            .padding(.top, topPad)
        }
        .frame(height: capsuleH + topPad)
        .allowsHitTesting(false)
    }

    private var ambientTintStroke: Color {
        guard let tint = ambientTint, !isIncognito else {
            return .clear
        }
        let opacity = ContrastForeground.isLight(UIColor(tint)) ? 0.18 : 0.35
        return tint.opacity(opacity)
    }
}

private struct ProgressRampOpacity: ViewModifier, Animatable {
    var progress: CGFloat
    let start: CGFloat
    let end: CGFloat

    init(progress: CGFloat, from start: CGFloat, to end: CGFloat) {
        self.progress = progress
        self.start = start
        self.end = end
    }

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.opacity(PillState.rampOpacity(progress: progress, from: start, to: end))
    }
}

private struct PillMask: ViewModifier, Animatable {
    var progress: CGFloat
    let openWidth: CGFloat
    let isDockDraggingUp: Bool
    let height: CGFloat
    let topInset: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.mask(alignment: .top) {
            Capsule()
                .frame(width: maskWidth, height: height)
                .padding(.top, topInset)
        }
    }

    private var maskWidth: CGFloat {
        PillState.width(
            progress: progress,
            closedWidth: PillState.closedWidth,
            openWidth: openWidth,
            isDockDraggingUp: isDockDraggingUp
        )
    }
}

private struct PillEdgeRider: ViewModifier, Animatable {
    var progress: CGFloat
    let openWidth: CGFloat
    let isDockDraggingUp: Bool
    let edge: HorizontalEdge

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.offset(x: edge == .leading ? inset : -inset)
    }

    private var inset: CGFloat {
        PillState.edgeInset(progress: progress, openWidth: openWidth, isDockDraggingUp: isDockDraggingUp)
    }
}

private struct SearchTextRider: ViewModifier, Animatable {
    var progress: CGFloat
    let openWidth: CGFloat
    let isDockDraggingUp: Bool
    let glassLeadingInset: CGFloat
    let restingInset: CGFloat

    private let trailingFadeWidth: CGFloat = 16

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .mask(alignment: .leading) {
                GeometryReader { geometry in
                    let visibleWidth = max(0, geometry.size.width - trailingEncroachment)
                    let fadeWidth = min(trailingFadeWidth, trailingEncroachment, visibleWidth)
                    HStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: fadeWidth)
                    }
                    .frame(width: visibleWidth)
                }
            }
            .offset(x: offset)
    }

    private var offset: CGFloat {
        PillState.searchTextOffset(
            progress: progress,
            openWidth: openWidth,
            glassLeadingInset: glassLeadingInset,
            restingInset: restingInset,
            isDockDraggingUp: isDockDraggingUp
        )
    }

    private var trailingEncroachment: CGFloat {
        let inset = PillState.edgeInset(progress: progress, openWidth: openWidth, isDockDraggingUp: isDockDraggingUp)
        return max(0, inset + offset)
    }
}

private struct RowSnapBehavior: ScrollTargetBehavior {
    let rowHeight: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let projectedY = target.rect.minY
        let snappedY = (projectedY / rowHeight).rounded() * rowHeight

        let maxY = max(0, context.contentSize.height - context.containerSize.height)
        let maxSnap = (maxY / rowHeight).rounded(.down) * rowHeight
        target.rect.origin.y = max(0, min(snappedY, maxSnap))
    }
}
