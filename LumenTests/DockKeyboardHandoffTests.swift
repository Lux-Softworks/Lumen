import Foundation
import Testing
@testable import Lumen

struct DockKeyboardHandoffTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private static func frame(for state: DockState) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil)
    }

    private static func transition(_ fromState: DockState, to toState: DockState) -> DockSequence {
        DockTimeline.transition(
            from: frame(for: fromState),
            fromState: fromState,
            to: toState,
            geometry: phoneGeometry,
            reduceMotion: false
        )
    }

    @Test func openingSearchHandsTheRisingSheetToTheKeyboard() {
        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.collapsed, to: .search),
            at: 0,
            geometry: Self.phoneGeometry, isSubmitRunning: false
        )

        #expect(move == DockSheetMove(from: 80, to: Self.frame(for: .search)[.sheetVisibleHeight]))
    }

    @Test func midFlightHandoffStartsWhereTheSheetIs() {
        let opening = Self.transition(.collapsed, to: .search)

        let move = DockKeyboardHandoff.sheetMove(
            of: opening, at: 0.1, geometry: Self.phoneGeometry, isSubmitRunning: false)

        #expect(move?.from == opening.frame(at: 0.1)[.sheetVisibleHeight])
    }

    @Test func openingSearchFromSettingsHasNoSheetMoveToHandOff() {
        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.browserSettings, to: .search),
            at: 0,
            geometry: Self.phoneGeometry, isSubmitRunning: false
        )

        #expect(move == nil)
    }

    @Test func openingSearchFromKnowledgeHandsTheLoweringSheetToTheKeyboard() {
        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.knowledge, to: .search),
            at: 0,
            geometry: Self.phoneGeometry, isSubmitRunning: false
        )

        #expect(
            move
                == DockSheetMove(
                    from: Self.frame(for: .knowledge)[.sheetVisibleHeight],
                    to: Self.frame(for: .search)[.sheetVisibleHeight]
                ))
    }

    @Test func leavingSearchKeepsTheSheetOnTheDockTimeline() {
        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.search, to: .collapsed),
            at: 0,
            geometry: Self.phoneGeometry, isSubmitRunning: false
        )

        #expect(move == nil)
    }

    @Test func aRunningSubmitKeepsTheSheetOnTheDockTimeline() {
        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.collapsed, to: .search),
            at: 0,
            geometry: Self.phoneGeometry, isSubmitRunning: true
        )

        #expect(move == nil)
    }

    @Test func aSettledSheetHasNothingToHandOff() {
        let opening = Self.transition(.collapsed, to: .search)

        let move = DockKeyboardHandoff.sheetMove(
            of: opening, at: opening.duration, geometry: Self.phoneGeometry, isSubmitRunning: false)

        #expect(move == nil)
    }

    @Test func aSheetStillDroppingKeepsTheSheetOnTheDockTimeline() {
        let dropping = DockSequence(
            start: DockFrame([.sheetVisibleHeight: 80, .dockOffset: 80]),
            segments: [
                DockSegment(channel: .sheetVisibleHeight, start: 0, target: 570, curve: .sheet),
                DockSegment(channel: .dockOffset, start: 0, target: 0, curve: .sheet)
            ],
            actions: [],
            finalState: .search
        )

        #expect(
            DockKeyboardHandoff.sheetMove(of: dropping, at: 0, geometry: Self.phoneGeometry, isSubmitRunning: false)
                == nil)
    }

    @Test func handoffAimsTheSheetAboveTheKeyboardThatActuallyArrived() {
        var arrived = Self.phoneGeometry
        arrived.keyboardHeight = 360

        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.collapsed, to: .search),
            at: 0,
            geometry: arrived,
            isSubmitRunning: false
        )

        #expect(move == DockSheetMove(from: 80, to: 595))
    }

    @Test func openingSearchFromSettingsHandsOffOnceTheKeyboardHeightIsKnown() {
        var arrived = Self.phoneGeometry
        arrived.keyboardHeight = 360

        let move = DockKeyboardHandoff.sheetMove(
            of: Self.transition(.browserSettings, to: .search),
            at: 0,
            geometry: arrived,
            isSubmitRunning: false
        )

        #expect(move == DockSheetMove(from: 852 * 0.67, to: 595))
    }

    @Test func leavingSearchHandsTheFallingSheetToTheHidingKeyboard() {
        let move = DockKeyboardHandoff.closingSheetMove(
            of: Self.transition(.search, to: .collapsed),
            at: 0,
            isSubmitRunning: false
        )

        #expect(move == DockSheetMove(from: Self.frame(for: .search)[.sheetVisibleHeight], to: 80))
    }

    @Test func closingMidFlightStartsWhereTheSheetIs() {
        let closing = Self.transition(.search, to: .collapsed)
        let move = DockKeyboardHandoff.closingSheetMove(of: closing, at: 0.1, isSubmitRunning: false)
        #expect(move?.from == closing.frame(at: 0.1)[.sheetVisibleHeight])
    }

    @Test func openingSearchHasNoClosingMoveToHandOff() {
        let move = DockKeyboardHandoff.closingSheetMove(
            of: Self.transition(.collapsed, to: .search),
            at: 0,
            isSubmitRunning: false
        )

        #expect(move == nil)
    }

    @Test func leavingSearchForSettingsHasNoClosingMoveToHandOff() {
        let move = DockKeyboardHandoff.closingSheetMove(
            of: Self.transition(.search, to: .browserSettings),
            at: 0,
            isSubmitRunning: false
        )

        #expect(move == nil)
    }

    @Test func aRunningSubmitKeepsTheClosingSheetOnTheDockTimeline() {
        let move = DockKeyboardHandoff.closingSheetMove(
            of: Self.transition(.search, to: .collapsed),
            at: 0,
            isSubmitRunning: true
        )

        #expect(move == nil)
    }

    @Test func aSettledClosingSheetHasNothingToHandOff() {
        let closing = Self.transition(.search, to: .collapsed)
        let move = DockKeyboardHandoff.closingSheetMove(of: closing, at: closing.duration, isSubmitRunning: false)
        #expect(move == nil)
    }

    @Test func keyboardOverlapIsTheKeyboardPartInsideTheView() {
        #expect(DockKeyboardHandoff.keyboardOverlap(keyboardTop: 516, viewBottom: 852) == 336)
    }

    @Test func keyboardBelowTheViewOverlapsNothing() {
        #expect(DockKeyboardHandoff.keyboardOverlap(keyboardTop: 900, viewBottom: 852) == 0)
    }

    @Test func sheetPositionConvertsBackToTheVisibleHeight() {
        let frame = DockFrame([.sheetVisibleHeight: 400, .dockOffset: 30])
        let sheetY = DockAppearance.make(frame: frame, geometry: Self.phoneGeometry)[.sheetY]
        #expect(DockKeyboardHandoff.visibleHeight(sheetY: sheetY, dockOffset: 30, screenHeight: 852) == 400)
    }

    @Test func keyboardAnimationReadsDurationFromTheNotification() {
        let userInfo: [AnyHashable: Any] = ["duration": NSNumber(value: 0.25)]
        #expect(DockKeyboardAnimation(userInfo: userInfo, durationKey: "duration")?.duration == 0.25)
    }

    @Test func keyboardWithoutAnimationHasNothingToFollow() {
        let userInfo: [AnyHashable: Any] = ["duration": NSNumber(value: 0)]
        #expect(DockKeyboardAnimation(userInfo: userInfo, durationKey: "duration") == nil)
    }

    @Test func notificationWithoutKeyboardTimingHasNothingToFollow() {
        #expect(DockKeyboardAnimation(userInfo: [:], durationKey: "duration") == nil)
    }

    @Test func keyboardArrivingDuringTheHoldTakesTheSheetFromPartwayUpThePeek() {
        let opening = Self.transition(.collapsed, to: .search)

        let move = DockKeyboardHandoff.sheetMove(
            of: opening,
            at: 0.12,
            geometry: Self.phoneGeometry,
            isSubmitRunning: false
        )

        let partwayUpThePeek = opening.frame(at: 0.12)[.sheetVisibleHeight]
        #expect(partwayUpThePeek > 80)
        #expect(move == DockSheetMove(from: partwayUpThePeek, to: Self.frame(for: .search)[.sheetVisibleHeight]))
    }

    @Test func closingUnfocusesTheFieldBeforeTheDockMoves() {
        let actions = [
            DockTimedAction(offset: 0, action: .haptic(.snap)),
            DockTimedAction(offset: 0, action: .unfocusField),
            DockTimedAction(offset: 0.3, action: .requestState(.collapsed))
        ]

        let lead = DockKeyboardHandoff.lead(of: actions, timeBase: .startingNow, isSubmit: false)

        #expect(
            lead
                == DockActionLead(
                    unfocusesFirst: true,
                    remaining: [
                        DockTimedAction(offset: 0, action: .haptic(.snap)),
                        DockTimedAction(offset: 0.3, action: .requestState(.collapsed))
                    ]
                ))
    }

    @Test func aLaterUnfocusStaysOnTheClock() {
        let actions = [DockTimedAction(offset: 0.3, action: .unfocusField)]
        let lead = DockKeyboardHandoff.lead(of: actions, timeBase: .startingNow, isSubmit: false)
        #expect(lead == DockActionLead(unfocusesFirst: false, remaining: actions))
    }

    @Test func aRetargetedSequenceKeepsItsUnfocusOnTheClock() {
        let actions = [DockTimedAction(offset: 0, action: .unfocusField)]
        let lead = DockKeyboardHandoff.lead(of: actions, timeBase: .continuing(origin: 5), isSubmit: false)
        #expect(lead == DockActionLead(unfocusesFirst: false, remaining: actions))
    }

    @Test func aSubmitKeepsItsUnfocusOnTheClock() {
        let actions = [DockTimedAction(offset: 0, action: .unfocusField)]
        let lead = DockKeyboardHandoff.lead(of: actions, timeBase: .startingNow, isSubmit: true)
        #expect(lead == DockActionLead(unfocusesFirst: false, remaining: actions))
    }
}
