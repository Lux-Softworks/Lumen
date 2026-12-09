import Testing
@testable import Lumen

struct TabSwipeReleaseTests {
    private let cardHeight = 587.88

    @Test func projectionUsesTheNormalScrollDecelerationRate() {
        #expect(abs(TabSwipeRelease.projectedDistance(velocity: -1000) - -499) < 0.001)
    }

    @Test func slowShortDragSpringsBack() {
        let release = TabSwipeRelease(translation: -60, velocity: -100, cardHeight: cardHeight)

        #expect(!release.closes)
    }

    @Test func quickFlickClosesEvenWhenBarelyMoved() {
        let release = TabSwipeRelease(translation: -20, velocity: -800, cardHeight: cardHeight)

        #expect(release.closes)
    }

    @Test func slowDragPastHalfTheCardCloses() {
        let release = TabSwipeRelease(translation: -300, velocity: 0, cardHeight: cardHeight)

        #expect(release.closes)
    }

    @Test func downwardFlickCancelsALongDrag() {
        let release = TabSwipeRelease(translation: -320, velocity: 400, cardHeight: cardHeight)

        #expect(!release.closes)
    }

    @Test func springVelocityIsFingerSpeedOverRemainingDistance() {
        let release = TabSwipeRelease(translation: -100, velocity: -650, cardHeight: cardHeight)

        #expect(release.relativeVelocity(toward: -1400) == 0.5)
    }

    @Test func springVelocityIsZeroWhenAlreadyAtTheTarget() {
        let release = TabSwipeRelease(translation: 0, velocity: -650, cardHeight: cardHeight)

        #expect(release.relativeVelocity(toward: 0) == 0)
    }

    @Test func flyOffAimsSixtyPercentPastTheScreenEdge() {
        let release = TabSwipeRelease(translation: -100, velocity: -1500, cardHeight: cardHeight)

        #expect(abs(release.flyOffTarget(exitOffset: -700) - -1060) < 0.000_001)
    }

    @Test func flyOffFromRestStillAimsPastTheScreenEdge() {
        let release = TabSwipeRelease(translation: 0, velocity: 0, cardHeight: cardHeight)

        #expect(abs(release.flyOffTarget(exitOffset: -700) - -1120) < 0.000_001)
    }

    @Test func flickedCardLeavesTheScreenAboutOneHundredMillisecondsAfterRelease() {
        let release = TabSwipeRelease(translation: -150, velocity: -1500, cardHeight: cardHeight)

        #expect(abs(release.secondsUntilOffscreen(exitOffset: -698.6) - 0.113) < 0.002)
    }

    @Test func cardAlreadyPastTheEdgeLeavesImmediately() {
        let release = TabSwipeRelease(translation: -720, velocity: -1500, cardHeight: cardHeight)

        #expect(release.secondsUntilOffscreen(exitOffset: -698.6) == 0)
    }
}
