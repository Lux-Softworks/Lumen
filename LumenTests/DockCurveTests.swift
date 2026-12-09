import Foundation
import Testing
@testable import Lumen

struct DockCurveTests {
    nonisolated static let namedCurves: [DockCurve] = [
        .sheet, .cover, .launchRise, .submitReturn, .surfaceFade,
        .iconFade, .iconFadeOut
    ]

    @Test func stretchedSpringKeepsItsShapeOverTheLongerTime() {
        let stretched = DockCurve.keyboardFallback.stretched(toSettleIn: 0.85)
        let factor = 0.85 / 0.6
        #expect(stretched.settleDuration == 0.85)
        #expect(abs(stretched.progress(at: 0.1 * factor) - DockCurve.keyboardFallback.progress(at: 0.1)) < 1e-9)
        #expect(abs(stretched.progress(at: 0.3 * factor) - DockCurve.keyboardFallback.progress(at: 0.3)) < 1e-9)
    }

    @Test func stretchedBezierKeepsItsControlPoints() {
        #expect(
            DockCurve.sheet.stretched(toSettleIn: 0.73) == .bezier(x1: 0.22, y1: 1, x2: 0.36, y2: 1, duration: 0.73))
    }

    @Test func sheetCurveMatchesItsBezierAtTheMidParameter() {
        let progress = DockCurve.sheet.progress(at: 0.3425 * 0.48)
        #expect(abs(progress - 0.875) < 1e-4)
    }

    @Test(arguments: namedCurves)
    func everyCurveStartsAtZeroAndEndsAtExactlyOne(curve: DockCurve) {
        #expect(curve.progress(at: 0) == 0)
        #expect(curve.progress(at: -1) == 0)
        #expect(curve.progress(at: curve.settleDuration) == 1)
        #expect(curve.progress(at: curve.settleDuration + 1) == 1)
    }

    @Test func springWithNoBounceFollowsTheCriticallyDampedFormula() {
        let angularFrequency = 2 * Double.pi / 0.42
        let elapsed = 0.1
        let expected = 1 - (1 + angularFrequency * elapsed) * exp(-angularFrequency * elapsed)
        let progress = DockCurve.spring(duration: 0.42).progress(at: elapsed)
        #expect(abs(progress - expected) < 1e-12)
    }

    @Test func springSettlesWithinHalfAThousandth() {
        #expect(abs(DockCurve.launchRise.settleDuration - 0.668) < 0.001)
        #expect(abs(DockCurve.submitReturn.settleDuration - 0.716) < 0.001)
        #expect(abs(DockCurve.surfaceFade.settleDuration - 0.477) < 0.001)
        let justBeforeSettle = DockCurve.launchRise.settleDuration - 0.001
        #expect(1 - DockCurve.launchRise.progress(at: justBeforeSettle) < 0.0006)
    }

    @Test func springSettleScalesLinearlyWithDuration() {
        let shorter = DockCurve.spring(duration: 0.3).settleDuration
        let longer = DockCurve.spring(duration: 0.6).settleDuration
        #expect(abs(longer - 2 * shorter) < 1e-12)
    }

    private static func physicalSpring(
        mass: Double = 1,
        stiffness: Double = 100,
        damping: Double,
        initialVelocity: Double = 0,
        duration: Double = 0.5
    ) -> DockCurve {
        .physicalSpring(
            DockSpring(
                mass: mass,
                stiffness: stiffness,
                damping: damping,
                initialVelocity: initialVelocity,
                duration: duration
            ))
    }

    @Test func underdampedSpringOvershootsLikeCoreAnimation() {
        let curve = Self.physicalSpring(damping: 10)
        #expect(abs(curve.progress(at: 0.1) - 0.340299846608) < 1e-9)
        #expect(abs(curve.progress(at: 0.3) - 1.124354767408) < 1e-9)
    }

    @Test func criticallyDampedSpringFollowsTheClosedForm() {
        let curve = Self.physicalSpring(damping: 20)
        #expect(abs(curve.progress(at: 0.1) - 0.264241117657) < 1e-9)
    }

    @Test func initialVelocityTowardTheTargetSpeedsTheStart() {
        let curve = Self.physicalSpring(damping: 20, initialVelocity: 5)
        #expect(abs(curve.progress(at: 0.1) - 0.448180838243) < 1e-9)
    }

    @Test func keyboardSpringDampedPastCriticalMovesAsCriticallyDampedLikeCoreAnimation() {
        let curve = Self.physicalSpring(mass: 3, stiffness: 1000, damping: 500, duration: 0.6)
        #expect(abs(curve.progress(at: 0.1) - 0.544778389928) < 1e-9)
    }

    @Test func keyboardSpringIsWithinAThousandthOfItsTargetBeforeCoreAnimationEndsIt() {
        let curve = Self.physicalSpring(mass: 3, stiffness: 1000, damping: 500, duration: 0.6)
        #expect(1 - curve.progress(at: 0.5999) < 0.001)
    }

    @Test func keyboardFallbackMovesLikeTheSystemKeyboardSpring() {
        #expect(
            DockCurve.keyboardFallback == Self.physicalSpring(mass: 3, stiffness: 1000, damping: 500, duration: 0.6))
    }

    @Test func physicalSpringEndsExactlyAtItsDurationAsCoreAnimationDoes() {
        let curve = Self.physicalSpring(mass: 3, stiffness: 1000, damping: 500, duration: 0.6)
        #expect(curve.settleDuration == 0.6)
        #expect(curve.progress(at: 0) == 0)
        #expect(curve.progress(at: 0.6) == 1)
    }

    @Test func bezierSettlesAtItsDuration() {
        #expect(DockCurve.sheet.settleDuration == 0.48)
        #expect(DockCurve.cover.settleDuration == 0.30)
    }

    @Test func instantCurveIsDoneImmediately() {
        #expect(DockCurve.instant.progress(at: 0) == 1)
        #expect(DockCurve.instant.settleDuration == 0)
    }

    @Test(arguments: namedCurves)
    func progressNeverDecreases(curve: DockCurve) {
        let sampleCount = Int(curve.settleDuration * 1000)
        let samples = (0...sampleCount).map { curve.progress(at: Double($0) / 1000) }
        let decreases = zip(samples, samples.dropFirst()).filter { $1 < $0 }
        #expect(decreases.isEmpty)
    }
}
