import SwiftUI

nonisolated struct TabSwipeRelease: Equatable, Sendable {
    static let decelerationRate = 0.998
    static let dismissFraction = 0.5
    static let flyOffOvershoot = 1.6
    static let flyOffSpring = Spring(duration: 0.35, bounce: 0)
    static let longestFlyOff = 1.0

    let translation: Double
    let velocity: Double
    let cardHeight: Double

    static func projectedDistance(velocity: Double) -> Double {
        velocity / 1000 * decelerationRate / (1 - decelerationRate)
    }

    var closes: Bool {
        translation + Self.projectedDistance(velocity: velocity) < -cardHeight * Self.dismissFraction
    }

    func relativeVelocity(toward target: Double) -> Double {
        let distance = target - translation
        guard distance != 0, distance.isFinite, velocity.isFinite else { return 0 }

        return velocity / distance
    }

    func flyOffTarget(exitOffset: Double) -> Double {
        translation + (exitOffset - translation) * Self.flyOffOvershoot
    }

    func secondsUntilOffscreen(exitOffset: Double) -> Double {
        let exitDistance = exitOffset - translation
        guard exitDistance < 0, velocity.isFinite else { return 0 }

        let flyOffDistance = flyOffTarget(exitOffset: exitOffset) - translation
        let step = 0.0005
        let exitTime = stride(from: 0, through: Self.longestFlyOff, by: step).first { time in
            Self.flyOffSpring.value(target: flyOffDistance, initialVelocity: velocity, time: time) <= exitDistance
        }

        return exitTime ?? Self.longestFlyOff
    }
}
