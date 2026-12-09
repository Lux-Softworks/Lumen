import Testing
@testable import Lumen

struct DockSequenceTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private func sheetFrame(_ height: Double) -> DockFrame {
        DockFrame([.sheetVisibleHeight: height])
    }

    private func sheetSegment(to target: Double, at start: Double, curve: DockCurve = .sheet) -> DockSegment {
        DockSegment(channel: .sheetVisibleHeight, start: start, target: target, curve: curve)
    }

    private func sequence(start: DockFrame, segments: [DockSegment]) -> DockSequence {
        DockSequence(start: start, segments: segments, actions: [], finalState: .search)
    }

    private func largestChannelDifference(_ first: DockFrame, _ second: DockFrame) -> Double {
        DockChannel.allCases.map { abs(first[$0] - second[$0]) }.max() ?? 0
    }

    private var twoStepSheetSequence: DockSequence {
        sequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0), sheetSegment(to: 80, at: 0.5)]
        )
    }

    @Test func frameAtZeroIsTheStartFrame() {
        #expect(twoStepSheetSequence.frame(at: 0)[.sheetVisibleHeight] == 80)
    }

    @Test func frameAfterDurationIsTheFinalFrame() {
        let settled = twoStepSheetSequence
        let difference = largestChannelDifference(settled.frame(at: settled.duration), settled.finalFrame)
        #expect(difference < 1e-9)
        #expect(settled.finalFrame[.sheetVisibleHeight] == 80)
    }

    @Test func finalFrameKeepsTheStartValueOfUntouchedChannels() {
        let untouched = sequence(
            start: DockFrame([.sheetVisibleHeight: 80, .dockAlpha: 0.4]),
            segments: [sheetSegment(to: 570, at: 0)]
        )

        #expect(untouched.finalFrame[.dockAlpha] == 0.4)
        #expect(untouched.finalFrame[.sheetVisibleHeight] == 570)
    }

    @Test func durationIsTheLatestSegmentSettleOrActionOffset() {
        let timed = DockSequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0.1)],
            actions: [DockTimedAction(offset: 0.9, action: .submitSwap)],
            finalState: .search
        )

        #expect(timed.duration == 0.9)
    }

    @Test func twoStepsOnOneChannelSum() {
        let stepped = sequence(
            start: sheetFrame(0),
            segments: [
                sheetSegment(to: 10, at: 0, curve: .instant),
                sheetSegment(to: 4, at: 1, curve: .instant)
            ]
        )

        #expect(stepped.frame(at: 0.5)[.sheetVisibleHeight] == 10)
        #expect(stepped.frame(at: 1)[.sheetVisibleHeight] == 4)
    }

    @Test func instantSegmentResetsEarlierMotionOnItsChannel() {
        let reset = sequence(
            start: sheetFrame(0),
            segments: [sheetSegment(to: 100, at: 0), sheetSegment(to: 7, at: 0.1, curve: .instant)]
        )

        #expect(reset.frame(at: 0.1)[.sheetVisibleHeight] == 7)
        #expect(reset.frame(at: 5)[.sheetVisibleHeight] == 7)
    }

    @Test func retargetIsContinuousAtTheSwitchTime() {
        let original = sequence(start: sheetFrame(80), segments: [sheetSegment(to: 570, at: 0)])

        let next = sequence(
            start: sheetFrame(570),
            segments: [sheetSegment(to: 80, at: 0)]
        )

        let retargeted = original.retargeted(at: 0.2, with: next)
        let atSwitch = retargeted.frame(at: 0.2)[.sheetVisibleHeight]
        let originalAtSwitch = original.frame(at: 0.2)[.sheetVisibleHeight]
        let retargetedLater = retargeted.frame(at: 0.201)[.sheetVisibleHeight]
        let originalLater = original.frame(at: 0.201)[.sheetVisibleHeight]
        #expect(abs(atSwitch - originalAtSwitch) < 1e-9)
        let newSegmentContribution = (80 - 570) * DockCurve.sheet.progress(at: 0.001)
        #expect(abs((retargetedLater - originalLater) - newSegmentContribution) < 1e-9)
    }

    @Test func retargetEndsAtTheNewTarget() {
        let original = sequence(start: sheetFrame(80), segments: [sheetSegment(to: 570, at: 0)])
        let next = sequence(start: sheetFrame(570), segments: [sheetSegment(to: 80, at: 0)])
        #expect(original.retargeted(at: 0.2, with: next).finalFrame == next.finalFrame)
    }

    @Test func retargetFreezesAChannelTheNextSequenceDoesNotMove() {
        let original = DockSequence(
            start: DockFrame([.sheetVisibleHeight: 80, .backdropAlpha: 0]),
            segments: [
                sheetSegment(to: 570, at: 0),
                DockSegment(channel: .backdropAlpha, start: 0, target: 1, curve: .sheet)
            ],
            actions: [],
            finalState: .search
        )

        let next = DockSequence(
            start: DockFrame([.sheetVisibleHeight: 570, .backdropAlpha: 0.25]),
            segments: [sheetSegment(to: 80, at: 0)],
            actions: [],
            finalState: .collapsed
        )

        let retargeted = original.retargeted(at: 0.1, with: next)
        #expect(retargeted.frame(at: 5)[.backdropAlpha] == 0.25)
    }

    @Test func retargetTakesTheNextSequencesActionsShiftedAndFinalState() {
        let original = DockSequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0)],
            actions: [DockTimedAction(offset: 0, action: .focusField)],
            finalState: .search
        )

        let next = DockSequence(
            start: sheetFrame(570),
            segments: [sheetSegment(to: 80, at: 0)],
            actions: [DockTimedAction(offset: 0.5, action: .unfocusField)],
            finalState: .collapsed
        )

        let retargeted = original.retargeted(at: 0.25, with: next)
        #expect(retargeted.actions == [DockTimedAction(offset: 0.75, action: .unfocusField)])
        #expect(retargeted.finalState == .collapsed)
    }

    @Test(arguments: [0.1, 0.3, 0.6])
    func frozenFrameEqualsFrameAtElapsedTime(elapsed: Double) {
        let busy = DockSequence(
            start: DockFrame([.sheetVisibleHeight: 80, .dockAlpha: 1, .dockOffset: 0]),
            segments: [
                sheetSegment(to: 570, at: 0),
                sheetSegment(to: 80, at: 0.5, curve: .instant),
                sheetSegment(to: 300, at: 0.5),
                DockSegment(channel: .dockAlpha, start: 0, target: 0, curve: .surfaceFade),
                DockSegment(channel: .dockAlpha, start: 0.3, target: 1, curve: .submitReturn),
                DockSegment(channel: .dockOffset, start: 0.3, target: 80, curve: .instant),
                DockSegment(channel: .dockOffset, start: 0.3, target: 0, curve: .submitReturn)
            ],
            actions: [],
            finalState: .collapsed
        )

        let frozen = busy.pruned(before: elapsed)
        #expect(largestChannelDifference(frozen.frame(at: elapsed), busy.frame(at: elapsed)) < 1e-9)
        #expect(largestChannelDifference(frozen.frame(at: elapsed + 0.2), busy.frame(at: elapsed + 0.2)) < 1e-9)
        #expect(largestChannelDifference(frozen.finalFrame, busy.finalFrame) < 1e-9)
    }

    @Test func prunedFoldsSettledSegmentsIntoTheStartFrame() {
        let settled = sequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0), sheetSegment(to: 400, at: 0.1)]
        )

        let frozen = settled.pruned(before: 1)
        #expect(frozen.segments.isEmpty)
        #expect(frozen.start[.sheetVisibleHeight] == 400)
    }

    @Test func prunedKeepsASettledSegmentThatFollowsAnUnsettledOne() {
        let mixed = sequence(
            start: sheetFrame(80),
            segments: [
                sheetSegment(to: 570, at: 1),
                sheetSegment(to: 400, at: 0, curve: .iconFade)
            ]
        )

        #expect(mixed.pruned(before: 0.5).segments.count == 2)
    }

    @Test func prunedDropsSegmentsBeforeTheLatestSettledInstant() {
        let reset = sequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 5), sheetSegment(to: 3, at: 0, curve: .instant)]
        )

        let frozen = reset.pruned(before: 1)
        #expect(frozen.segments.isEmpty)
        #expect(frozen.start[.sheetVisibleHeight] == 3)
    }

    @Test func prunedKeepsEveryAction() {
        let acting = DockSequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0)],
            actions: [DockTimedAction(offset: 0.1, action: .focusField)],
            finalState: .search
        )

        #expect(acting.pruned(before: 5).actions == acting.actions)
    }

    @Test func buildingTheSameSequenceTwiceIsEqual() {
        let collapsed = DockLayout.frame(for: .collapsed, geometry: Self.phoneGeometry, carryingCoverFrom: nil)

        let first = DockTimeline.transition(
            from: collapsed, fromState: .collapsed, to: .search, geometry: Self.phoneGeometry, reduceMotion: false
        )

        let second = DockTimeline.transition(
            from: collapsed, fromState: .collapsed, to: .search, geometry: Self.phoneGeometry, reduceMotion: false
        )

        #expect(first == second)
    }
}

struct DockSequenceOffsetTests {
    private var clearFadingIn: DockSequence {
        DockSequence(
            start: DockFrame([.clearAlpha: 0, .fieldTrailingReserve: 28.5, .sheetVisibleHeight: 80]),
            segments: [
                DockSegment(channel: .fieldTrailingReserve, start: 0, target: 72.5, curve: .sheet),
                DockSegment(channel: .sheetVisibleHeight, start: 0, target: 570, curve: .sheet)
            ],
            actions: [],
            finalState: .search
        )
    }

    @Test func offsettingAChannelMovesItsStartValue() {
        let offset = clearFadingIn.offsetting([.fieldTrailingReserve: -44])

        #expect(offset.frame(at: 0)[.fieldTrailingReserve] == -15.5)
    }

    @Test func offsettingAChannelMovesItsFinalValue() {
        let offset = clearFadingIn.offsetting([.fieldTrailingReserve: -44])

        #expect(offset.finalFrame[.fieldTrailingReserve] == 28.5)
    }

    @Test func offsettingAChannelWithoutSegmentsMovesItsValueAtEveryTime() {
        let offset = clearFadingIn.offsetting([.clearAlpha: 1])

        #expect(offset.frame(at: 0.1)[.clearAlpha] == 1)
        #expect(offset.finalFrame[.clearAlpha] == 1)
    }

    @Test func offsettingAChannelLeavesOtherChannelsAlone() {
        let offset = clearFadingIn.offsetting([.fieldTrailingReserve: -44])

        #expect(offset.finalFrame[.sheetVisibleHeight] == 570)
    }

    @Test func offsettingAFrameMovesOnlyTheNamedChannel() {
        let frame = DockFrame([.clearAlpha: 0, .fieldTrailingReserve: 28.5]).offsetting([.clearAlpha: 1])

        #expect(frame[.clearAlpha] == 1)
        #expect(frame[.fieldTrailingReserve] == 28.5)
    }
}

struct DockSequenceReplacementTests {
    private func sheetFrame(_ height: Double) -> DockFrame {
        DockFrame([.sheetVisibleHeight: height])
    }

    private func sheetSegment(to target: Double, at start: Double, curve: DockCurve = .sheet) -> DockSegment {
        DockSegment(channel: .sheetVisibleHeight, start: start, target: target, curve: curve)
    }

    private func sequence(start: DockFrame, segments: [DockSegment]) -> DockSequence {
        DockSequence(start: start, segments: segments, actions: [], finalState: .search)
    }

    private var twoStepSheetSequence: DockSequence {
        sequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0), sheetSegment(to: 80, at: 0.5)]
        )
    }

    @Test func replacedMotionContinuesFromTheValueAtTheHandoff() {
        let original = twoStepSheetSequence
        let replaced = original.replacingMotion(of: .sheetVisibleHeight, from: 0.2, to: 570, curve: .sheet)
        let gap = abs(replaced.frame(at: 0.2)[.sheetVisibleHeight] - original.frame(at: 0.2)[.sheetVisibleHeight])
        #expect(gap < 1e-9)
    }

    @Test func replacedMotionFollowsOnlyTheNewCurveAfterTheHandoff() {
        let original = twoStepSheetSequence
        let handoffHeight = original.frame(at: 0.2)[.sheetVisibleHeight]
        let replaced = original.replacingMotion(of: .sheetVisibleHeight, from: 0.2, to: 570, curve: .sheet)
        let expected = handoffHeight + (570 - handoffHeight) * DockCurve.sheet.progress(at: 0.4)
        #expect(abs(replaced.frame(at: 0.6)[.sheetVisibleHeight] - expected) < 1e-9)
    }

    @Test func replacedMotionSettlesOnTheNewTarget() {
        let replaced = twoStepSheetSequence.replacingMotion(of: .sheetVisibleHeight, from: 0.2, to: 570, curve: .sheet)
        #expect(replaced.finalFrame[.sheetVisibleHeight] == 570)
        #expect(abs(replaced.frame(at: replaced.duration)[.sheetVisibleHeight] - 570) < 1e-9)
    }

    @Test func instantReplacementPinsTheChannelFromTheHandoff() {
        let replaced = twoStepSheetSequence.replacingMotion(
            of: .sheetVisibleHeight, from: 0.2, to: 300, curve: .instant)

        #expect(replaced.frame(at: 0.2)[.sheetVisibleHeight] == 300)
        #expect(replaced.frame(at: 0.9)[.sheetVisibleHeight] == 300)
    }

    @Test func pruningAfterAnInstantReplacementStartsFromThePinnedValue() {
        let replaced = twoStepSheetSequence.replacingMotion(
            of: .sheetVisibleHeight, from: 0.2, to: 300, curve: .instant)

        #expect(replaced.pruned(before: 0.3).frame(at: 0.3)[.sheetVisibleHeight] == 300)
    }

    @Test func replacingOneChannelLeavesOtherChannelsMoving() {
        let original = sequence(
            start: DockFrame([.sheetVisibleHeight: 80, .pillProgress: 0]),
            segments: [
                sheetSegment(to: 570, at: 0),
                DockSegment(channel: .pillProgress, start: 0, target: 1, curve: .sheet)
            ]
        )

        let replaced = original.replacingMotion(of: .sheetVisibleHeight, from: 0.1, to: 570, curve: .instant)
        #expect(replaced.frame(at: 0.3)[.pillProgress] == original.frame(at: 0.3)[.pillProgress])
    }

    @Test func replacingMotionKeepsTheActionsAndFinalState() {
        let original = DockSequence(
            start: sheetFrame(80),
            segments: [sheetSegment(to: 570, at: 0)],
            actions: [DockTimedAction(offset: 0.3, action: .focusField)],
            finalState: .search
        )

        let replaced = original.replacingMotion(of: .sheetVisibleHeight, from: 0.1, to: 570, curve: .sheet)
        #expect(replaced.actions == original.actions)
        #expect(replaced.finalState == .search)
    }
}
