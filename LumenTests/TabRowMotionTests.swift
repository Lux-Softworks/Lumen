import Testing
@testable import Lumen

struct TabRowMotionTests {
    @Test func closingATabSlidesTheRemainingCards() {
        #expect(TabRowMotion.animation(previousCount: 3, currentCount: 2, reduceMotion: false) != nil)
    }

    @Test func openingATabDoesNotAnimateTheRow() {
        #expect(TabRowMotion.animation(previousCount: 2, currentCount: 3, reduceMotion: false) == nil)
    }

    @Test func unchangedTabCountDoesNotAnimateTheRow() {
        #expect(TabRowMotion.animation(previousCount: 2, currentCount: 2, reduceMotion: false) == nil)
    }

    @Test func reduceMotionNeverAnimatesTheRow() {
        #expect(TabRowMotion.animation(previousCount: 3, currentCount: 2, reduceMotion: true) == nil)
    }
}
