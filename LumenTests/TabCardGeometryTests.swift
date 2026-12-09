import CoreGraphics
import Testing
@testable import Lumen

struct TabCardGeometryTests {
    private let phone = TabCardGeometry(screenSize: CGSize(width: 393, height: 852), statusBarHeight: 59)

    @Test func cardIsTheScreenShrunkByTheCardScale() {
        #expect(abs(phone.cardWidth - 271.17) < 0.001)
        #expect(abs(phone.cardHeight - 587.88) < 0.001)
    }

    @Test func cardHeaderIsTheStatusBarShrunkByTheCardScale() {
        #expect(abs(phone.cardHeaderHeight - 40.71) < 0.001)
    }

    @Test func cardImageKeepsThePageAspectRatio() {
        let imageAspect = (phone.cardHeight - phone.cardHeaderHeight) / phone.cardWidth
        let pageAspect: CGFloat = (852 - 59) / 393

        #expect(abs(imageAspect - pageAspect) < 0.000_001)
    }

    @Test func swipedCardLeavesTheScreenOnceItsBottomPassesTheTopEdge() {
        #expect(abs(phone.swipeExitOffset - -679.94) < 0.001)
    }

    @Test func cardsSitCenteredBetweenTheTopAndTheToolbar() {
        #expect(abs(phone.topSpace - 92.06) < 0.001)
        #expect(abs(phone.horizontalPadding - 60.915) < 0.001)
    }

    @Test func centeredCardFrameIsTheUnscaledCard() {
        let frame = phone.visualFrame(slotOffset: 0)

        #expect(abs(frame.minX - 60.915) < 0.001)
        #expect(abs(frame.minY - 92.06) < 0.001)
        #expect(abs(frame.width - 271.17) < 0.001)
        #expect(abs(frame.height - 587.88) < 0.001)
    }

    @Test func rightNeighbourSitsNinetyPercentOfACardAwayAtOneHundredTwoPercent() {
        let frame = phone.visualFrame(slotOffset: 1)

        #expect(abs(frame.midX - 440.553) < 0.001)
        #expect(abs(frame.midY - 386) < 0.001)
        #expect(abs(frame.width - 276.5934) < 0.001)
    }

    @Test func cardScaleSaturatesOnBothSides() {
        #expect(TabCardGeometry.cardScale(slotOffset: -10) == 0.90)
        #expect(TabCardGeometry.cardScale(slotOffset: 10) == 1.04)
    }

    @Test func leftStackCardsSlideUnderTheCenteredCard() {
        #expect(abs(phone.visualDisplacement(slotOffset: -1) - -104.2223) < 0.001)
    }

    @Test func measuredFrameAppliesTheCardScaleAndOffset() {
        let nominal = CGRect(x: 100, y: 50, width: 200, height: 400)

        let frame = TabCardGeometry.visualFrame(nominal: nominal, scale: 0.9, xOffset: -30)

        #expect(frame == CGRect(x: 80, y: 70, width: 180, height: 360))
    }

    @Test func slotZoomTargetResolvesToTheSlotFrame() {
        #expect(phone.frame(for: .slot(1)) == phone.visualFrame(slotOffset: 1))
    }

    @Test func measuredZoomTargetIsUsedAsIs() {
        let measured = CGRect(x: 12, y: 34, width: 56, height: 78)

        #expect(phone.frame(for: .frame(measured, slotOffset: 0)) == measured)
    }

    @Test func cardTitleFadesOutWithinTwoFifthsOfASlot() {
        #expect(TabCardGeometry.headerTitleOpacity(slotOffset: 0) == 1)
        #expect(abs(TabCardGeometry.headerTitleOpacity(slotOffset: -0.2) - 0.5) < 0.000_001)
        #expect(TabCardGeometry.headerTitleOpacity(slotOffset: 0.4) == 0)
        #expect(TabCardGeometry.headerTitleOpacity(slotOffset: 1) == 0)
    }

    @Test func zoomHeaderIsInvisibleAtFullScreen() {
        let fade = TabCardGeometry.zoomHeaderFade(progress: 0, target: .slot(0))

        #expect(fade == TabCardGeometry.HeaderFade(iconOpacity: 0, titleOpacity: 0))
    }

    @Test func zoomHeaderMatchesTheCenteredCardAtTheCardEnd() {
        let fade = TabCardGeometry.zoomHeaderFade(progress: 1, target: .slot(0))

        #expect(fade == TabCardGeometry.HeaderFade(iconOpacity: 1, titleOpacity: 1))
    }

    @Test func zoomHeaderMatchesTheRightNeighbourWhoseTitleIsHidden() {
        let fade = TabCardGeometry.zoomHeaderFade(progress: 1, target: .slot(1))

        #expect(fade == TabCardGeometry.HeaderFade(iconOpacity: 1, titleOpacity: 0))
    }

    @Test func zoomHeaderMatchesTheTappedCardsOwnTitleOpacity() {
        let tapped = CGRect(x: 10, y: 20, width: 30, height: 40)

        let fade = TabCardGeometry.zoomHeaderFade(progress: 1, target: .frame(tapped, slotOffset: -0.2))

        #expect(fade.iconOpacity == 1)
        #expect(abs(fade.titleOpacity - 0.5) < 0.000_001)
    }

    @Test func zoomHeaderFadesInProportionToProgress() {
        let fade = TabCardGeometry.zoomHeaderFade(progress: 0.5, target: .slot(0))

        #expect(fade == TabCardGeometry.HeaderFade(iconOpacity: 0.5, titleOpacity: 0.5))
    }

    @Test func screensWithAHomeIndicatorHaveRoundedCorners() {
        #expect(TabCardGeometry.screenCornerRadius(bottomSafeAreaInset: 34) == 39)
        #expect(TabCardGeometry.screenCornerRadius(bottomSafeAreaInset: 0) == 0)
    }

    @Test func zoomCornerStartsAtTheScreenCorner() {
        #expect(TabCardGeometry.zoomCornerRadius(progress: 0, screenCornerRadius: 39) == 39)
    }

    @Test func zoomCornerEndsAtTheCardCornerBeforeScaling() {
        let radius = TabCardGeometry.zoomCornerRadius(progress: 1, screenCornerRadius: 39)

        #expect(abs(radius * TabCardGeometry.scale - 16) < 0.000_001)
    }

    @Test func zoomOutlineTopStartsAtTheTopOfTheScreen() {
        #expect(TabCardGeometry.zoomOutlineTop(progress: 0, headerSlotHeight: 59) == 0)
    }

    @Test func zoomOutlineTopEndsOnThePageTopEdgeSoTheStripIsHidden() {
        #expect(TabCardGeometry.zoomOutlineTop(progress: 1, headerSlotHeight: 59) == 59)
    }

    @Test func zoomOutlineTopMeetsTheBottomOfTheDescendingHeader() {
        #expect(TabCardGeometry.zoomHeaderLift(progress: 0.25, headerSlotHeight: 60) == -45)
        #expect(TabCardGeometry.zoomOutlineTop(progress: 0.25, headerSlotHeight: 60) == 15)
    }

    @Test func zoomHeaderSitsInTheCardHeaderWhenShrunk() {
        #expect(TabCardGeometry.zoomHeaderLift(progress: 1, headerSlotHeight: 59) == 0)
    }

    @Test func zoomHeaderSitsJustAboveTheStripTopAtFullScreen() {
        #expect(TabCardGeometry.zoomHeaderLift(progress: 0, headerSlotHeight: 59) == -59)
    }

    @Test func zoomHeaderRisesInProportionToTheExpansion() {
        #expect(TabCardGeometry.zoomHeaderLift(progress: 0.25, headerSlotHeight: 60) == -45)
    }
}
