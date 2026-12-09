import Foundation

nonisolated struct DockSpring: Equatable, Sendable {
    let mass: Double
    let stiffness: Double
    let damping: Double
    let initialVelocity: Double
    let duration: Double
}

nonisolated enum DockCurve: Equatable, Sendable {
    case bezier(x1: Double, y1: Double, x2: Double, y2: Double, duration: Double)
    case spring(duration: Double)
    case physicalSpring(DockSpring)
    case instant

    static let sheet = DockCurve.bezier(x1: 0.22, y1: 1, x2: 0.36, y2: 1, duration: 0.48)
    static let keyboardFallback = DockCurve.physicalSpring(
        DockSpring(
            mass: 3,
            stiffness: 1000,
            damping: 500,
            initialVelocity: 0,
            duration: 0.6
        ))
    static let cover = DockCurve.bezier(x1: 0.32, y1: 0.72, x2: 0, y2: 1, duration: 0.30)
    static let launchRise = DockCurve.spring(duration: 0.42)
    static let submitReturn = DockCurve.spring(duration: 0.45)
    static let surfaceFade = DockCurve.spring(duration: 0.3)
    static let iconFade = DockCurve.bezier(x1: 0.42, y1: 0, x2: 1, y2: 1, duration: 0.22)
    static let iconFadeOut = DockCurve.bezier(x1: 0, y1: 0, x2: 0.58, y2: 1, duration: 0.10)

    private static let springResidualTolerance = 0.0005
    private static let springSearchSpan = 3.0
    private static let bisectionIterations = 60
    private static let newtonIterations = 8
    private static let newtonDerivativeFloor = 1e-6
    private static let newtonConvergence = 1e-9
    private static let criticalDampingTolerance = 1e-6

    var settleDuration: Double {
        switch self {
        case .bezier(_, _, _, _, let duration):
            return duration
        case .spring(let duration):
            return Self.springSettleDuration(duration: duration)
        case .physicalSpring(let spring):
            return spring.duration
        case .instant:
            return 0
        }
    }

    func carrying(initialVelocity: Double) -> DockCurve {
        guard case .physicalSpring(let spring) = self else { return self }

        return .physicalSpring(
            DockSpring(
                mass: spring.mass,
                stiffness: spring.stiffness,
                damping: spring.damping,
                initialVelocity: initialVelocity,
                duration: spring.duration
            ))
    }

    func stretched(toSettleIn duration: Double) -> DockCurve {
        let original = settleDuration
        guard original > 0, duration > 0 else { return self }

        let factor = duration / original

        switch self {
        case .bezier(let x1, let y1, let x2, let y2, _):
            return .bezier(x1: x1, y1: y1, x2: x2, y2: y2, duration: duration)
        case .spring(let springDuration):
            return .spring(duration: springDuration * factor)
        case .physicalSpring(let spring):
            return .physicalSpring(
                DockSpring(
                    mass: spring.mass,
                    stiffness: spring.stiffness / (factor * factor),
                    damping: spring.damping / factor,
                    initialVelocity: spring.initialVelocity / factor,
                    duration: duration
                ))
        case .instant:
            return .instant
        }
    }

    func progress(at elapsed: Double) -> Double {
        switch self {
        case .instant:
            return elapsed >= 0 ? 1 : 0
        case .bezier(let x1, let y1, let x2, let y2, let duration):
            if elapsed <= 0 { return 0 }
            if elapsed >= duration { return 1 }

            let parameter = Self.bezierParameter(
                forX: elapsed / duration, x1: x1, x2: x2
            )

            return Self.bezierCoordinate(parameter, first: y1, second: y2)
        case .spring(let duration):
            if elapsed <= 0 { return 0 }
            if elapsed >= Self.springSettleDuration(duration: duration) { return 1 }

            return Self.springValue(elapsed, duration: duration)
        case .physicalSpring(let spring):
            if elapsed <= 0 { return 0 }
            if elapsed >= spring.duration { return 1 }

            return 1 - Self.remainingDisplacement(of: spring, at: elapsed)
        }
    }

    private static func remainingDisplacement(of spring: DockSpring, at elapsed: Double) -> Double {
        let naturalFrequency = (spring.stiffness / spring.mass).squareRoot()
        let dampingRatio = spring.damping / (2 * (spring.stiffness * spring.mass).squareRoot())
        let velocity = spring.initialVelocity

        guard dampingRatio < 1 - criticalDampingTolerance else {
            return exp(-naturalFrequency * elapsed) * (1 + (naturalFrequency - velocity) * elapsed)
        }

        let decay = dampingRatio * naturalFrequency
        let dampedFrequency = naturalFrequency * (1 - dampingRatio * dampingRatio).squareRoot()
        let oscillation =
            cos(dampedFrequency * elapsed)
            + (decay - velocity) / dampedFrequency * sin(dampedFrequency * elapsed)

        return exp(-decay * elapsed) * oscillation
    }

    private static func springValue(_ elapsed: Double, duration: Double) -> Double {
        let scaled = 2 * Double.pi / duration * elapsed

        return 1 - (1 + scaled) * exp(-scaled)
    }

    private static let springSettleScaledTime: Double = {
        var lower = 0.0
        var upper = springSearchSpan * 2 * Double.pi

        for _ in 0..<bisectionIterations {
            let middle = (lower + upper) / 2
            if (1 + middle) * exp(-middle) < springResidualTolerance {
                upper = middle
            } else {
                lower = middle
            }
        }

        return upper
    }()

    private static func springSettleDuration(duration: Double) -> Double {
        springSettleScaledTime * duration / (2 * Double.pi)
    }

    private static func bezierCoordinate(_ parameter: Double, first: Double, second: Double) -> Double {
        let remaining = 1 - parameter

        return 3 * remaining * remaining * parameter * first
            + 3 * remaining * parameter * parameter * second
            + parameter * parameter * parameter
    }

    private static func bezierSlope(_ parameter: Double, first: Double, second: Double) -> Double {
        let remaining = 1 - parameter

        return 3 * remaining * remaining * first
            + 6 * remaining * parameter * (second - first)
            + 3 * parameter * parameter * (1 - second)
    }

    private static func bezierParameter(forX target: Double, x1: Double, x2: Double) -> Double {
        var parameter = target

        for _ in 0..<newtonIterations {
            let error = bezierCoordinate(parameter, first: x1, second: x2) - target
            if abs(error) < newtonConvergence { return parameter }

            let slope = bezierSlope(parameter, first: x1, second: x2)
            if slope < newtonDerivativeFloor { break }

            parameter -= error / slope
        }

        return bisectedBezierParameter(forX: target, x1: x1, x2: x2)
    }

    private static func bisectedBezierParameter(forX target: Double, x1: Double, x2: Double) -> Double {
        var lower = 0.0
        var upper = 1.0

        for _ in 0..<bisectionIterations {
            let middle = (lower + upper) / 2
            if bezierCoordinate(middle, first: x1, second: x2) < target {
                lower = middle
            } else {
                upper = middle
            }
        }

        return (lower + upper) / 2
    }
}
