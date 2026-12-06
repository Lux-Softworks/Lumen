import Foundation

nonisolated enum DockLayoutStatus: Equatable, Sendable {
    case awaitingBounds, firstBounds, laidOut
}

nonisolated enum DockTransitionBuilder: Equatable, Sendable {
    case submit, transition
}

nonisolated enum DockTransitionPlan: Equatable, Sendable {
    case storePending, launch, rest, absorb, submit, transition
    case retarget(DockTransitionBuilder)
    case deferUntilSubmitEnds
}

nonisolated struct DockTransitionContext: Equatable, Sendable {
    let currentState: BottomBarState
    let layoutStatus: DockLayoutStatus
    let runningFinalState: BottomBarState?
    let runningIsSubmit: Bool
    let newState: BottomBarState
}

nonisolated enum DockTransitionPlanner {
    static func plan(for context: DockTransitionContext) -> DockTransitionPlan {
        switch context.layoutStatus {
        case .awaitingBounds:
            return .storePending
        case .firstBounds:
            return context.newState == .launchPeek ? .launch : .rest
        case .laidOut:
            return laidOutPlan(for: context)
        }
    }

    private static func laidOutPlan(for context: DockTransitionContext) -> DockTransitionPlan {
        let builder: DockTransitionBuilder = context.newState == .submittingSearch ? .submit : .transition
        guard let runningFinalState = context.runningFinalState else {
            if context.newState == context.currentState { return .absorb }
            return builder == .submit ? .submit : .transition
        }
        if context.newState == runningFinalState { return .absorb }
        if context.runningIsSubmit { return .deferUntilSubmitEnds }
        return .retarget(builder)
    }
}
