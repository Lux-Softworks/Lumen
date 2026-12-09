import Testing
@testable import Lumen

struct DockTransitionPlannerTests {
    @Test func stateArrivingBeforeFirstLayoutIsStoredAsPending() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .awaitingBounds,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .launchPeek
        )

        #expect(DockTransitionPlanner.plan(for: context) == .storePending)
    }

    @Test func launchPeekAsFirstLaidOutStateLaunches() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .firstBounds,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .launchPeek
        )

        #expect(DockTransitionPlanner.plan(for: context) == .launch)
    }

    @Test func searchAsFirstLaidOutStateRests() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .firstBounds,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .search
        )

        #expect(DockTransitionPlanner.plan(for: context) == .rest)
    }

    @Test func collapsedAsFirstLaidOutStateRests() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .firstBounds,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .collapsed
        )

        #expect(DockTransitionPlanner.plan(for: context) == .rest)
    }

    @Test func stateEqualToRunningFinalStateIsAbsorbed() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: .search,
            runningIsSubmit: false,
            newState: .search
        )

        #expect(DockTransitionPlanner.plan(for: context) == .absorb)
    }

    @Test func unchangedStateWithNothingRunningIsAbsorbed() {
        let context = DockTransitionContext(
            currentState: .knowledge,
            layoutStatus: .laidOut,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .knowledge
        )

        #expect(DockTransitionPlanner.plan(for: context) == .absorb)
    }

    @Test func submittingSearchWithNothingRunningStartsSubmit() {
        let context = DockTransitionContext(
            currentState: .search,
            layoutStatus: .laidOut,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .submittingSearch
        )

        #expect(DockTransitionPlanner.plan(for: context) == .submit)
    }

    @Test func newStateWithNothingRunningStartsTransition() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: .browserSettings
        )

        #expect(DockTransitionPlanner.plan(for: context) == .transition)
    }

    @Test func newStateDuringRunningTransitionRetargetsWithTransition() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: .search,
            runningIsSubmit: false,
            newState: .collapsed
        )

        #expect(DockTransitionPlanner.plan(for: context) == .retarget(.transition))
    }

    @Test func submittingSearchDuringRunningLaunchRetargetsWithSubmit() {
        let context = DockTransitionContext(
            currentState: .launchPeek,
            layoutStatus: .laidOut,
            runningFinalState: .search,
            runningIsSubmit: false,
            newState: .submittingSearch
        )

        #expect(DockTransitionPlanner.plan(for: context) == .retarget(.submit))
    }

    @Test func stateArrivingDuringSubmitIsDeferredNotRetargeted() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: .collapsed,
            runningIsSubmit: true,
            newState: .search
        )

        #expect(DockTransitionPlanner.plan(for: context) == .deferUntilSubmitEnds)
    }

    @Test func submitFinalStateArrivingDuringSubmitIsAbsorbed() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: .collapsed,
            runningIsSubmit: true,
            newState: .collapsed
        )

        #expect(DockTransitionPlanner.plan(for: context) == .absorb)
    }

    @Test func secondSubmitArrivingDuringSubmitIsDeferred() {
        let context = DockTransitionContext(
            currentState: .collapsed,
            layoutStatus: .laidOut,
            runningFinalState: .collapsed,
            runningIsSubmit: true,
            newState: .submittingSearch
        )

        #expect(DockTransitionPlanner.plan(for: context) == .deferUntilSubmitEnds)
    }
}
