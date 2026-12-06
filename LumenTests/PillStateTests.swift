import CoreGraphics
import Testing
@testable import Lumen

struct PillStateTests {
    @Test func restingDockKeepsPillClosed() {
        #expect(PillState(dock: .collapsed) == .closed)
        #expect(PillState(dock: .hidden) == .closed)
    }

    @Test func everyRaisedDockOpensPill() {
        #expect(PillState(dock: .launchPeek) == .open)
        #expect(PillState(dock: .search) == .open)
        #expect(PillState(dock: .browserSettings) == .open)
        #expect(PillState(dock: .siteSettings) == .open)
        #expect(PillState(dock: .knowledge) == .open)
        #expect(PillState(dock: .submittingSearch) == .open)
    }

    @Test func closedPillTargetsZeroProgressAndOpenPillTargetsOne() {
        #expect(PillState.closed.progress == 0)
        #expect(PillState.open.progress == 1)
    }

    @Test func widthGrowsFromClosedToOpenWithProgress() {
        #expect(PillState.width(progress: 0, closedWidth: 80, openWidth: 360) == 80)
        #expect(PillState.width(progress: 0.5, closedWidth: 80, openWidth: 360) == 220)
        #expect(PillState.width(progress: 1, closedWidth: 80, openWidth: 360) == 360)
    }

    @Test func widthStaysWithinClosedAndOpenWhenProgressOvershoots() {
        #expect(PillState.width(progress: 1.2, closedWidth: 80, openWidth: 360) == 360)
        #expect(PillState.width(progress: -0.2, closedWidth: 80, openWidth: 360) == 80)
    }

    @Test func unmeasuredRowGivesZeroWidthPill() {
        #expect(PillState.width(progress: 0, closedWidth: 80, openWidth: 0) == 0)
        #expect(PillState.width(progress: 1, closedWidth: 80, openWidth: 0) == 0)
    }

    @Test func rowNarrowerThanClosedPillCapsWidthAtRow() {
        #expect(PillState.width(progress: 0, closedWidth: 80, openWidth: 60) == 60)
        #expect(PillState.width(progress: 1, closedWidth: 80, openWidth: 60) == 60)
    }

    @Test func pillStaysClosedWhileDockIsDraggedUp() {
        #expect(PillState.width(progress: 0.6, closedWidth: 80, openWidth: 360, isDockDraggingUp: true) == 80)
        #expect(PillState.width(progress: 1, closedWidth: 80, openWidth: 360, isDockDraggingUp: true) == 80)
    }

    @Test func pillOpensOnceDockIsReleased() {
        #expect(PillState.width(progress: 0.5, closedWidth: 80, openWidth: 360, isDockDraggingUp: false) == 220)
    }

    @Test func edgeContentMovesInWithThePillEdge() {
        #expect(PillState.edgeInset(progress: 0, openWidth: 360) == 140)
        #expect(PillState.edgeInset(progress: 0.5, openWidth: 360) == 70)
        #expect(PillState.edgeInset(progress: 1, openWidth: 360) == 0)
    }

    @Test func edgeContentStaysAtClosedEdgeWhileDockIsDraggedUp() {
        #expect(PillState.edgeInset(progress: 0.6, openWidth: 360, isDockDraggingUp: true) == 140)
    }

    @Test func edgeContentStaysPutUntilRowIsMeasured() {
        #expect(PillState.edgeInset(progress: 0.5, openWidth: 0) == 0)
    }

    @Test func searchTextStartsWhereTheGlassSitsInTheClosedPill() {
        let offset = PillState.searchTextOffset(progress: 0, openWidth: 360, glassLeadingInset: 30, restingInset: 72)
        #expect(offset == 98)
    }

    @Test func searchTextRestsLeftAlignedInTheOpenPill() {
        let offset = PillState.searchTextOffset(progress: 1, openWidth: 360, glassLeadingInset: 30, restingInset: 72)
        #expect(offset == 0)
    }

    @Test func searchTextTravelsWithTheLeadingEdgeHalfway() {
        let offset = PillState.searchTextOffset(progress: 0.5, openWidth: 360, glassLeadingInset: 30, restingInset: 72)
        #expect(offset == 49)
    }

    @Test func dockCornerSharesItsCentreWithThePillEnds() {
        #expect(PillState.dockCornerRadius == 40)
        #expect(PillState.dockCornerRadius - PillState.edgeGap == PillState.height / 2)
    }

    @Test func endContentSitsCentredInThePillEndCap() {
        #expect(PillState.endCapInset(contentWidth: 19) == 15.5)
        #expect(PillState.endCapInset(contentWidth: 44) == 3)
    }

    @Test func endContentWiderThanThePillGetsNoInset() {
        #expect(PillState.endCapInset(contentWidth: 60) == 0)
    }

    @Test func glassAndSearchRowOverlapSoThePillIsNeverBlank() {
        let glassOpacity = PillState.rampOpacity(progress: 0.25, from: PillState.glassFadedOutProgress, to: 0)
        let searchRowOpacity = PillState.rampOpacity(
            progress: 0.25,
            from: PillState.searchRowStartProgress,
            to: PillState.searchRowSettledProgress
        )
        #expect(glassOpacity > 0)
        #expect(searchRowOpacity > 0)
    }

    @Test func dockControlsAreGoneByTheHandoff() {
        #expect(PillState.rampOpacity(progress: 0, from: 0.25, to: 0) == 1)
        #expect(PillState.rampOpacity(progress: 0.125, from: 0.25, to: 0) == 0.5)
        #expect(PillState.rampOpacity(progress: 0.25, from: 0.25, to: 0) == 0)
        #expect(PillState.rampOpacity(progress: 0.9, from: 0.25, to: 0) == 0)
    }

    @Test func searchRowAppearsBetweenHandoffAndSettle() {
        #expect(PillState.rampOpacity(progress: 0.25, from: 0.25, to: 0.75) == 0)
        #expect(PillState.rampOpacity(progress: 0.5, from: 0.25, to: 0.75) == 0.5)
        #expect(PillState.rampOpacity(progress: 0.75, from: 0.25, to: 0.75) == 1)
        #expect(PillState.rampOpacity(progress: 1, from: 0.25, to: 0.75) == 1)
    }
}
