import Testing
@testable import Lumen

struct DockScrollHideTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    @Test func scrollingDownHidesByTheDistanceScrolled() {
        let hide = DockScrollHide(amount: 0).scrolled(to: 500, by: 30, maxOffset: 2000)

        #expect(hide.amount == 0.5)
    }

    @Test func scrollingUpRevealsByTheDistanceScrolled() {
        let hide = DockScrollHide(amount: 1).scrolled(to: 500, by: -15, maxOffset: 2000)

        #expect(hide.amount == 0.75)
    }

    @Test func hideAmountStopsAtFullyHidden() {
        let hide = DockScrollHide(amount: 0.5).scrolled(to: 500, by: 100, maxOffset: 2000)

        #expect(hide.amount == 1)
    }

    @Test func hideAmountStopsAtFullyShown() {
        let hide = DockScrollHide(amount: 0.5).scrolled(to: 500, by: -100, maxOffset: 2000)

        #expect(hide.amount == 0)
    }

    @Test func nearTheTopTheDockShowsFully() {
        let hide = DockScrollHide(amount: 1).scrolled(to: 50, by: 10, maxOffset: 2000)

        #expect(hide.amount == 0)
    }

    @Test func bouncingPastTheBottomLeavesTheDockAlone() {
        let hide = DockScrollHide(amount: 1).scrolled(to: 2010, by: -10, maxOffset: 2000)

        #expect(hide.amount == 1)
    }

    @Test func flickingDownHidesEvenWhenBarelyHidden() {
        let target = DockScrollHide(amount: 0.2).released(pageVelocity: 300, at: 500)

        #expect(target == .hidden)
    }

    @Test func flickingUpShowsEvenWhenNearlyHidden() {
        let target = DockScrollHide(amount: 0.9).released(pageVelocity: -300, at: 500)

        #expect(target == .collapsed)
    }

    @Test func stillReleasePastHalfwayHides() {
        let target = DockScrollHide(amount: 0.6).released(pageVelocity: 0, at: 500)

        #expect(target == .hidden)
    }

    @Test func stillReleaseBeforeHalfwayShows() {
        let target = DockScrollHide(amount: 0.4).released(pageVelocity: 0, at: 500)

        #expect(target == .collapsed)
    }

    @Test func stillReleaseExactlyHalfwayShows() {
        let target = DockScrollHide(amount: 0.5).released(pageVelocity: 0, at: 500)

        #expect(target == .collapsed)
    }

    @Test func releaseNearTheTopShowsEvenOnAFlickDown() {
        let target = DockScrollHide(amount: 1).released(pageVelocity: 500, at: 50)

        #expect(target == .collapsed)
    }

    @Test func halfHiddenFrameLowersTheSheetHalfway() {
        let frame = DockScrollHide(amount: 0.5).frame(geometry: Self.phoneGeometry, carryingCoverFrom: nil)

        #expect(frame[.sheetVisibleHeight] == 50)
    }

    @Test func endsOfTheScrubMatchTheRestingFrames() {
        let shown = DockScrollHide(amount: 0).frame(geometry: Self.phoneGeometry, carryingCoverFrom: nil)
        let hidden = DockScrollHide(amount: 1).frame(geometry: Self.phoneGeometry, carryingCoverFrom: nil)

        #expect(shown == DockLayout.frame(for: .collapsed, geometry: Self.phoneGeometry, carryingCoverFrom: nil))
        #expect(hidden == DockLayout.frame(for: .hidden, geometry: Self.phoneGeometry, carryingCoverFrom: nil))
    }

    @Test func amountIsReadBackFromTheSheetHeight() {
        #expect(DockScrollHide(visibleHeight: 50).amount == 0.5)
        #expect(DockScrollHide(visibleHeight: 300).amount == 0)
        #expect(DockScrollHide(visibleHeight: 10).amount == 1)
    }

    @Test func snapBetweenShownAndHiddenCanBeInterrupted() {
        let shown = DockLayout.frame(for: .collapsed, geometry: Self.phoneGeometry, carryingCoverFrom: nil)
        let hidden = DockLayout.frame(for: .hidden, geometry: Self.phoneGeometry, carryingCoverFrom: nil)

        #expect(DockScrollHide.isStripMotion(from: shown, to: hidden))
    }

    @Test func closingSearchCannotBeInterrupted() {
        let search = DockLayout.frame(for: .search, geometry: Self.phoneGeometry, carryingCoverFrom: nil)
        let shown = DockLayout.frame(for: .collapsed, geometry: Self.phoneGeometry, carryingCoverFrom: nil)

        #expect(!DockScrollHide.isStripMotion(from: search, to: shown))
    }
}
