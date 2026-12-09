import Testing
@testable import Lumen

struct DockTimelineTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private static func frame(for state: DockState) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil)
    }

    private static func transition(
        _ fromState: DockState,
        to toState: DockState,
        reduceMotion: Bool = false
    ) -> DockSequence {
        DockTimeline.transition(
            from: frame(for: fromState),
            fromState: fromState,
            to: toState,
            geometry: phoneGeometry,
            reduceMotion: reduceMotion
        )
    }

    private static func submit(reduceMotion: Bool = false) -> DockSequence {
        DockTimeline.submit(from: frame(for: .search), geometry: phoneGeometry, reduceMotion: reduceMotion)
    }

    private static func release() -> DockSequence {
        DockTimeline.release(
            from: frame(for: .search),
            to: .collapsed,
            fromState: .search,
            geometry: phoneGeometry,
            reduceMotion: false
        )
    }

    nonisolated static var everyBuilderOutput: [DockSequence] {
        [
            transition(.collapsed, to: .search),
            transition(.search, to: .knowledge),
            transition(.browserSettings, to: .collapsed),
            submit(),
            release()
        ]
    }

    private func actions(in sequence: DockSequence, at offset: Double) -> [DockAction] {
        sequence.actions.filter { $0.offset == offset }.map(\.action)
    }

    private func shownSuggestions(in sequence: DockSequence, at elapsed: Double) -> Double {
        DockAppearance.make(frame: sequence.frame(at: elapsed), geometry: Self.phoneGeometry)[.suggestionsAlpha]
    }

    private func largestChannelDifference(_ first: DockFrame, _ second: DockFrame) -> Double {
        DockChannel.allCases.map { abs(first[$0] - second[$0]) }.max() ?? 0
    }

    @Test func openingSearchFocusesAtZeroWithSnapHaptic() {
        let opening = Self.transition(.collapsed, to: .search)
        #expect(actions(in: opening, at: 0) == [.haptic(.snap), .focusField])
    }

    @Test func closingUnfocusesAtZero() {
        let closing = Self.transition(.search, to: .collapsed)
        #expect(actions(in: closing, at: 0).contains(.unfocusField))
        #expect(!closing.actions.contains { $0.action == .focusField })
    }

    @Test func enteringHiddenPlaysASoftHaptic() {
        let hiding = Self.transition(.collapsed, to: .hidden)
        #expect(actions(in: hiding, at: 0).contains(.haptic(.soft)))
        #expect(!hiding.actions.contains { $0.action == .haptic(.snap) })
    }

    @Test func gearFadesInAfterItsDelay() {
        let opening = Self.transition(.collapsed, to: .browserSettings)
        #expect(opening.frame(at: 0.12)[.gearAlpha] == 0)
        #expect(abs(opening.frame(at: 0.12 + 0.22)[.gearAlpha] - 1) < 1e-9)
        let halfway = DockCurve.iconFade.progress(at: 0.11)
        #expect(abs(opening.frame(at: 0.12 + 0.11)[.gearAlpha] - halfway) < 1e-9)
    }

    @Test func leavingBrowserSettingsFadesTheGearOutOverTenHundredths() {
        let closing = Self.transition(.browserSettings, to: .collapsed)
        let midway = closing.frame(at: 0.05)[.gearAlpha]
        #expect(midway > 0)
        #expect(midway < 1)
        #expect(closing.frame(at: 0.10)[.gearAlpha] == 0)
    }

    @Test func leavingBrowserSettingsUnderReduceMotionHidesTheGearInstantly() {
        let closing = Self.transition(.browserSettings, to: .collapsed, reduceMotion: true)
        #expect(closing.frame(at: 0)[.gearAlpha] == 0)
    }

    @Test func aTransitionKeepingTheGearVisibleAddsNoGearSegment() {
        let staying = Self.transition(.browserSettings, to: .browserSettings)
        #expect(!staying.segments.contains { $0.channel == .gearAlpha })
    }

    @Test func knowledgeFadesInAsTheSheetRisesAndSuggestionsLeave() {
        let opening = Self.transition(.search, to: .knowledge)
        #expect(opening.frame(at: 0.15)[.knowledgeAlpha] > 0)
        #expect(opening.frame(at: 0.48)[.knowledgeAlpha] < 1)
        #expect(opening.frame(at: 0.73)[.knowledgeAlpha] == 1)
        #expect(actions(in: opening, at: 0.48).contains(.deactivateBody(.suggestions)))
    }

    @Test func openingKnowledgeFromCollapsedNeverShowsSuggestions() {
        let opening = Self.transition(.collapsed, to: .knowledge)
        #expect(shownSuggestions(in: opening, at: 0.12) == 0)
        #expect(shownSuggestions(in: opening, at: 0.24) == 0)
        #expect(shownSuggestions(in: opening, at: 0.40) == 0)
    }

    @Test func openingBrowserSettingsFromCollapsedNeverShowsSuggestions() {
        let opening = Self.transition(.collapsed, to: .browserSettings)
        #expect(shownSuggestions(in: opening, at: 0.12) == 0)
        #expect(shownSuggestions(in: opening, at: 0.24) == 0)
        #expect(shownSuggestions(in: opening, at: 0.40) == 0)
    }

    @Test func closingKnowledgeToCollapsedNeverShowsSuggestions() {
        let closing = Self.transition(.knowledge, to: .collapsed)
        #expect(shownSuggestions(in: closing, at: 0.12) == 0)
        #expect(shownSuggestions(in: closing, at: 0.24) == 0)
        #expect(shownSuggestions(in: closing, at: 0.40) == 0)
    }

    @Test func closingKnowledgeRestoresSuggestionsOnceTheSheetSettles() {
        let closing = Self.transition(.knowledge, to: .collapsed)
        #expect(closing.frame(at: 0.47)[.suggestionsAlpha] == 0)
        #expect(closing.frame(at: DockCurve.sheet.settleDuration)[.suggestionsAlpha] == 1)
    }

    private static let keyboardSpring = DockCurve.physicalSpring(
        DockSpring(
            mass: 1,
            stiffness: 300,
            damping: 34.64,
            initialVelocity: 0,
            duration: 0.6
        ))

    private static let keyboardGeometry = DockGeometry(
        screenWidth: 393,
        screenHeight: 852,
        magGlassSize: 19,
        sheetCurve: keyboardSpring
    )

    private static func keyboardRelease(fingerVelocity: Double) -> DockSequence {
        DockTimeline.release(
            from: DockLayout.frame(for: .search, geometry: keyboardGeometry, carryingCoverFrom: nil),
            to: .collapsed,
            fromState: .search,
            geometry: keyboardGeometry,
            fingerVelocity: fingerVelocity,
            reduceMotion: false
        )
    }

    private static func keyboardGeometry(keyboardHeight: Double) -> DockGeometry {
        DockGeometry(
            screenWidth: 393,
            screenHeight: 852,
            magGlassSize: 19,
            sheetCurve: keyboardSpring,
            keyboardHeight: keyboardHeight
        )
    }

    @Test func downwardFlickClosesTheSheetFasterThanALetGo() {
        let flicked = Self.keyboardRelease(fingerVelocity: 2000).frame(at: 0.05)[.sheetVisibleHeight]
        let letGo = Self.keyboardRelease(fingerVelocity: 0).frame(at: 0.05)[.sheetVisibleHeight]
        #expect(flicked < letGo - 20)
    }

    @Test func upwardFlickSlowsAClosingSheetAtFirst() {
        let flicked = Self.keyboardRelease(fingerVelocity: -2000).frame(at: 0.05)[.sheetVisibleHeight]
        let letGo = Self.keyboardRelease(fingerVelocity: 0).frame(at: 0.05)[.sheetVisibleHeight]
        #expect(flicked > letGo + 20)
    }

    @Test func extremeFlickStillSettlesWhenTheSpringEnds() {
        let release = Self.keyboardRelease(fingerVelocity: 1_000_000)
        #expect(abs(release.frame(at: 0.599)[.sheetVisibleHeight] - 80) < 1)
    }

    @Test func flickIsIgnoredOnABezierSheetCurve() {
        let search = Self.frame(for: .search)

        let flicked = DockTimeline.release(
            from: search,
            to: .collapsed,
            fromState: .search,
            geometry: Self.phoneGeometry,
            fingerVelocity: 2000,
            reduceMotion: false
        )

        #expect(flicked == Self.release())
    }

    @Test func keyboardResizeMovesTheSheetToClearTheNewKeyboard() {
        let tallKeyboard = Self.keyboardGeometry(keyboardHeight: 420)
        let shortKeyboard = Self.keyboardGeometry(keyboardHeight: 360)
        let resting = DockLayout.frame(for: .search, geometry: tallKeyboard, carryingCoverFrom: nil)
        let resize = DockTimeline.keyboardResize(from: resting, geometry: shortKeyboard, reduceMotion: false)
        #expect(resize.frame(at: 0)[.sheetVisibleHeight] == 420 + 235)
        #expect(resize.finalFrame[.sheetVisibleHeight] == 360 + 235)
        #expect(resize.finalState == .search)
    }

    @Test func keyboardResizeRidesTheKeyboardSpring() {
        let resting = DockLayout.frame(
            for: .search, geometry: Self.keyboardGeometry(keyboardHeight: 420), carryingCoverFrom: nil)

        let resize = DockTimeline.keyboardResize(
            from: resting,
            geometry: Self.keyboardGeometry(keyboardHeight: 360),
            reduceMotion: false
        )

        let expected = 655 - 60 * Self.keyboardSpring.progress(at: 0.1)
        #expect(abs(resize.frame(at: 0.1)[.sheetVisibleHeight] - expected) < 1e-9)
    }

    @Test func keyboardResizeFiresNoActions() {
        let resting = DockLayout.frame(
            for: .search, geometry: Self.keyboardGeometry(keyboardHeight: 336), carryingCoverFrom: nil)

        let resize = DockTimeline.keyboardResize(
            from: resting,
            geometry: Self.keyboardGeometry(keyboardHeight: 260),
            reduceMotion: false
        )

        #expect(resize.actions.isEmpty)
    }

    @Test func keyboardResizeJumpsUnderReduceMotion() {
        let resting = DockLayout.frame(
            for: .search, geometry: Self.keyboardGeometry(keyboardHeight: 420), carryingCoverFrom: nil)

        let resize = DockTimeline.keyboardResize(
            from: resting,
            geometry: Self.keyboardGeometry(keyboardHeight: 360),
            reduceMotion: true
        )

        #expect(resize.frame(at: 0)[.sheetVisibleHeight] == 360 + 235)
    }

    @Test func openingSearchMovesTheSheetOnTheMeasuredKeyboardSpring() {
        let collapsed = DockLayout.frame(for: .collapsed, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)

        let opening = DockTimeline.transition(
            from: collapsed,
            fromState: .collapsed,
            to: .search,
            geometry: Self.keyboardGeometry,
            reduceMotion: false
        )

        let sheetSegments = opening.segments.filter { $0.channel == .sheetVisibleHeight }

        #expect(
            sheetSegments == [
                DockSegment(channel: .sheetVisibleHeight, start: 0, target: 852 * 0.30, curve: .launchRise),
                DockSegment(channel: .sheetVisibleHeight, start: 0.25, target: 852 * 0.67, curve: Self.keyboardSpring)
            ])
    }

    @Test func closingKnowledgeRestoresSuggestionsWhenTheKeyboardSpringEnds() {
        let knowledge = DockLayout.frame(for: .knowledge, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)

        let closing = DockTimeline.transition(
            from: knowledge,
            fromState: .knowledge,
            to: .collapsed,
            geometry: Self.keyboardGeometry,
            reduceMotion: false
        )

        #expect(closing.frame(at: 0.59)[.suggestionsAlpha] == 0)
        #expect(closing.frame(at: 0.6)[.suggestionsAlpha] == 1)
    }

    @Test func releaseDeactivatesBodiesWhenTheKeyboardSpringEnds() {
        let search = DockLayout.frame(for: .search, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)

        let release = DockTimeline.release(
            from: search,
            to: .knowledge,
            fromState: .search,
            geometry: Self.keyboardGeometry,
            reduceMotion: false
        )

        #expect(release.actions.contains(DockTimedAction(offset: 0.6, action: .deactivateBody(.suggestions))))
    }

    @Test func settingsFadeOutWithTheFallingSheet() {
        let closing = Self.transition(.browserSettings, to: .collapsed)
        #expect(closing.frame(at: 0.1)[.settingsAlpha] > 0)
        #expect(closing.frame(at: 0.48)[.settingsAlpha] == 0)
        #expect(actions(in: closing, at: 0.48).contains(.deactivateBody(.settings)))
    }

    @Test func knowledgeFadesOutWithTheFallingSheet() {
        let closing = Self.transition(.knowledge, to: .collapsed)
        #expect(closing.frame(at: 0.1)[.knowledgeAlpha] > 0)
        #expect(closing.frame(at: 0.48)[.knowledgeAlpha] == 0)
        #expect(actions(in: closing, at: 0.48).contains(.deactivateBody(.knowledge)))
    }

    @Test func openingBrowserSettingsSettlesWhenOpeningSearchWould() {
        let collapsed = DockLayout.frame(for: .collapsed, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)
        let settings = DockLayout.frame(for: .browserSettings, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)

        let opening = DockTimeline.transition(
            from: collapsed,
            fromState: .collapsed,
            to: .browserSettings,
            geometry: Self.keyboardGeometry,
            reduceMotion: false
        )

        #expect(opening.frame(at: 0.84)[.sheetVisibleHeight] < settings[.sheetVisibleHeight])
        #expect(opening.frame(at: 0.85)[.sheetVisibleHeight] == settings[.sheetVisibleHeight])
        #expect(opening.frame(at: 0.84)[.settingsAlpha] < 1)
        #expect(opening.frame(at: 0.85)[.settingsAlpha] == 1)
    }

    @Test func openingKnowledgeSettlesWhenOpeningSearchWould() {
        let collapsed = DockLayout.frame(for: .collapsed, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)
        let knowledge = DockLayout.frame(for: .knowledge, geometry: Self.keyboardGeometry, carryingCoverFrom: nil)

        let opening = DockTimeline.transition(
            from: collapsed,
            fromState: .collapsed,
            to: .knowledge,
            geometry: Self.keyboardGeometry,
            reduceMotion: false
        )

        #expect(opening.frame(at: 0.84)[.sheetVisibleHeight] < knowledge[.sheetVisibleHeight])
        #expect(opening.frame(at: 0.85)[.sheetVisibleHeight] == knowledge[.sheetVisibleHeight])
        #expect(opening.frame(at: 0.85)[.knowledgeAlpha] == 1)
    }

    @Test func submitGrowsWithTheCoverAndSwapsAtThirtyHundredths() {
        let submit = Self.submit()
        let swapped = submit.frame(at: 0.30)
        #expect(swapped[.sheetVisibleHeight] == 80)
        #expect(swapped[.dockOffset] == 80)
        #expect(abs(swapped[.coverVisibleHeight] - 852) < 1e-9)
        #expect(actions(in: submit, at: 0.30) == [.haptic(.snap), .submitSwap])
        #expect(submit.finalState == .collapsed)
    }

    @Test func submitUnfocusesTheFieldAtZero() {
        #expect(actions(in: Self.submit(), at: 0) == [.unfocusField])
    }

    @Test func submitFadeHasNoJumpAtTheSwap() {
        let submit = Self.submit()
        #expect(abs(submit.frame(at: 0.3)[.dockAlpha] - submit.frame(at: 0.3 - 1e-6)[.dockAlpha]) < 1e-4)
    }

    @Test func submitReturnsByTheSpringsSettle() {
        let settled = Self.submit().frame(at: 0.30 + DockCurve.submitReturn.settleDuration + 1e-6)
        #expect(abs(settled[.dockOffset]) < 1e-9)
        #expect(abs(settled[.dockAlpha] - 1) < 1e-9)
    }

    @Test func submitDarkensTheCoverFromThirtyFiveToNinetyFivePercent() {
        let submit = Self.submit()
        #expect(submit.frame(at: 0)[.coverDarkness] == 0.35)
        #expect(abs(submit.frame(at: 0.30)[.coverDarkness] - 0.95) < 1e-9)
    }

    @Test func releaseMovesTheDraggedFrameToTheTargetStateOnTheSheetCurve() {
        let release = Self.release()
        let settled = release.frame(at: 0.48)
        #expect(largestChannelDifference(settled, Self.frame(for: .collapsed)) < 1e-9)
        #expect(release.finalState == .collapsed)
    }

    @Test func releaseLeavesTheStateRequestToTheController() {
        let release = Self.release()
        #expect(actions(in: release, at: 0) == [.haptic(.snap), .unfocusField])
    }

    @Test func dragClosingKnowledgeHidesSuggestionsUntilTheSheetSettles() {
        var dragged = Self.frame(for: .knowledge)
        dragged[.sheetVisibleHeight] = 400
        dragged[.pillProgress] = 0.5

        let release = DockTimeline.release(
            from: dragged,
            to: .collapsed,
            fromState: .knowledge,
            geometry: Self.phoneGeometry,
            reduceMotion: false
        )

        #expect(shownSuggestions(in: release, at: 0.12) == 0)
        #expect(shownSuggestions(in: release, at: 0.47) == 0)
        #expect(release.frame(at: DockCurve.sheet.settleDuration)[.suggestionsAlpha] == 1)
    }

    @Test func releaseDeactivatesTheSuggestionsBodyAtTheSheetSettle() {
        let release = DockTimeline.release(
            from: Self.frame(for: .search),
            to: .knowledge,
            fromState: .search,
            geometry: Self.phoneGeometry,
            reduceMotion: false
        )

        #expect(actions(in: release, at: 0.48).contains(.deactivateBody(.suggestions)))
    }

    @Test(arguments: DockTimelineTests.everyBuilderOutput)
    func stepsAreOrderedAndNonNegative(sequence: DockSequence) {
        #expect(sequence.segments.allSatisfy { $0.start >= 0 })
        #expect(sequence.segments.allSatisfy { $0.curve == .instant || $0.curve.settleDuration > 0 })
        #expect(zip(sequence.actions, sequence.actions.dropFirst()).allSatisfy { $0.offset <= $1.offset })
    }

    @Test func reduceMotionMakesEveryCurveInstant() {
        let still = Self.transition(.search, to: .knowledge, reduceMotion: true)
        #expect(still.segments.allSatisfy { $0.curve == .instant && $0.start == 0 })
        #expect(still.duration == 0)
    }

    @Test func reduceMotionLandsOnTheTargetFrameImmediately() {
        let still = Self.transition(.search, to: .knowledge, reduceMotion: true)
        #expect(largestChannelDifference(still.frame(at: 0), Self.frame(for: .knowledge)) < 1e-9)
    }

    @Test func submitUnderReduceMotionSwapsAtZero() {
        let submit = Self.submit(reduceMotion: true)
        #expect(submit.actions.contains(DockTimedAction(offset: 0, action: .submitSwap)))
        #expect(submit.duration == 0)
    }

    @Test func coverIsUntouchedByOrdinaryTransitions() {
        let opening = Self.transition(.collapsed, to: .search)
        #expect(!opening.segments.contains { DockChannel.coverChannels.contains($0.channel) })
    }

    @Test func openingSearchRisesToThePeekAtTheTapThenWaitsForTheKeyboard() {
        let opening = Self.transition(.collapsed, to: .search)
        let sheetSegments = opening.segments.filter { $0.channel == .sheetVisibleHeight }

        #expect(
            sheetSegments == [
                DockSegment(channel: .sheetVisibleHeight, start: 0, target: 852 * 0.30, curve: .launchRise),
                DockSegment(channel: .sheetVisibleHeight, start: 0.25, target: 852 * 0.67, curve: .sheet)
            ])
    }

    @Test func aKeyboardArrivingMidPeekCarriesTheSheetOnFromWhereItIs() {
        let opening = Self.transition(.collapsed, to: .search)
        let followed = opening.replacingMotion(of: .sheetVisibleHeight, from: 0.13, to: 535, curve: .sheet)

        #expect(
            abs(followed.frame(at: 0.13)[.sheetVisibleHeight] - opening.frame(at: 0.13)[.sheetVisibleHeight]) < 1e-9)

        #expect(abs(followed.frame(at: 0.13 + DockCurve.sheet.settleDuration)[.sheetVisibleHeight] - 535) < 1e-9)
    }

    @Test func openingSearchFromHiddenRisesToThePeekFirst() {
        let opening = Self.transition(.hidden, to: .search)
        let firstSheetSegment = opening.segments.first { $0.channel == .sheetVisibleHeight }

        #expect(
            firstSheetSegment
                == DockSegment(channel: .sheetVisibleHeight, start: 0, target: 852 * 0.30, curve: .launchRise))
    }

    @Test func reopeningSearchWhileTheSheetIsStillAboveThePeekNeverPullsItDown() {
        var closing = Self.frame(for: .collapsed)
        closing[.sheetVisibleHeight] = 400

        let reopening = DockTimeline.transition(
            from: closing,
            fromState: .collapsed,
            to: .search,
            geometry: Self.phoneGeometry,
            reduceMotion: false
        )

        let sheetStarts = reopening.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0.25])
    }

    @Test func openingSearchFromKnowledgeSkipsThePeek() {
        let opening = Self.transition(.knowledge, to: .search)
        let sheetStarts = opening.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0.25])
    }

    @Test func openingSearchStartsTheRestOfTheDockAtTheTap() {
        let opening = Self.transition(.collapsed, to: .search)
        let pillStarts = opening.segments.filter { $0.channel == .pillProgress }.map(\.start)
        #expect(pillStarts == [0])
    }

    @Test func aKeyboardThatNeverArrivesLetsTheSheetRiseFromThePeekAfterTheWait() {
        let opening = Self.transition(.collapsed, to: .search)
        let peekOnly = 80 + (852 * 0.30 - 80) * DockCurve.launchRise.progress(at: 0.25)
        #expect(abs(opening.frame(at: 0.25)[.sheetVisibleHeight] - peekOnly) < 1e-9)
        #expect(abs(opening.frame(at: opening.duration)[.sheetVisibleHeight] - 852 * 0.67) < 1e-9)
    }

    @Test func leavingSearchMovesTheSheetAtTheTap() {
        let closing = Self.transition(.search, to: .collapsed)
        let sheetStarts = closing.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0])
    }

    @Test func openingKnowledgeMovesTheSheetAtTheTap() {
        let opening = Self.transition(.collapsed, to: .knowledge)
        let sheetStarts = opening.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0])
    }

    @Test func reducedMotionOpensSearchWithoutHoldingTheSheet() {
        let opening = Self.transition(.collapsed, to: .search, reduceMotion: true)
        let sheetStarts = opening.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0])
    }

    @Test func openingSearchWhileTheDockStillDropsKeepsTheSheetMoving() {
        var dropping = Self.frame(for: .collapsed)
        dropping[.dockOffset] = 80

        let opening = DockTimeline.transition(
            from: dropping,
            fromState: .collapsed,
            to: .search,
            geometry: Self.phoneGeometry,
            reduceMotion: false
        )

        let sheetStarts = opening.segments.filter { $0.channel == .sheetVisibleHeight }.map(\.start)
        #expect(sheetStarts == [0])
    }
}

struct DockTimelineRetargetTests {
    private static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private static func frame(for state: DockState) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil)
    }

    private static func transition(
        from frame: DockFrame, _ fromState: DockState, to toState: DockState
    ) -> DockSequence {
        DockTimeline.transition(
            from: frame,
            fromState: fromState,
            to: toState,
            geometry: phoneGeometry,
            reduceMotion: false
        )
    }

    private static func retarget(_ running: DockSequence, at elapsed: Double, to newState: DockState) -> DockSequence {
        let pruned = running.pruned(before: elapsed)
        let next = transition(from: pruned.frame(at: elapsed), running.finalState, to: newState)

        return pruned.retargeted(at: elapsed, with: next)
    }

    private func largestChannelDifference(_ first: DockFrame, _ second: DockFrame) -> Double {
        DockChannel.allCases.map { abs(first[$0] - second[$0]) }.max() ?? 0
    }

    @Test func searchRetargetedToSiteSettingsJustAfterStartIsContinuousAndEndsAtSiteSettings() {
        let running = Self.transition(from: Self.frame(for: .collapsed), .collapsed, to: .search)
        let retargeted = Self.retarget(running, at: 0.05, to: .siteSettings)
        #expect(largestChannelDifference(retargeted.frame(at: 0.05), running.frame(at: 0.05)) < 1e-9)

        #expect(
            largestChannelDifference(retargeted.frame(at: retargeted.duration), Self.frame(for: .siteSettings)) < 1e-9)
    }

    @Test func searchRetargetedToSiteSettingsMidRiseIsContinuousAndEndsAtSiteSettings() {
        let running = Self.transition(from: Self.frame(for: .collapsed), .collapsed, to: .search)
        let retargeted = Self.retarget(running, at: 0.2, to: .siteSettings)
        #expect(largestChannelDifference(retargeted.frame(at: 0.2), running.frame(at: 0.2)) < 1e-9)

        #expect(
            largestChannelDifference(retargeted.frame(at: retargeted.duration), Self.frame(for: .siteSettings)) < 1e-9)
    }

    @Test func searchRetargetedToSiteSettingsNearTheEndIsContinuousAndEndsAtSiteSettings() {
        let running = Self.transition(from: Self.frame(for: .collapsed), .collapsed, to: .search)
        let retargeted = Self.retarget(running, at: 0.4, to: .siteSettings)
        #expect(largestChannelDifference(retargeted.frame(at: 0.4), running.frame(at: 0.4)) < 1e-9)

        #expect(
            largestChannelDifference(retargeted.frame(at: retargeted.duration), Self.frame(for: .siteSettings)) < 1e-9)
    }

    @Test func knowledgeRetargetedToCollapsedEarlyIsContinuousAndEndsCollapsed() {
        let running = Self.transition(from: Self.frame(for: .search), .search, to: .knowledge)
        let retargeted = Self.retarget(running, at: 0.1, to: .collapsed)
        #expect(largestChannelDifference(retargeted.frame(at: 0.1), running.frame(at: 0.1)) < 1e-9)
        #expect(largestChannelDifference(retargeted.frame(at: retargeted.duration), Self.frame(for: .collapsed)) < 1e-9)
    }

    @Test func knowledgeRetargetedToCollapsedLateIsContinuousAndEndsCollapsed() {
        let running = Self.transition(from: Self.frame(for: .search), .search, to: .knowledge)
        let retargeted = Self.retarget(running, at: 0.3, to: .collapsed)
        #expect(largestChannelDifference(retargeted.frame(at: 0.3), running.frame(at: 0.3)) < 1e-9)
        #expect(largestChannelDifference(retargeted.frame(at: retargeted.duration), Self.frame(for: .collapsed)) < 1e-9)
    }

    @Test func gearReturningJustAfterItStartsFadingOutNeverDipsBelowWhereItWas() {
        let running = Self.transition(from: Self.frame(for: .browserSettings), .browserSettings, to: .collapsed)
        let retargeted = Self.retarget(running, at: 0.02, to: .browserSettings)
        let gearAtSwitch = running.frame(at: 0.02)[.gearAlpha]
        #expect(gearAtSwitch > 0.5)
        #expect(retargeted.frame(at: 0.10)[.gearAlpha] >= gearAtSwitch - 1e-9)
        #expect(abs(retargeted.frame(at: retargeted.duration)[.gearAlpha] - 1) < 1e-9)
    }

    @Test func gearLeavingMidFadeInNeverDropsBelowZero() {
        let running = Self.transition(from: Self.frame(for: .collapsed), .collapsed, to: .browserSettings)
        let retargeted = Self.retarget(running, at: 0.2, to: .collapsed)
        #expect(running.frame(at: 0.2)[.gearAlpha] > 0)
        #expect(retargeted.frame(at: 0.30)[.gearAlpha] >= 0)
        #expect(retargeted.frame(at: retargeted.duration)[.gearAlpha] == 0)
    }

    @Test func folderIsContinuousAtTheSwitchWhenKnowledgeIsRetargetedToCollapsed() {
        let running = Self.transition(from: Self.frame(for: .search), .search, to: .knowledge)
        let retargeted = Self.retarget(running, at: 0.3, to: .collapsed)
        #expect(running.frame(at: 0.3)[.folderAlpha] > 0.5)
        #expect(abs(retargeted.frame(at: 0.3)[.folderAlpha] - running.frame(at: 0.3)[.folderAlpha]) < 1e-9)
    }

    @Test func folderEndsHiddenWhenKnowledgeIsRetargetedToCollapsed() {
        let running = Self.transition(from: Self.frame(for: .search), .search, to: .knowledge)
        let retargeted = Self.retarget(running, at: 0.3, to: .collapsed)
        #expect(abs(retargeted.frame(at: retargeted.duration)[.folderAlpha]) < 1e-9)
    }

    @Test func folderStaysWithinZeroAndOneShortlyAfterTheRetarget() {
        let running = Self.transition(from: Self.frame(for: .search), .search, to: .knowledge)
        let retargeted = Self.retarget(running, at: 0.3, to: .collapsed)
        #expect((0...1).contains(retargeted.frame(at: 0.31)[.folderAlpha]))
        #expect((0...1).contains(retargeted.frame(at: 0.33)[.folderAlpha]))
        #expect((0...1).contains(retargeted.frame(at: 0.36)[.folderAlpha]))
    }

    @Test func retargetedSequenceReportsTheNewFinalState() {
        let running = Self.transition(from: Self.frame(for: .collapsed), .collapsed, to: .search)
        #expect(Self.retarget(running, at: 0.2, to: .siteSettings).finalState == .siteSettings)
    }
}
