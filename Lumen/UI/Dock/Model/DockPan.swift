import Foundation

nonisolated enum DockPan {
    static let minimumDistance: Double = 10
    static let resistanceScale: Double = 600
    static let downwardFactor: Double = 0.35

    private static let expandedDismissDistance: Double = 100
    private static let expandedDismissVelocity: Double = 500
    private static let collapsedOpenDistance: Double = 50
    private static let collapsedOpenVelocity: Double = 500

    static func resisted(_ distance: Double) -> Double {
        guard distance > 0 else { return 0 }

        return resistanceScale * (1 - exp(-distance / resistanceScale))
    }

    static func visibleHeight(
        translation: Double, startHeight: Double, isExpanded: Bool, expandedHeight: Double
    ) -> Double {
        if isExpanded {
            if translation < 0 {
                return startHeight + resisted(-translation)
            }

            return max(startHeight - translation, DockLayout.hiddenHeight)
        }

        if translation < 0 {
            return min(startHeight + resisted(-translation), max(expandedHeight, startHeight))
        }

        return max(startHeight - resisted(translation) * downwardFactor, DockLayout.hiddenHeight)
    }

    static func progress(
        visibleHeight: Double, startHeight: Double, startProgress: Double, expandedHeight: Double
    ) -> Double {
        let travel = expandedHeight - DockLayout.collapsedHeight
        guard travel > 0 else { return 0 }

        return clamp(startProgress + (visibleHeight - startHeight) / travel)
    }

    static func shouldExpand(translation: Double, velocity: Double, isExpanded: Bool) -> Bool {
        if isExpanded {
            return translation < expandedDismissDistance && velocity < expandedDismissVelocity
        }

        return translation < -collapsedOpenDistance || velocity < -collapsedOpenVelocity
    }

    static func cornerRadius(
        visibleHeight: Double,
        startHeight: Double,
        startCornerRadius: Double,
        expandedHeight: Double
    ) -> Double {
        let travel = expandedHeight - DockLayout.collapsedHeight
        guard travel > 0 else { return DockLayout.raisedCornerRadius }

        let fraction = clamp(startCornerRadius / DockLayout.raisedCornerRadius + (visibleHeight - startHeight) / travel)

        return DockLayout.raisedCornerRadius * fraction
    }

    static func releaseTarget(startState: DockState, expands: Bool, appState: DockState?) -> DockState {
        let fingerTarget: DockState =
            DockLayout.isExpanded(startState)
            ? (expands ? startState : .collapsed)
            : (expands ? .search : startState)
        guard fingerTarget == startState, let appState else { return fingerTarget }

        return appState
    }

    static func dismissesKeyboard(translation: Double) -> Bool {
        abs(translation) > minimumDistance
    }

    private static func clamp(_ value: Double) -> Double {
        min(1, max(0, value))
    }
}
