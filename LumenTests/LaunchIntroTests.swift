import Testing
@testable import Lumen

@MainActor
private final class StarStandIn: SettlingStar {
    var finishSettling: (@MainActor () -> Void)?

    func settle(then completion: @escaping @MainActor () -> Void) {
        finishSettling = completion
    }
}

@MainActor
struct LaunchIntroTests {
    @Test func theStarKeepsSpinningUntilTheKeyboardHasWarmed() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        let star = StarStandIn()
        intro.register(star: star)
        #expect(intro.phase == .spinning)
        #expect(star.finishSettling == nil)
    }

    @Test func theStarSettlesOnceTheKeyboardHasWarmed() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        let star = StarStandIn()
        intro.register(star: star)
        intro.keyboardWarmed()
        #expect(intro.phase == .settling)
        #expect(star.finishSettling != nil)
    }

    @Test func theTaglineFadesInOnceTheStarComesToRest() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        let star = StarStandIn()
        intro.register(star: star)
        intro.keyboardWarmed()
        star.finishSettling?()
        #expect(intro.phase == .revealingTagline)
        #expect(intro.phase.showsTagline)
    }

    @Test func theTaglineStaysHiddenWhileTheStarSettles() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        let star = StarStandIn()
        intro.register(star: star)
        intro.keyboardWarmed()
        #expect(!intro.phase.showsTagline)
    }

    @Test func theDockWaitsForTheTaglineFadeToFinish() {
        var finishFade: (@MainActor () -> Void)?
        let intro = LaunchIntro(afterDelay: { _, work in finishFade = work })
        let star = StarStandIn()
        var dockOpenCount = 0
        intro.whenFinished { dockOpenCount += 1 }
        intro.register(star: star)
        intro.keyboardWarmed()
        star.finishSettling?()
        #expect(dockOpenCount == 0)
        finishFade?()
        #expect(dockOpenCount == 1)
        #expect(intro.isFinished)
    }

    @Test func theTaglineFadeLastsThreeHundredFiftyMilliseconds() {
        var requestedDelay: Double?
        let intro = LaunchIntro(afterDelay: { delay, _ in requestedDelay = delay })
        let star = StarStandIn()
        intro.register(star: star)
        intro.keyboardWarmed()
        star.finishSettling?()
        #expect(requestedDelay == 0.35)
    }

    @Test func withoutAHomeStarTheDockOpensRightAfterTheWarmup() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        var dockOpenCount = 0
        intro.whenFinished { dockOpenCount += 1 }
        intro.keyboardWarmed()
        #expect(dockOpenCount == 1)
    }

    @Test func aStarArrivingAfterTheIntroIsNotAskedToSpin() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        intro.keyboardWarmed()
        #expect(!intro.wantsStar)
    }

    @Test func onlyTheFirstStarIsAskedToSpin() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        let star = StarStandIn()
        intro.register(star: star)
        withExtendedLifetime(star) {
            #expect(!intro.wantsStar)
        }
    }

    @Test func workQueuedAfterTheIntroRunsImmediately() {
        let intro = LaunchIntro(afterDelay: { _, _ in })
        intro.keyboardWarmed()
        var ranCount = 0
        intro.whenFinished { ranCount += 1 }
        #expect(ranCount == 1)
    }
}
