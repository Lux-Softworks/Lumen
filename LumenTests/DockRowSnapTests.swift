import CoreGraphics
import Testing
@testable import Lumen

struct DockRowSnapTests {
    @Test func flingPastTheEndRestsFlushWithTheLastRow() {
        let offset = DockRowSnap.restingOffset(projected: 400, rowHeight: 52, contentHeight: 364, containerHeight: 143)

        #expect(offset == 221)
    }

    @Test func releaseMidListRestsOnTheNearestRow() {
        let offset = DockRowSnap.restingOffset(projected: 120, rowHeight: 52, contentHeight: 364, containerHeight: 143)

        #expect(offset == 104)
    }

    @Test func releaseAboveTheTopRestsAtTheTop() {
        let offset = DockRowSnap.restingOffset(projected: -40, rowHeight: 52, contentHeight: 364, containerHeight: 143)

        #expect(offset == 0)
    }

    @Test func listShorterThanItsBoxStaysAtTheTop() {
        let offset = DockRowSnap.restingOffset(projected: 30, rowHeight: 52, contentHeight: 100, containerHeight: 143)

        #expect(offset == 0)
    }
}
