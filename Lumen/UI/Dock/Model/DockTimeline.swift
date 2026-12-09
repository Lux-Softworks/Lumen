import Foundation

nonisolated enum DockTimeline {
    static let submitSwapOffset: Double = 0.30
    static let submitDropDistance: Double = 80
    static let iconFadeDelay: Double = 0.12
    static let keyboardWaitLimit: Double = 0.25

    private static let submitCoverStartDarkness: Double = 0.35
    private static let submitCoverEndDarkness: Double = 0.95
    private static let minimumReleaseDistance: Double = 0.5
    private static let maximumReleaseVelocity: Double = 20

    static func transition(
        from: DockFrame,
        fromState: DockState,
        to: DockState,
        geometry: DockGeometry,
        reduceMotion: Bool,
        content: DockTrailingContent = .empty
    ) -> DockSequence {
        let target = DockLayout.frame(for: to, geometry: geometry, carryingCoverFrom: from, content: content)
        let changed = changedChannels(from: from, to: target)
        let sheetCurve = geometry.sheetCurve
        let holdsForKeyboard = waitsForKeyboard(from: from, fromState: fromState, target: target, to: to)
        let sheetStart = holdsForKeyboard ? keyboardWaitLimit : 0
        let riseCurve =
            opensPanel(from: from, target: target, to: to)
            ? sheetCurve.stretched(toSettleIn: keyboardWaitLimit + sheetCurve.settleDuration)
            : sheetCurve

        let peekSegments = peekRise(
            from: from,
            waitsForKeyboard: holdsForKeyboard,
            reduceMotion: reduceMotion,
            geometry: geometry
        )

        let segments =
            peekSegments
            + changed.flatMap {
                transitionSegments(
                    for: $0,
                    from: from,
                    target: target,
                    curves: DockTransitionCurves(sheet: sheetCurve, rise: riseCurve),
                    sheetStart: sheetStart
                )
            }
        let bodyDeactivations = removedBodies(changed: changed, target: target).map {
            DockTimedAction(
                offset: $0.removalCurve(sheetCurve: sheetCurve, riseCurve: riseCurve).settleDuration,
                action: .deactivateBody($0)
            )
        }

        return makeSequence(
            start: from,
            segments: segments,
            actions: stateChangeActions(fromState: fromState, to: to) + bodyDeactivations,
            finalState: to,
            reduceMotion: reduceMotion
        )
    }

    static func submit(
        from: DockFrame,
        geometry: DockGeometry,
        reduceMotion: Bool,
        content: DockTrailingContent = .empty
    ) -> DockSequence {
        let fullHeight = geometry.screenHeight
        let collapsed = DockLayout.frame(for: .collapsed, geometry: geometry, carryingCoverFrom: from, content: content)

        let growth = [
            segment(.sheetVisibleHeight, to: fullHeight, curve: .cover),
            segment(.dockAlpha, to: 0, curve: .surfaceFade),
            segment(.coverVisibleHeight, to: from[.sheetVisibleHeight], curve: .instant),
            segment(.coverVisibleHeight, to: fullHeight, curve: .cover),
            segment(.coverDarkness, to: submitCoverStartDarkness, curve: .instant),
            segment(.coverDarkness, to: submitCoverEndDarkness, curve: .cover)
        ]

        let swapped = DockChannel.allCases
            .filter { !DockChannel.coverChannels.contains($0) && $0 != .dockAlpha && $0 != .dockOffset }
            .map { segment($0, at: submitSwapOffset, to: collapsed[$0], curve: .instant) }

        let returning = [
            segment(.dockOffset, at: submitSwapOffset, to: submitDropDistance, curve: .instant),
            segment(.dockOffset, at: submitSwapOffset, to: 0, curve: .submitReturn),
            segment(.dockAlpha, at: submitSwapOffset, to: 1, curve: .submitReturn)
        ]

        let actions = [
            DockTimedAction(offset: 0, action: .unfocusField),
            DockTimedAction(offset: submitSwapOffset, action: .haptic(.snap)),
            DockTimedAction(offset: submitSwapOffset, action: .submitSwap)
        ]

        return makeSequence(
            start: from,
            segments: growth + swapped + returning,
            actions: actions,
            finalState: .collapsed,
            reduceMotion: reduceMotion
        )
    }

    static func release(
        from: DockFrame,
        to: DockState,
        fromState: DockState,
        geometry: DockGeometry,
        fingerVelocity: Double = 0,
        reduceMotion: Bool,
        content: DockTrailingContent = .empty
    ) -> DockSequence {
        let target = DockLayout.frame(for: to, geometry: geometry, carryingCoverFrom: from, content: content)
        let changed = changedChannels(from: from, to: target)

        let curve = geometry.sheetCurve.carrying(
            initialVelocity: releaseVelocity(
                fingerVelocity: fingerVelocity,
                from: from[.sheetVisibleHeight],
                to: target[.sheetVisibleHeight]
            ))

        let segments = changed.map { channel in
            channel == .suggestionsAlpha
                ? suggestionsSegment(from: from, target: target, sheetCurve: curve)
                : DockSegment(channel: channel, start: 0, target: target[channel], curve: curve)
        }
        let bodyDeactivations = removedBodies(changed: changed, target: target).map {
            DockTimedAction(offset: curve.settleDuration, action: .deactivateBody($0))
        }

        return makeSequence(
            start: from,
            segments: segments,
            actions: stateChangeActions(fromState: fromState, to: to) + bodyDeactivations,
            finalState: to,
            reduceMotion: reduceMotion
        )
    }

    static func keyboardResize(
        from: DockFrame,
        geometry: DockGeometry,
        reduceMotion: Bool,
        content: DockTrailingContent = .empty
    ) -> DockSequence {
        let target = DockLayout.frame(for: .search, geometry: geometry, carryingCoverFrom: from, content: content)
        let segments = changedChannels(from: from, to: target).map {
            DockSegment(channel: $0, start: 0, target: target[$0], curve: geometry.sheetCurve)
        }

        return makeSequence(
            start: from, segments: segments, actions: [], finalState: .search, reduceMotion: reduceMotion)
    }

    private static func releaseVelocity(
        fingerVelocity: Double, from startHeight: Double, to targetHeight: Double
    ) -> Double {
        let distance = targetHeight - startHeight
        guard abs(distance) > minimumReleaseDistance else { return 0 }

        let velocity = -fingerVelocity / distance

        return min(maximumReleaseVelocity, max(-maximumReleaseVelocity, velocity))
    }

    private static func segment(
        _ channel: DockChannel,
        at start: Double = 0,
        to target: Double,
        curve: DockCurve
    ) -> DockSegment {
        DockSegment(channel: channel, start: start, target: target, curve: curve)
    }

    private static func changedChannels(from: DockFrame, to target: DockFrame) -> [DockChannel] {
        DockChannel.allCases.filter { !DockChannel.coverChannels.contains($0) && target[$0] != from[$0] }
    }

    private static func removedBodies(changed: [DockChannel], target: DockFrame) -> [DockBody] {
        DockBody.allCases.filter { changed.contains($0.alphaChannel) && target[$0.alphaChannel] == 0 }
    }

    private static func waitsForKeyboard(
        from: DockFrame,
        fromState: DockState,
        target: DockFrame,
        to: DockState
    ) -> Bool {
        DockState.focusesSearchField(from: fromState, to: to) && from[.dockOffset] == target[.dockOffset]
    }

    private static func opensPanel(from: DockFrame, target: DockFrame, to: DockState) -> Bool {
        let panelStates: [DockState] = [.browserSettings, .siteSettings, .knowledge]

        return panelStates.contains(to) && target[.sheetVisibleHeight] > from[.sheetVisibleHeight]
    }

    private static func peekRise(
        from: DockFrame,
        waitsForKeyboard: Bool,
        reduceMotion: Bool,
        geometry: DockGeometry
    ) -> [DockSegment] {
        let peek = DockLayout.visibleHeight(for: .launchPeek, screenHeight: geometry.screenHeight)
        guard waitsForKeyboard, !reduceMotion, from[.sheetVisibleHeight] < peek else { return [] }

        return [segment(.sheetVisibleHeight, to: peek, curve: .launchRise)]
    }

    private static func transitionSegments(
        for channel: DockChannel,
        from: DockFrame,
        target: DockFrame,
        curves: DockTransitionCurves,
        sheetStart: Double
    ) -> [DockSegment] {
        let value = target[channel]

        switch channel {
        case .sheetVisibleHeight:
            return [segment(channel, at: sheetStart, to: value, curve: curves.rise)]
        case .gearAlpha, .folderAlpha:
            let fade =
                value == 0
                ? segment(channel, to: 0, curve: .iconFadeOut)
                : segment(channel, at: iconFadeDelay, to: value, curve: .iconFade)

            guard from[channel] != 0 else { return [fade] }

            return [segment(channel, to: from[channel], curve: .instant), fade]
        case .settingsAlpha, .knowledgeAlpha:
            return [segment(channel, to: value, curve: curves.rise)]
        case .suggestionsAlpha:
            return [suggestionsSegment(from: from, target: target, sheetCurve: curves.sheet)]
        default:
            return [segment(channel, to: value, curve: curves.sheet)]
        }
    }

    private static func suggestionsSegment(from: DockFrame, target: DockFrame, sheetCurve: DockCurve) -> DockSegment {
        let value = target[.suggestionsAlpha]
        if value == 0, from[.pillProgress] == 0 {
            return segment(.suggestionsAlpha, to: 0, curve: .instant)
        }

        if value != 0, target[.pillProgress] == 0 {
            return segment(.suggestionsAlpha, at: sheetCurve.settleDuration, to: value, curve: .instant)
        }

        return segment(.suggestionsAlpha, to: value, curve: sheetCurve)
    }

    private static func stateChangeActions(fromState: DockState, to: DockState) -> [DockTimedAction] {
        var actions: [DockTimedAction] = []

        if DockLayout.isExpanded(fromState) != DockLayout.isExpanded(to) {
            actions.append(DockTimedAction(offset: 0, action: .haptic(.snap)))
        }

        if (fromState == .hidden) != (to == .hidden) {
            actions.append(DockTimedAction(offset: 0, action: .haptic(.soft)))
        }

        if !to.keepsSearchFieldFocused {
            actions.append(DockTimedAction(offset: 0, action: .unfocusField))
        }

        if DockState.focusesSearchField(from: fromState, to: to) {
            actions.append(DockTimedAction(offset: 0, action: .focusField))
        }

        return actions
    }

    private static func makeSequence(
        start: DockFrame,
        segments: [DockSegment],
        actions: [DockTimedAction],
        finalState: DockState,
        reduceMotion: Bool
    ) -> DockSequence {
        let finalSegments =
            reduceMotion
            ? segments.map { DockSegment(channel: $0.channel, start: 0, target: $0.target, curve: .instant) }
            : segments
        let finalActions =
            reduceMotion
            ? actions.map { DockTimedAction(offset: 0, action: $0.action) }
            : actions

        return DockSequence(
            start: start,
            segments: finalSegments,
            actions: stablySortedByOffset(finalActions),
            finalState: finalState
        )
    }

    private static func stablySortedByOffset(_ actions: [DockTimedAction]) -> [DockTimedAction] {
        actions.enumerated()
            .sorted { ($0.element.offset, $0.offset) < ($1.element.offset, $1.offset) }
            .map(\.element)
    }
}

nonisolated private struct DockTransitionCurves {
    let sheet: DockCurve
    let rise: DockCurve
}

private extension DockBody {
    nonisolated func removalCurve(sheetCurve: DockCurve, riseCurve: DockCurve) -> DockCurve {
        switch self {
        case .suggestions: sheetCurve
        case .settings, .knowledge: riseCurve
        }
    }
}
