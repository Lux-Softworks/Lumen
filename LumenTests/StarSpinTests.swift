import Foundation
import Testing
@testable import Lumen

struct StarSpinTests {
    @Test func theStarTurnsHalfwayInFourHundredFiftyMilliseconds() {
        #expect(abs(StarSpin.angle(afterSpinning: 0.45) - Double.pi) < 1e-9)
    }

    @Test func theAngleStartsOverAfterEachFullTurn() {
        #expect(abs(StarSpin.angle(afterSpinning: 1.125) - Double.pi / 2) < 1e-9)
    }

    @Test func settlingFromAnEighthTurnRestsOnTheHalfTurn() {
        let settle = StarSpin.settle(fromAngle: Double.pi / 4)
        #expect(abs(settle.targetAngle - Double.pi) < 1e-9)
    }

    @Test func settlingJustShortOfARestPositionCarriesOnToTheNextOne() {
        let settle = StarSpin.settle(fromAngle: Double.pi / 2 - 0.01)
        #expect(abs(settle.targetAngle - Double.pi) < 1e-9)
    }

    @Test func settlingFromAnEighthTurnTakesSixHundredSeventyFiveMilliseconds() {
        let settle = StarSpin.settle(fromAngle: Double.pi / 4)
        #expect(abs(settle.duration - 0.675) < 1e-9)
    }

    @Test func theSettleCurveLeavesAtTwiceItsAverageSpeed() {
        let start = StarSpin.settleCurveFirstControlPoint
        #expect(start.y / start.x == 2)
    }

    @Test func theSettleCurveArrivesWithNoSpeedLeft() {
        #expect(StarSpin.settleCurveSecondControlPoint.y == 1)
    }
}
