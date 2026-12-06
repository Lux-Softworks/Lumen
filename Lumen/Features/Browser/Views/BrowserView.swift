import SwiftUI
import UIKit

@MainActor
struct BrowserView: View {
    @StateObject private var tabManager = TabManager(createDefaultTab: false)

    @State private var incognitoActive: Bool = false

    @State private var bottomBarState: BottomBarState = .collapsed
    @State private var pendingSubmit: PendingSubmit?

    @State private var activeTabViewState: TabViewState = .fullScreen
    @State private var shrinkProgress: CGFloat = 0
    @State private var tabSelectionOrigin: CGPoint?
    @State private var tabOverlayResetToken: Int = 0
    @State private var pendingShrinkBelowId: UUID?

    @State private var webViewReady = true
    @State private var coverFinished = false
    @State private var pageCommitted = false
    @State private var showNavigationCover = false

    @State private var topBarOffset: CGFloat = 47
    @State private var scrollDownAccumulator: CGFloat = 0

    @State private var urlText: String = ""
    @State private var editingSuggestion: Bool = false
    @State private var sessionSuggestions: [SearchSuggestion] = []
    @State private var suggestionFetchTask: Task<Void, Never>?

    @State private var isAddressBarFocused: Bool = false
    @State private var addressBarUnfocusRequest = 0

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isTransitioning: Bool { activeTabViewState.isTransitioning }
    private var activeTab: Tab? { tabManager.activeTab }

    private func syncIncognitoToActiveTab() {
        let next = activeTab?.isIncognito ?? false
        guard next != incognitoActive else { return }

        if tabManager.tabs.isEmpty {
            return
        }

        Haptics.fire(.rigid)
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            incognitoActive = next
        }
    }

    private var pageReadyToken: Int {
        activeTab?.viewModel.pageReadyToken ?? 0
    }

    private var firstPaintToken: Int {
        activeTab?.viewModel.firstPaintToken ?? 0
    }

    private var isActiveTabLoading: Bool {
        activeTab?.viewModel.isLoading ?? false
    }

    private var activeTabProgress: Double {
        activeTab?.viewModel.estimatedProgress ?? 0
    }

    private var urlBinding: Binding<String> {
        Binding(
            get: { activeTab?.viewModel.urlString ?? urlText },
            set: { val in
                urlText = val
                activeTab?.viewModel.urlString = val
            }
        )
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        let clampedT = max(0, min(t, 1))
        return a + (b - a) * clampedT
    }

    private func getStatusBarHeight(_ geometry: GeometryProxy) -> CGFloat {
        let top = geometry.safeAreaInsets.top
        return top > 0 ? top : 44
    }

    private func updateState(_ action: @escaping () -> Void) {
        DispatchQueue.main.async {
            action()
        }
    }

    private func commitScrollUpdate(
        newTopBarOffset: CGFloat,
        newBottomBarState: BottomBarState,
        newAccumulator: CGFloat
    ) {
        let topChanged = newTopBarOffset != topBarOffset
        let barChanged = newBottomBarState != bottomBarState
        let accChanged = newAccumulator != scrollDownAccumulator

        guard topChanged || barChanged || accChanged else { return }

        DispatchQueue.main.async {
            if accChanged {
                scrollDownAccumulator = newAccumulator
            }
            if topChanged || barChanged {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                    if topChanged { topBarOffset = newTopBarOffset }
                    if barChanged { bottomBarState = newBottomBarState }
                }
            }
        }
    }

    private func fetchSessionSuggestions(for query: String) {
        suggestionFetchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty || trimmed.hasPrefix("http") {
            sessionSuggestions = []
            return
        }
        let settings = BrowserSettings.shared
        let engine = settings.searchEngine
        let isEnabled = settings.searchSuggestions
        let isIncognito = incognitoActive || activeTab?.isIncognito == true

        guard
            SearchSuggestionService.requestURL(
                for: trimmed, engine: engine, isIncognito: isIncognito, isEnabled: isEnabled
            ) != nil
        else {
            sessionSuggestions = []
            return
        }

        suggestionFetchTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            do {
                let web = try await SearchSuggestionService.shared.fetchSuggestions(
                    for: trimmed, engine: engine, isIncognito: isIncognito, isEnabled: isEnabled
                )
                guard !Task.isCancelled else { return }
                sessionSuggestions = web
            } catch {
                sessionSuggestions = []
            }
        }
    }

    private var currentPageThemeUIColor: UIColor? {
        guard !incognitoActive else { return nil }
        return activeTab?.viewModel.themeColor
    }

    private var currentPageThemeColor: Color? {
        currentPageThemeUIColor.map { Color(uiColor: $0) }
    }

    var body: some View {
        let activePalette: ActivePalette = incognitoActive ? .incognito : .standard
        let pageColor = currentPageThemeColor
        let ambient = AmbientPalette.make(themeColor: pageColor, palette: activePalette)

        return
            content
            .environment(\.palette, activePalette)
            .environment(\.pageThemeColor, pageColor)
            .environment(\.ambientPalette, ambient)
            .transaction(value: pageColor) { txn in
                if !reduceMotion {
                    txn.animation = PremiumTokens.themeColorTween
                }
            }
            .ignoresSafeArea()
            .modifier(
                NavigationCoverChangeHandlers(
                    showNavigationCover: $showNavigationCover,
                    coverFinished: $coverFinished,
                    pageCommitted: $pageCommitted,
                    webViewReady: $webViewReady,
                    onFadeIn: fadeInWebView
                ))
            .modifier(
                PageLoadHandlers(
                    pageReadyToken: pageReadyToken,
                    firstPaintToken: firstPaintToken,
                    isActiveTabLoading: isActiveTabLoading,
                    activeTabProgress: activeTabProgress,
                    webViewReady: $webViewReady,
                    coverFinished: coverFinished,
                    pageCommitted: $pageCommitted,
                    bottomBarState: $bottomBarState,
                    onFadeIn: fadeInWebView
                ))
            .applyTabManagerHandlers(
                tabManager: tabManager,
                activeTabViewState: $activeTabViewState,
                shrinkProgress: $shrinkProgress,
                webViewReady: $webViewReady,
                bottomBarState: $bottomBarState
            )
            .applyActiveTabChangedHandlers(
                tabManager: tabManager,
                activeTabViewState: $activeTabViewState,
                bottomBarState: $bottomBarState,
                webViewReady: $webViewReady,
                addressBarUnfocusRequest: $addressBarUnfocusRequest
            )
            .onChange(of: tabManager.activeTabId) { syncIncognitoToActiveTab() }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background || newPhase == .inactive {
                    SearchHistoryStore.shared.flush()
                }

                ClearHistoryOnClose.handle(newPhase, isEnabled: BrowserSettings.shared.clearHistoryOnClose)
            }
            .onChange(of: tabManager.tabs.count) { old, new in
                guard new < old else { return }
                urlText = ""
                activeTab?.viewModel.urlString = ""
            }
            .onChange(of: urlText) { _, newValue in
                if newValue.isEmpty {
                    sessionSuggestions = []
                }
            }
            .onOpenURL { url in
                tabManager.openExternalURL(url)
            }
            .onAppear {
                wireDownloadHandler()
                HistoryStore.shared.loadIfNeeded()
                SearchHistoryStore.shared.loadIfNeeded()
                beginLaunchSequence()
            }
    }

    private var content: some View {
        GeometryReader { geometry in
            mainContent(geometry: geometry)
        }
    }

    @ViewBuilder
    private func mainContent(geometry: GeometryProxy) -> some View {
        let isDockModal = DockVoiceOver.isModal(bottomBarState)
        ZStack(alignment: .top) {
            backgroundLayer(geometry: geometry)
                .accessibilityHidden(isDockModal)
                .zIndex(0)
            tabOverlayLayer()
                .accessibilityHidden(isDockModal)
                .zIndex(1)
            activeTabLayer(geometry: geometry)
                .accessibilityHidden(isDockModal)
                .zIndex(1.5)
            transitionLayer(geometry: geometry)
                .accessibilityHidden(isDockModal)
                .zIndex(2)
            knowledgeIndicatorLayer(geometry: geometry)
                .accessibilityHidden(isDockModal)
                .zIndex(9)
            bottomBarLayer(geometry: geometry)
                .zIndex(11)
        }
    }

    @ViewBuilder
    private func backgroundLayer(geometry: GeometryProxy) -> some View {
        VibrantBackground(size: geometry.size, isIncognito: incognitoActive)
    }

    @ViewBuilder
    private func tabOverlayLayer() -> some View {
        let opacity: Double = {
            if tabManager.tabs.isEmpty { return 0 }
            switch activeTabViewState {
            case .shrinking:
                return 1
            case .expanding:
                return 1
            case .shrunk:
                return 1
            case .fullScreen:
                return 0
            }
        }()

        TabOverlayView(
            tabManager: tabManager,
            hiddenTabId: (activeTabViewState == .fullScreen || activeTabViewState.isTransitioning)
                ? activeTab?.id : nil,
            shrinkProgress: shrinkProgress,
            resetToken: tabOverlayResetToken,
            pendingShrinkBelowId: pendingShrinkBelowId,
            onSelectTab: { id, origin in handleSelectTab(id: id, origin: origin) }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .opacity(opacity)
        .allowsHitTesting(!activeTabViewState.isTransitioning)
    }

    @ViewBuilder
    private func activeTabLayer(geometry: GeometryProxy) -> some View {
        let isFullScreen = activeTabViewState == .fullScreen
        let tabsEmpty = tabManager.tabs.isEmpty

        ZStack {
            if let tab = activeTab {
                (tab.themeColor.map { Color(uiColor: $0) } ?? Color.black)
                    .ignoresSafeArea()

                let showLive = isFullScreen && webViewReady
                liveWebView(tab: tab, geometry: geometry)
                    .opacity(showLive ? 1 : 0)
                    .dynamicTypeSize(.large)
            } else if tabsEmpty && bottomBarState == .submittingSearch {
                Color.black
                    .ignoresSafeArea()
            } else if tabsEmpty {
                HomeHeroView()
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .opacity(isFullScreen || tabsEmpty ? 1 : 0)
    }

    @ViewBuilder
    private func transitionLayer(geometry: GeometryProxy) -> some View {
        let opacity: Double = {
            guard activeTab != nil else { return 0 }
            switch activeTabViewState {
            case .shrinking:
                return 1
            case .expanding:
                return 1
            case .shrunk:
                return 0
            case .fullScreen:
                return 0
            }
        }()

        ZStack(alignment: .top) {
            transitionOverlay(geometry: geometry, progress: shrinkProgress)
        }
        .opacity(opacity)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func bottomBarLayer(geometry: GeometryProxy) -> some View {
        bottomBar()
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(activeTabViewState != .expanding)
    }

    @ViewBuilder
    private func knowledgeIndicatorLayer(geometry: GeometryProxy) -> some View {
        KnowledgeCaptureIndicator()
            .padding(.top, getStatusBarHeight(geometry) + 8)
            .padding(.trailing, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .allowsHitTesting(false)
    }

    private func beginLaunchSequence() {
        withTransaction(Transaction(animation: nil)) {
            bottomBarState = reduceMotion ? .search : .launchPeek
        }
    }

    @ViewBuilder
    private func liveWebView(tab: Tab, geometry: GeometryProxy) -> some View {
        HardenedWebView(
            viewModel: tab.viewModel,
            bottomInset: (bottomBarState == .launchPeek || bottomBarState == .search
                || bottomBarState == .browserSettings || bottomBarState == .siteSettings
                || bottomBarState == .knowledge)
                ? 0 : (bottomBarState == .hidden ? 20 : 80),
            safeAreaTop: getStatusBarHeight(geometry)
        )
        .id(tab.id)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.all)
        .allowsHitTesting(activeTabViewState == .fullScreen && webViewReady)
        .disabled(activeTabViewState != .fullScreen || !webViewReady)
        .onAppear {
            let statusBarHeight = getStatusBarHeight(geometry)
            topBarOffset = statusBarHeight
            scrollDownAccumulator = 0

            tab.viewModel.onScrollUpdate = { offset, delta, contentHeight, frameHeight in
                guard bottomBarState == .collapsed || bottomBarState == .hidden else { return }

                let maxScroll = contentHeight - frameHeight
                let statusBarHeight = getStatusBarHeight(geometry)

                var newTopBarOffset = topBarOffset
                var newBottomBarState = bottomBarState
                var newAccumulator = scrollDownAccumulator

                if offset < 100 {
                    newAccumulator = 0
                    if topBarOffset != statusBarHeight || bottomBarState == .hidden {
                        newTopBarOffset = statusBarHeight
                        newBottomBarState = .collapsed
                    }
                    if offset <= 0 {
                        commitScrollUpdate(
                            newTopBarOffset: newTopBarOffset,
                            newBottomBarState: newBottomBarState,
                            newAccumulator: newAccumulator
                        )
                        return
                    }
                }

                if contentHeight > 0 && offset >= maxScroll - 5 {
                    newAccumulator = 0
                    commitScrollUpdate(
                        newTopBarOffset: newTopBarOffset,
                        newBottomBarState: newBottomBarState,
                        newAccumulator: newAccumulator
                    )
                    return
                }

                if delta > 3 && offset > 30 && topBarOffset != 0 {
                    newTopBarOffset = 0
                } else if delta < -5 && topBarOffset == 0 {
                    newTopBarOffset = statusBarHeight
                }

                if delta > 3 {
                    newAccumulator = min(scrollDownAccumulator + delta, 300)
                    if newAccumulator > 120 && bottomBarState == .collapsed {
                        newBottomBarState = .hidden
                    }
                } else if delta < -10 {
                    newAccumulator = 0
                    if bottomBarState == .hidden {
                        newBottomBarState = .collapsed
                    }
                }

                commitScrollUpdate(
                    newTopBarOffset: newTopBarOffset,
                    newBottomBarState: newBottomBarState,
                    newAccumulator: newAccumulator
                )
            }
        }
        .onDisappear {
            tab.viewModel.onScrollUpdate = nil
        }
        .onChange(of: tab.viewModel.pageReadyToken) {
            updateState { scrollDownAccumulator = 0 }
            updateState {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                    topBarOffset = getStatusBarHeight(geometry)
                    let currentURL = tab.viewModel.currentURL?.absoluteString ?? ""
                    let isBlank = currentURL.isEmpty || currentURL == "about:blank"

                    if !isBlank && bottomBarState != .search && bottomBarState != .browserSettings
                        && bottomBarState != .siteSettings && bottomBarState != .knowledge {
                        bottomBarState = .collapsed
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func transitionOverlay(geometry: GeometryProxy, progress: CGFloat) -> some View {
        let toolbarHeight: CGFloat = 80
        let baseTargetScale: CGFloat = 0.69
        let isMultiTab = tabManager.tabs.count > 1
        let targetScale: CGFloat = isMultiTab ? baseTargetScale * 1.02 : baseTargetScale
        let cornerRadius: CGFloat = 16
        let headerHeight: CGFloat = 36

        let toolbarYPosition = geometry.size.height - toolbarHeight
        let cardHeight = min(geometry.size.height * targetScale, toolbarYPosition)
        let headerSpace = max(0, (toolbarYPosition - cardHeight) / 2)
        let cardCenterY = headerSpace + cardHeight / 2

        let centerX = geometry.size.width / 2
        let originX = tabSelectionOrigin?.x ?? centerX
        let originY = tabSelectionOrigin?.y ?? cardCenterY

        let currentX = lerp(centerX, originX, progress)
        let currentY = lerp(geometry.size.height / 2, originY, progress)
        let currentScale = lerp(1.0, targetScale, progress)
        let lerpCornerRadius = lerp(0, cornerRadius / targetScale, progress)

        let currentCardWidth = geometry.size.width * currentScale
        let currentCardHeight = geometry.size.height * currentScale
        let cardTopEdgeY = currentY - (currentCardHeight / 2)

        let currentHeaderTranslate = lerp(0, headerHeight / baseTargetScale, progress)
        let headerSlotHeight = lerp(
            getStatusBarHeight(geometry), headerHeight / baseTargetScale, progress)

        let titleOpacity: CGFloat = {
            switch activeTabViewState {
            case .shrinking:
                return isMultiTab ? lerp(1, 0, progress) : min(1, max(0, progress * 5))
            case .expanding:
                return lerp(1, 0, progress)
            default:
                return 0
            }
        }()

        ZStack(alignment: .top) {
            if let tab = activeTab {
                tabHeaderContent(tab: tab, textOpacity: titleOpacity)
                    .padding(.horizontal, 10)
                    .frame(width: currentCardWidth, height: headerHeight)
                    .position(x: currentX, y: cardTopEdgeY + (headerHeight / 2) - 2)
                    .zIndex(1)
            }

            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    Color.clear
                        .frame(height: headerSlotHeight)
                        .frame(maxWidth: .infinity)

                    headerStripColor(tab: activeTab)
                        .clipShape(
                            UnevenRoundedRectangle(
                                cornerRadii: .init(
                                    topLeading: lerpCornerRadius,
                                    bottomLeading: 0,
                                    bottomTrailing: 0,
                                    topTrailing: lerpCornerRadius
                                ),
                                style: .continuous
                            )
                        )
                        .offset(y: currentHeaderTranslate)
                }

                ZStack {
                    if let tab = activeTab, let snapshot = tab.snapshot {
                        Image(uiImage: snapshot)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color(white: 0.08)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(
                    UnevenRoundedRectangle(
                        cornerRadii: .init(
                            topLeading: lerpCornerRadius,
                            bottomLeading: lerpCornerRadius,
                            bottomTrailing: lerpCornerRadius,
                            topTrailing: lerpCornerRadius
                        ),
                        style: .continuous
                    )
                )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .scaleEffect(currentScale, anchor: .center)
            .position(x: currentX, y: currentY)
            .zIndex(2)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func tabHeaderContent(tab: Tab, textOpacity: CGFloat = 1) -> some View {
        TabHeaderLabel(
            title: tab.title,
            url: tab.viewModel.currentURL ?? tab.url,
            isIncognito: tab.isIncognito,
            textOpacity: textOpacity,
            iconSize: 20,
            contrastBackground: tab.themeColor
        )
    }

    @ViewBuilder
    private func headerStripColor(tab: Tab?) -> some View {
        if let themeColor = tab?.viewModel.themeColor {
            Color(themeColor)
        } else {
            Color.clear
        }
    }

    private func bottomBar() -> some View {
        let viewModel = activeTab?.viewModel
        
        return DockRepresentable(
            inputs: dockInputs(viewModel: viewModel),
            callbacks: dockCallbacks(viewModel: viewModel)
        )
        .environment(\.openKnowledgeSource, handleOpenKnowledgeSource)
        .ignoresSafeArea()
    }

    private func dockInputs(viewModel: BrowserViewModel?) -> DockInputs {
        DockInputs(
            state: bottomBarState,
            text: urlBinding.wrappedValue,
            isLoading: viewModel?.isLoading ?? false,
            progress: viewModel?.estimatedProgress ?? 0,
            searchSuggestions: sessionSuggestions,
            currentURL: viewModel?.currentURL,
            tabCount: tabManager.tabs.count,
            isTabOverlayVisible: activeTabViewState != .fullScreen && !tabManager.tabs.isEmpty,
            canGoBack: viewModel?.canGoBack ?? false,
            canGoForward: viewModel?.canGoForward ?? false,
            isIncognitoActive: incognitoActive,
            surfaceOpacity: bottomBarState == .search
                ? 1
                : Double(max(0, min(1, 1 - shrinkProgress))),
            isNavigationCoverVisible: showNavigationCover,
            ambientTint: currentPageThemeUIColor,
            unfocusRequest: addressBarUnfocusRequest,
            settings: dockSettingsInputs(viewModel: viewModel)
        )
    }

    private func dockSettingsInputs(viewModel: BrowserViewModel?) -> DockSettingsInputs {
        DockSettingsInputs(
            trackerCount: viewModel?.blockedTrackersCount ?? 0,
            initialZoom: viewModel?.currentZoomPercent ?? 100,
            initialDesktopMode: viewModel?.isDesktopMode ?? false,
            onFindOnPage: {
                viewModel?.activateFindOnPage()
            },
            onShare: {
                guard let url = viewModel?.currentURL else { return }
                presentShareSheet(for: url)
            },
            onZoomChanged: { percent in
                viewModel?.applyZoom(percent)
            },
            onRequestDesktopSite: { isDesktop in
                viewModel?.setDesktopMode(isDesktop)
            },
            onReloadPage: {
                viewModel?.reload()
            },
            onNavigate: { url in
                viewModel?.navigate(to: url)
                bottomBarState = .collapsed
            }
        )
    }

    private func dockCallbacks(viewModel: BrowserViewModel?) -> DockCallbacks {
        DockCallbacks(
            onRequestState: { state in
                withTransaction(Transaction(animation: nil)) {
                    bottomBarState = state
                }
            },
            onTextChange: { text in
                urlBinding.wrappedValue = text
            },
            onFocusChange: { isFocused in
                isAddressBarFocused = isFocused
            },
            onSubmitSwap: handleSubmitSwap,
            onHaptic: { haptic in
                Haptics.fire(Self.hapticsEvent(for: haptic))
            },
            onTabsPressed: handleTabsPressed,
            onTabsLongPress: {
                guard activeTabViewState == .fullScreen else { return }
                tabManager.reopenLastClosed()
            },
            onSettingsPressed: handleSettingsPressed,
            onSubmit: { handleSubmit() },
            onHistoryTap: { url in handleHistoryTap(url: url) },
            onSearchPressedInTabOverlay: handleSearchFromCarousel,
            onCopyUrl: handleCopyUrl,
            onReload: { viewModel?.reload() },
            onBack: { viewModel?.goBack() },
            onForward: { viewModel?.goForward() },
            onSuggestionTap: { suggestion in
                handleSubmit(queryOverride: suggestion, recordHistory: false)
            },
            onNewIncognitoTab: handleNewIncognitoTab,
            onEditingSuggestionChange: { isEditing in
                editingSuggestion = isEditing
            },
            onUserTyped: { typed in
                fetchSessionSuggestions(for: typed)
            }
        )
    }

    private static func hapticsEvent(for haptic: DockHaptic) -> HapticsEvent {
        switch haptic {
        case .snap: return .snap
        case .soft: return .soft
        case .tap: return .tap
        case .rigid: return .rigid
        }
    }

    private func presentShareSheet(for url: URL) {
        let activityController = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let rootController = scene.keyWindow?.rootViewController {
            rootController.present(activityController, animated: true)
        }
    }

    private func handleOpenKnowledgeSource(_ url: URL) {
        tabManager.newTab()
        tabManager.activeTab?.viewModel.loadURL(url)
        bottomBarState = .collapsed
    }

    private func wireDownloadHandler() {
        if #available(iOS 14.5, *) {
            DownloadHandler.onDownloadComplete = { [weak tabManager] fileURL in
                guard let tabManager else { return }
                Task { @MainActor in
                    let incognito = tabManager.activeTab?.isIncognito ?? false
                    tabManager.newTab(incognito: incognito)
                    tabManager.activeTab?.viewModel.loadURL(fileURL)
                }
            }
        }
    }

    private func handleNewIncognitoTab() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
            incognitoActive.toggle()
        }
    }

    private func handleTabsPressed() {
        guard !isTransitioning else { return }
        guard let activeTab = activeTab else { return }
        guard activeTabViewState == .fullScreen else { return }

        Task { @MainActor in
            let image = await activeTab.viewModel.captureSnapshot()

            guard self.activeTabViewState == .fullScreen else { return }

            if let image {
                activeTab.snapshot = image
            }

            var setup = Transaction(animation: nil)
            setup.disablesAnimations = true
            withTransaction(setup) {
                if tabManager.tabs.count > 1, let below = tabManager.tabBelowActive {
                    pendingShrinkBelowId = below.id
                    tabSelectionOrigin = computeRightLandingPoint()
                } else {
                    pendingShrinkBelowId = nil
                    tabSelectionOrigin = nil
                }
                activeTabViewState = .shrinking
            }

            withAnimation(reduceMotion ? nil : .timingCurve(0.32, 0.72, 0, 1, duration: 0.35)) {
                self.shrinkProgress = 1.0
            } completion: {
                var done = Transaction(animation: nil)
                done.disablesAnimations = true
                withTransaction(done) {
                    self.activeTabViewState = .shrunk
                    self.pendingShrinkBelowId = nil
                }
            }
        }
    }

    private func computeRightLandingPoint() -> CGPoint {
        let screen = UIScreen.main.bounds.size
        let toolbarHeight: CGFloat = 80
        let targetScale: CGFloat = 0.69
        let toolbarYPosition = screen.height - toolbarHeight
        let cardHeight = min(screen.height * targetScale, toolbarYPosition)
        let headerSpace = max(0, (toolbarYPosition - cardHeight) / 2)
        let cardCenterY = headerSpace + cardHeight / 2
        let centerX = screen.width / 2
        let cardWidth = screen.width * targetScale
        let landingX = centerX + cardWidth * 0.90
        return CGPoint(x: landingX, y: cardCenterY)
    }

    private func handleSelectTab(id: UUID, origin: CGPoint? = nil) {
        guard !isTransitioning else { return }
        guard activeTabViewState == .shrunk else { return }
        guard tabManager.tabs.contains(where: { $0.id == id }) else { return }

        var setup = Transaction(animation: nil)
        setup.disablesAnimations = true
        withTransaction(setup) {
            tabSelectionOrigin = origin
            tabManager.switchTab(id: id)
            activeTabViewState = .expanding
        }

        withAnimation(reduceMotion ? nil : .timingCurve(0.32, 0.72, 0, 1, duration: 0.35)) {
            self.shrinkProgress = 0.0
        } completion: {
            var done = Transaction(animation: nil)
            done.disablesAnimations = true
            withTransaction(done) {
                self.tabManager.moveActiveTabToTop()
                self.activeTabViewState = .fullScreen
                self.webViewReady = true
                self.tabSelectionOrigin = nil
                self.tabOverlayResetToken &+= 1
            }
        }
    }

    private func handleSearchFromCarousel() {
        guard !isTransitioning else { return }
        withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
            bottomBarState = .search
        }
    }

    private func handleSettingsPressed() {
        withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
            if bottomBarState == .browserSettings || bottomBarState == .siteSettings {
                bottomBarState = .collapsed
            } else {
                if activeTabViewState != .fullScreen {
                    bottomBarState = .browserSettings
                } else if let url = activeTab?.viewModel.currentURL,
                    !url.absoluteString.isEmpty,
                    url.absoluteString != "about:blank" {
                    bottomBarState = .siteSettings
                } else {
                    bottomBarState = .browserSettings
                }
            }
        }
    }

    private func handleSubmit(queryOverride: String? = nil, recordHistory: Bool = true) {
        let query = queryOverride ?? urlBinding.wrappedValue
        let tabsEmpty = tabManager.tabs.isEmpty
        let currentURLString = activeTab?.viewModel.currentURL?.absoluteString
        let hasValidPage =
            !tabsEmpty && (currentURLString != nil) && (currentURLString != "about:blank")

        addressBarUnfocusRequest += 1
        urlText = query

        if recordHistory {
            recordSearchQueryIfNeeded(query)
        }

        if activeTabViewState != .fullScreen {
            withTransaction(Transaction(animation: nil)) {
                activeTabViewState = .fullScreen
                shrinkProgress = 0
            }
        }

        beginNavigation()
        bottomBarState = .submittingSearch
        webViewReady = false
        pendingSubmit = PendingSubmit(query: query, tabsEmpty: tabsEmpty, hasValidPage: hasValidPage)
    }

    private func handleSubmitSwap() {
        withTransaction(Transaction(animation: nil)) {
            bottomBarState = .collapsed
        }
        
        guard let submit = pendingSubmit else { return }
        pendingSubmit = nil

        Task { @MainActor in
            let replacesTab = submit.tabsEmpty || submit.hasValidPage

            if replacesTab, let oldTab = activeTab {
                let image = await oldTab.viewModel.captureSnapshot()
                if let image { oldTab.snapshot = image }
            }

            if replacesTab {
                tabManager.newTab(incognito: incognitoActive)
            }

            activeTab?.viewModel.urlString = submit.query
            activeTabViewState = .fullScreen
            shrinkProgress = 0
            let tabToLoad = activeTab

            if submit.tabsEmpty {
                coverFinished = true
            }

            await tabToLoad?.viewModel.processUserInput(submit.query)
        }
    }

    private func handleHistoryTap(url: String) {
        handleSubmit(queryOverride: url)
    }

    private func recordSearchQueryIfNeeded(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, !incognitoActive else { return }
        if looksLikeURL(trimmed) { return }
        SearchHistoryStore.shared.record(query: trimmed, isIncognito: incognitoActive)
    }

    private func looksLikeURL(_ s: String) -> Bool {
        guard !s.contains(" ") else { return false }
        if let parsed = URL(string: s), parsed.scheme != nil,
            parsed.host != nil || parsed.scheme == "about" {
            return true
        }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ".-/_~"))
        guard s.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return false }
        let host = s.split(separator: "/", maxSplits: 1).first.map(String.init) ?? s
        let parts = host.split(separator: ".")
        guard parts.count >= 2, let tld = parts.last else { return false }
        return tld.count >= 2 && tld.count <= 24 && tld.allSatisfy { $0.isLetter }
    }

    private func handleCopyUrl() {
        if let validURL = activeTab?.viewModel.currentURL?.absoluteString,
            !validURL.isEmpty, validURL != "about:blank" {
            UIPasteboard.general.string = validURL
        } else {
            UIPasteboard.general.string = urlText
        }
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
            bottomBarState = .collapsed
        }
    }

    private func beginNavigation() {
        coverFinished = false
        pageCommitted = false
        webViewReady = false
        triggerNavigationCover()
    }

    private func triggerNavigationCover() {
        showNavigationCover = true
    }

    private func fadeInWebView() {
        updateState {
            withTransaction(Transaction(animation: nil)) {
                webViewReady = true
            }
        }
    }

}

private struct PendingSubmit {
    let query: String
    let tabsEmpty: Bool
    let hasValidPage: Bool
}

private struct NavigationCoverChangeHandlers: ViewModifier {
    @Binding var showNavigationCover: Bool
    @Binding var coverFinished: Bool
    @Binding var pageCommitted: Bool
    @Binding var webViewReady: Bool
    var onFadeIn: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .onChange(of: webViewReady) { _, ready in
                guard ready && showNavigationCover else { return }
                showNavigationCover = false
                coverFinished = true
            }
    }
}

private struct PageLoadHandlers: ViewModifier {
    let pageReadyToken: Int
    let firstPaintToken: Int
    let isActiveTabLoading: Bool
    let activeTabProgress: Double
    @Binding var webViewReady: Bool
    let coverFinished: Bool
    @Binding var pageCommitted: Bool
    @Binding var bottomBarState: BottomBarState
    var onFadeIn: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .onChange(of: pageReadyToken) {
                pageCommitted = true
                if bottomBarState == .hidden {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.2)) {
                        bottomBarState = .collapsed
                    }
                }
                if !webViewReady {
                    onFadeIn()
                }
            }
            .onChange(of: firstPaintToken) {
                guard !webViewReady else { return }
                onFadeIn()
            }
            .onChange(of: isActiveTabLoading) { _, isLoading in
                guard bottomBarState != .submittingSearch else { return }

                if !isLoading && activeTabProgress >= 0.99 && !webViewReady {
                    pageCommitted = true
                }
            }
            .onChange(of: activeTabProgress) { _, progress in
                guard bottomBarState != .submittingSearch else { return }

                if progress >= 0.99 && !isActiveTabLoading && !webViewReady {
                    pageCommitted = true
                }
            }
            .onChange(of: coverFinished) { _, finished in
                guard finished && pageCommitted && !webViewReady else { return }
                guard bottomBarState != .submittingSearch else { return }
                onFadeIn()
            }
    }
}

private struct TabManagerHandlers: ViewModifier {
    let tabManager: TabManager
    @Binding var activeTabViewState: TabViewState
    @Binding var shrinkProgress: CGFloat
    @Binding var webViewReady: Bool
    @Binding var bottomBarState: BottomBarState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .onChange(of: tabManager.tabs.isEmpty) { _, isEmpty in
                if isEmpty {
                    DispatchQueue.main.async {
                        activeTabViewState = .fullScreen
                        shrinkProgress = 0
                        webViewReady = true
                    }
                }
            }
    }
}

private struct ActiveTabChangedHandlers: ViewModifier {
    let tabManager: TabManager
    @Binding var activeTabViewState: TabViewState
    @Binding var bottomBarState: BottomBarState
    @Binding var webViewReady: Bool
    @Binding var addressBarUnfocusRequest: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .onChange(of: tabManager.activeTabId) { _, newId in
                if !tabManager.tabs.isEmpty {
                    DispatchQueue.main.async {
                        addressBarUnfocusRequest += 1
                    }
                }

                if bottomBarState == .submittingSearch { return }

                if activeTabViewState == .shrunk || activeTabViewState == .expanding {
                    return
                }

                guard let newTab = tabManager.tabs.first(where: { $0.id == newId }) else {
                    if !tabManager.tabs.isEmpty {
                        DispatchQueue.main.async {
                            withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) { bottomBarState = .search }
                        }
                    }
                    return
                }

                let hasValidURL = newTab.viewModel.currentURL != nil
                let isActivelyLoading = newTab.viewModel.isLoading
                let hasPendingURL = !newTab.viewModel.urlString.isEmpty

                if hasValidURL || isActivelyLoading || hasPendingURL {
                    DispatchQueue.main.async {
                        webViewReady = true
                        bottomBarState = .collapsed
                    }
                } else {
                    bottomBarState = .search
                }
            }
    }
}

extension View {
    fileprivate func applyTabManagerHandlers(
        tabManager: TabManager,
        activeTabViewState: Binding<TabViewState>,
        shrinkProgress: Binding<CGFloat>,
        webViewReady: Binding<Bool>,
        bottomBarState: Binding<BottomBarState>
    ) -> some View {
        modifier(
            TabManagerHandlers(
                tabManager: tabManager,
                activeTabViewState: activeTabViewState,
                shrinkProgress: shrinkProgress,
                webViewReady: webViewReady,
                bottomBarState: bottomBarState
            ))
    }

    fileprivate func applyActiveTabChangedHandlers(
        tabManager: TabManager,
        activeTabViewState: Binding<TabViewState>,
        bottomBarState: Binding<BottomBarState>,
        webViewReady: Binding<Bool>,
        addressBarUnfocusRequest: Binding<Int>
    ) -> some View {
        modifier(
            ActiveTabChangedHandlers(
                tabManager: tabManager,
                activeTabViewState: activeTabViewState,
                bottomBarState: bottomBarState,
                webViewReady: webViewReady,
                addressBarUnfocusRequest: addressBarUnfocusRequest
            ))
    }
}

#Preview {
    BrowserView()
}
