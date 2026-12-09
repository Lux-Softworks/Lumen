import Testing
@testable import Lumen

struct DockPanTests {
    private let expandedHeight = 570.84

    @Test func resistanceIsLinearNearZeroAndCapped() {
        #expect(abs(DockPan.resisted(1) - 0.99917) < 0.0001)
        #expect(DockPan.resisted(10_000) < 600)
        #expect(DockPan.resisted(-5) == 0)
    }

    @Test func collapsedDragUpRisesWithResistanceUpToSearchHeight() {
        let partial = DockPan.visibleHeight(
            translation: -100, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)

        let huge = DockPan.visibleHeight(
            translation: -10_000, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)

        #expect(abs(partial - 172.11097) < 0.001)
        #expect(huge == expandedHeight)
    }

    @Test func collapsedDragDownSinksAtAThirdToTheSliver() {
        let small = DockPan.visibleHeight(
            translation: 30, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)

        let huge = DockPan.visibleHeight(
            translation: 10_000, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)

        #expect(abs(small - 69.75818) < 0.001)
        #expect(huge == 20)
    }

    @Test func expandedDragDownFollowsTheFinger() {
        let dragged = DockPan.visibleHeight(
            translation: 100, startHeight: expandedHeight, isExpanded: true, expandedHeight: expandedHeight)

        let huge = DockPan.visibleHeight(
            translation: 10_000, startHeight: expandedHeight, isExpanded: true, expandedHeight: expandedHeight)

        #expect(abs(dragged - 470.84) < 0.001)
        #expect(huge == 20)
    }

    @Test func expandedDragUpOverscrollsWithResistance() {
        let overscrolled = DockPan.visibleHeight(
            translation: -100, startHeight: expandedHeight, isExpanded: true, expandedHeight: expandedHeight)

        #expect(abs(overscrolled - 662.95097) < 0.001)
    }

    @Test func expandedWithNoDragStaysAtExpandedHeight() {
        #expect(
            DockPan.visibleHeight(
                translation: 0, startHeight: expandedHeight, isExpanded: true, expandedHeight: expandedHeight)
                == expandedHeight)

        #expect(
            DockPan.visibleHeight(translation: 0, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)
                == 80)
    }

    @Test func expandedStaysOpenBelowBothReleaseThresholds() {
        #expect(DockPan.shouldExpand(translation: 99, velocity: 0, isExpanded: true))
        #expect(DockPan.shouldExpand(translation: 0, velocity: 499, isExpanded: true))
    }

    @Test func expandedCollapsesAtEitherReleaseThreshold() {
        #expect(!DockPan.shouldExpand(translation: 100, velocity: 0, isExpanded: true))
        #expect(!DockPan.shouldExpand(translation: 0, velocity: 500, isExpanded: true))
    }

    @Test func collapsedOpensPastEitherReleaseThreshold() {
        #expect(DockPan.shouldExpand(translation: -51, velocity: 0, isExpanded: false))
        #expect(DockPan.shouldExpand(translation: 0, velocity: -501, isExpanded: false))
    }

    @Test func collapsedStaysClosedAtOrInsideBothReleaseThresholds() {
        #expect(!DockPan.shouldExpand(translation: -50, velocity: 0, isExpanded: false))
        #expect(!DockPan.shouldExpand(translation: 0, velocity: -500, isExpanded: false))
    }

    @Test func collapsedProgressFollowsResistedUpwardDrag() {
        let progress = DockPan.progress(
            visibleHeight: 172.11097,
            startHeight: 80,
            startProgress: 0,
            expandedHeight: expandedHeight
        )

        #expect(abs(progress - 0.18766) < 0.0001)
    }

    @Test func expandedProgressFallsAsTheDockIsDraggedDown() {
        let progress = DockPan.progress(
            visibleHeight: 325.42,
            startHeight: expandedHeight,
            startProgress: 1,
            expandedHeight: expandedHeight
        )

        #expect(abs(progress - 0.5) < 0.0001)
    }

    @Test func progressIsClampedToUnitRange() {
        #expect(
            DockPan.progress(visibleHeight: 20, startHeight: 80, startProgress: 0, expandedHeight: expandedHeight) == 0)

        #expect(
            DockPan.progress(visibleHeight: 900, startHeight: 80, startProgress: 0, expandedHeight: expandedHeight) == 1
        )

        #expect(
            DockPan.progress(
                visibleHeight: 662.95, startHeight: expandedHeight, startProgress: 1, expandedHeight: expandedHeight)
                == 1
        )

        #expect(
            DockPan.progress(
                visibleHeight: 20, startHeight: expandedHeight, startProgress: 1, expandedHeight: expandedHeight) == 0
        )
    }

    @Test func progressIsZeroWhenThereIsNoTravel() {
        #expect(DockPan.progress(visibleHeight: 172, startHeight: 80, startProgress: 0, expandedHeight: 80) == 0)
    }

    @Test func cornerFollowsVisibleHeight() {
        #expect(
            DockPan.cornerRadius(
                visibleHeight: 80, startHeight: 80, startCornerRadius: 0, expandedHeight: expandedHeight) == 0)

        #expect(
            DockPan.cornerRadius(
                visibleHeight: 570.84, startHeight: 80, startCornerRadius: 0, expandedHeight: expandedHeight) == 40)

        #expect(
            abs(
                DockPan.cornerRadius(
                    visibleHeight: 325.42, startHeight: 80, startCornerRadius: 0, expandedHeight: expandedHeight) - 20)
                < 0.001)
    }

    @Test func cornerStaysWithinZeroAndRaisedRadius() {
        #expect(
            DockPan.cornerRadius(
                visibleHeight: 20, startHeight: 80, startCornerRadius: 0, expandedHeight: expandedHeight) == 0)

        #expect(
            DockPan.cornerRadius(
                visibleHeight: 900, startHeight: 80, startCornerRadius: 0, expandedHeight: expandedHeight) == 40)
    }

    @Test func smallMovesKeepTheKeyboard() {
        #expect(!DockPan.dismissesKeyboard(translation: 10))
        #expect(!DockPan.dismissesKeyboard(translation: -10))
        #expect(DockPan.dismissesKeyboard(translation: 10.5))
        #expect(DockPan.dismissesKeyboard(translation: -10.5))
    }

    @Test func panGrabbedWhileRisingToSearchFollowsTheFingerFromTheFrozenHeight() {
        let draggedDown = DockPan.visibleHeight(
            translation: 40, startHeight: 250, isExpanded: true, expandedHeight: expandedHeight)

        let draggedUp = DockPan.visibleHeight(
            translation: -100, startHeight: 250, isExpanded: true, expandedHeight: expandedHeight)

        #expect(draggedDown == 210)
        #expect(abs(draggedUp - 342.11097) < 0.001)
    }

    @Test func panGrabbedWhileDismissingFollowsTheFingerFromTheFrozenHeight() {
        let draggedDown = DockPan.visibleHeight(
            translation: 30, startHeight: 400, isExpanded: false, expandedHeight: expandedHeight)

        let draggedUp = DockPan.visibleHeight(
            translation: -100, startHeight: 400, isExpanded: false, expandedHeight: expandedHeight)

        #expect(abs(draggedDown - 389.75818) < 0.001)
        #expect(abs(draggedUp - 492.11097) < 0.001)
    }

    @Test func panGrabbedWhileCollapsingFromAboveSearchHeightDoesNotSnapDown() {
        let draggedUp = DockPan.visibleHeight(
            translation: -100, startHeight: 700, isExpanded: false, expandedHeight: expandedHeight)

        #expect(draggedUp == 700)
    }

    @Test func pillProgressGrabbedMidMotionMovesFromTheFrozenProgress() {
        let progress = DockPan.progress(
            visibleHeight: 210, startHeight: 250, startProgress: 0.6, expandedHeight: expandedHeight)

        #expect(abs(progress - 0.51851) < 0.0001)
    }

    @Test func cornerGrabbedMidMotionMovesFromTheFrozenRadius() {
        let corner = DockPan.cornerRadius(
            visibleHeight: 210, startHeight: 250, startCornerRadius: 25, expandedHeight: expandedHeight)

        #expect(abs(corner - 21.74028) < 0.0001)
    }

    @Test func panFromRestGivesTheSameValuesAsBeforeTheFrozenStart() {
        let risen = DockPan.visibleHeight(
            translation: -100, startHeight: 80, isExpanded: false, expandedHeight: expandedHeight)

        let lowered = DockPan.visibleHeight(
            translation: 100, startHeight: expandedHeight, isExpanded: true, expandedHeight: expandedHeight)

        let loweredProgress = DockPan.progress(
            visibleHeight: 470.84,
            startHeight: expandedHeight,
            startProgress: 1,
            expandedHeight: expandedHeight
        )

        let loweredCorner = DockPan.cornerRadius(
            visibleHeight: 470.84,
            startHeight: expandedHeight,
            startCornerRadius: 40,
            expandedHeight: expandedHeight
        )

        #expect(abs(risen - 172.11097) < 0.001)
        #expect(abs(lowered - 470.84) < 0.001)
        #expect(abs(loweredProgress - 0.79627) < 0.0001)
        #expect(abs(loweredCorner - 31.85070) < 0.0001)
    }
}

struct DockPanReleaseTargetTests {
    @Test func collapsedDragPastTheThresholdOpensSearch() {
        #expect(DockPan.releaseTarget(startState: .collapsed, expands: true, appState: .collapsed) == .search)
    }

    @Test func collapsedDragLetGoEarlyReturnsToCollapsed() {
        #expect(DockPan.releaseTarget(startState: .collapsed, expands: false, appState: .collapsed) == .collapsed)
    }

    @Test func expandedDragPastTheThresholdCollapses() {
        #expect(DockPan.releaseTarget(startState: .knowledge, expands: false, appState: .knowledge) == .collapsed)
    }

    @Test func expandedDragLetGoEarlyStaysInItsState() {
        #expect(DockPan.releaseTarget(startState: .knowledge, expands: true, appState: .knowledge) == .knowledge)
    }

    @Test func letGoBackAtTheStartSettlesWhereThePageLoadMovedTheDock() {
        #expect(DockPan.releaseTarget(startState: .hidden, expands: false, appState: .collapsed) == .collapsed)
    }

    @Test func dragThatOpensSearchWinsOverAPageLoadMidDrag() {
        #expect(DockPan.releaseTarget(startState: .hidden, expands: true, appState: .collapsed) == .search)
    }

    @Test func letGoBackAtTheStartWithNoAppStateReturnsToTheStart() {
        #expect(DockPan.releaseTarget(startState: .hidden, expands: false, appState: nil) == .hidden)
    }
}
