import CoreGraphics
import Foundation

nonisolated enum StarSpin {
    struct Settle: Equatable {
        let targetAngle: Double
        let duration: Double
    }

    static let secondsPerTurn = 0.9
    static let restingPositionsPerTurn = 4.0
    static let settleCurveFirstControlPoint = CGPoint(x: 1.0 / 3.0, y: 2.0 / 3.0)
    static let settleCurveSecondControlPoint = CGPoint(x: 2.0 / 3.0, y: 1.0)

    private static let fullTurn = 2 * Double.pi
    private static let restingStep = fullTurn / restingPositionsPerTurn

    static var radiansPerSecond: Double {
        fullTurn / secondsPerTurn
    }

    static func angle(afterSpinning seconds: Double) -> Double {
        (seconds * radiansPerSecond).truncatingRemainder(dividingBy: fullTurn)
    }

    static func settle(fromAngle angle: Double) -> Settle {
        let nearestRestAfterAQuarterTurn = ((angle + restingStep) / restingStep).rounded(.up) * restingStep
        let distance = nearestRestAfterAQuarterTurn - angle

        return Settle(
            targetAngle: nearestRestAfterAQuarterTurn,
            duration: 2 * distance / radiansPerSecond
        )
    }
}
