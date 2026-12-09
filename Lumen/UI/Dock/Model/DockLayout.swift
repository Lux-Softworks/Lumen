import Foundation

nonisolated struct DockGeometry: Equatable, Sendable {
    let screenWidth: Double
    let screenHeight: Double
    let magGlassSize: Double
    var sheetCurve: DockCurve = .sheet
    var keyboardHeight: Double?

    var rowWidth: Double { screenWidth - 2 * DockLayout.horizontalPadding }
}

nonisolated struct DockTrailingContent: Equatable, Sendable {
    let hasText: Bool
    let incognitoLabelShare: Double

    static let empty = DockTrailingContent(hasText: false, incognitoLabelShare: 0)
}

nonisolated enum DockLayout {
    static let collapsedHeight: Double = 80
    static let hiddenHeight: Double = 20
    static let overscroll: Double = 600
    static let raisedCornerRadius = Double(PillState.edgeGap + PillState.height / 2)
    static let launchPeekRatio: Double = 0.30
    static let searchRatio: Double = 0.67
    static let knowledgeRatio: Double = 0.9
    static let searchClearanceAboveKeyboard: Double = 235
    static let horizontalPadding: Double = 16

    private static let leadingSlotGap: Double = 12
    private static let searchTextEdgeInset: Double = 20
    private static let incognitoToggleEdgeInset: Double = 18
    private static let settingsButtonWidth: Double = 44
    private static let settingsGlyphWidth = Double(DockScaledSize.historyIcon.base)
    private static let siteLinkButtonWidth: Double = 28
    private static let siteLinkGlyphWidth: Double = 16
    private static let reloadGlyphWidth: Double = 18
    private static let trailingContentChannels: [DockChannel] = [.clearAlpha, .fieldTrailingReserve]

    static func visibleHeight(for state: DockState, screenHeight: Double) -> Double {
        switch state {
        case .hidden: hiddenHeight
        case .collapsed: collapsedHeight
        case .launchPeek: launchPeekRatio * screenHeight
        case .search, .browserSettings, .siteSettings: searchRatio * screenHeight
        case .knowledge: knowledgeRatio * screenHeight
        case .submittingSearch: screenHeight
        }
    }

    static func sheetHeight(for state: DockState, geometry: DockGeometry) -> Double {
        let restingHeight = visibleHeight(for: state, screenHeight: geometry.screenHeight)

        guard state == .search, let keyboardHeight = geometry.keyboardHeight, keyboardHeight > 0 else {
            return restingHeight
        }

        let clearedHeight = max(keyboardHeight + searchClearanceAboveKeyboard, restingHeight)

        return min(clearedHeight, knowledgeRatio * geometry.screenHeight)
    }

    static func suggestionsBottom(geometry: DockGeometry) -> Double {
        sheetHeight(for: .search, geometry: geometry) - (geometry.keyboardHeight ?? 0)
    }

    static func isExpanded(_ state: DockState) -> Bool {
        state != .hidden && state != .collapsed
    }

    static func frame(
        for state: DockState,
        geometry: DockGeometry,
        carryingCoverFrom previous: DockFrame?,
        content: DockTrailingContent = .empty
    ) -> DockFrame {
        var frame = DockFrame([:])
        let pillProgress = Double(PillState(dock: state).progress)
        let leadingSlotWidth = leadingSlotWidth(for: state)
        let showsIncognitoToggle = showsIncognitoToggle(in: state)
        let isSiteSettings = state == .siteSettings
        let isBrowserSettings = state == .browserSettings
        let isKnowledge = state == .knowledge
        let showsClearButton = state == .search && content.hasText

        frame[.sheetVisibleHeight] = sheetHeight(for: state, geometry: geometry)
        frame[.sheetCornerRadius] = isExpanded(state) ? raisedCornerRadius : 0
        frame[.dockAlpha] = 1
        frame[.backdropAlpha] = opacity(if: isExpanded(state))
        frame[.pillProgress] = pillProgress
        frame[.pillWidthProgress] = pillProgress
        frame[.magGlassOpacity] = opacity(if: showsMagGlass(in: state))
        frame[.leadingSlotWidth] = leadingSlotWidth
        frame[.leadingSlotPadding] = leadingSlotWidth > 0 ? leadingSlotGap : 0
        frame[.leadingContentInset] = leadingContentInset(for: state)
        frame[.trailingContentInset] =
            showsIncognitoToggle
            ? incognitoToggleEdgeInset
            : glyphAlignedInset(buttonWidth: DockTopRowLayout.trailingButtonWidth, glyphWidth: reloadGlyphWidth)
        frame[.siteGroupAlpha] = opacity(if: isSiteSettings)
        frame[.reloadAlpha] = opacity(if: isSiteSettings)
        frame[.gearAlpha] = opacity(if: isBrowserSettings)
        frame[.folderAlpha] = opacity(if: isKnowledge)
        frame[.incognitoToggleAlpha] = opacity(if: showsIncognitoToggle)
        frame[.clearAlpha] = opacity(if: showsClearButton)

        frame[.fieldTrailingReserve] =
            (isSiteSettings || showsClearButton ? DockTopRowLayout.trailingButtonWidth : 0)
            + (showsIncognitoToggle
                ? geometry.magGlassSize * DockTopRowLayout.incognitoToggleScale + content.incognitoLabelShare
                : 0)

        frame[.suggestionsAlpha] = opacity(if: showsSuggestions(in: state))
        frame[.settingsAlpha] = opacity(if: isBrowserSettings || isSiteSettings)
        frame[.knowledgeAlpha] = opacity(if: isKnowledge)

        for channel in DockChannel.coverChannels {
            frame[channel] = previous?[channel] ?? 0
        }

        return frame
    }

    static func trailingContentShift(from current: DockFrame, to target: DockFrame) -> [DockChannel: Double] {
        var shift: [DockChannel: Double] = [:]

        for channel in trailingContentChannels where target[channel] != current[channel] {
            shift[channel] = target[channel] - current[channel]
        }

        return shift
    }

    private static func opacity(if condition: Bool) -> Double {
        condition ? 1 : 0
    }

    private static func leadingSlotWidth(for state: DockState) -> Double {
        switch state {
        case .siteSettings: 96
        case .browserSettings, .knowledge: 44
        default: 0
        }
    }

    private static func leadingContentInset(for state: DockState) -> Double {
        switch state {
        case .siteSettings: glyphAlignedInset(buttonWidth: siteLinkButtonWidth, glyphWidth: siteLinkGlyphWidth)
        case .browserSettings, .knowledge:
            glyphAlignedInset(buttonWidth: settingsButtonWidth, glyphWidth: settingsGlyphWidth)
        default: searchTextEdgeInset
        }
    }

    private static func showsIncognitoToggle(in state: DockState) -> Bool {
        switch state {
        case .launchPeek, .search, .hidden, .collapsed: true
        default: false
        }
    }

    private static func showsMagGlass(in state: DockState) -> Bool {
        switch state {
        case .collapsed, .hidden, .launchPeek, .search, .submittingSearch: true
        default: false
        }
    }

    private static func showsSuggestions(in state: DockState) -> Bool {
        showsMagGlass(in: state)
    }

    private static func glyphAlignedInset(buttonWidth: Double, glyphWidth: Double) -> Double {
        searchTextEdgeInset - (buttonWidth - glyphWidth) / 2
    }
}
