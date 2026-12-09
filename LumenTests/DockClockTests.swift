import Testing
@testable import Lumen

private final class FakeDockScheduler: DockScheduler {
    var now: Double = 0
    private(set) var scheduledTimes: [Double] = []
    var pendingCount: Int { pending.count }
    private var pending: [(time: Double, work: @MainActor () -> Void)] = []
    private var everScheduled: [@MainActor () -> Void] = []

    func schedule(at time: Double, _ work: @escaping @MainActor () -> Void) {
        scheduledTimes.append(time)
        pending.append((time, work))
        everScheduled.append(work)
    }

    func cancelAll() {
        pending.removeAll()
    }

    func fireEverythingEverScheduled() {
        for work in everScheduled {
            work()
        }
    }

    func advance(to time: Double) {
        now = time
        let due = pending.enumerated()
            .filter { $0.element.time <= time }
            .sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }
        pending.removeAll { $0.time <= time }

        for entry in due {
            entry.element.work()
        }
    }
}

@MainActor
struct DockClockTests {
    @Test func zeroOffsetActionsRunImmediatelyInOrder() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run(
            [
                DockTimedAction(offset: 0, action: .focusField),
                DockTimedAction(offset: 0, action: .submitSwap)
            ],
            origin: 5
        ) { performed.append($0) }

        #expect(performed == [.focusField, .submitSwap])
        #expect(scheduler.scheduledTimes.isEmpty)
    }

    @Test func laterActionsRunAtOriginPlusOffset() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run([DockTimedAction(offset: 0.42, action: .focusField)], origin: 10) { performed.append($0) }

        #expect(scheduler.scheduledTimes == [10.42])
        #expect(performed.isEmpty)
        scheduler.advance(to: 10.42)
        #expect(performed == [.focusField])
    }

    @Test func equalOffsetsKeepTheirOrder() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run(
            [
                DockTimedAction(offset: 0.3, action: .unfocusField),
                DockTimedAction(offset: 0.3, action: .focusField),
                DockTimedAction(offset: 0.3, action: .submitSwap)
            ],
            origin: 0
        ) { performed.append($0) }

        scheduler.advance(to: 0.3)

        #expect(performed == [.unfocusField, .focusField, .submitSwap])
    }

    @Test func aNewerRunCancelsPendingActions() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run([DockTimedAction(offset: 0.5, action: .focusField)], origin: 0) { performed.append($0) }
        clock.run([DockTimedAction(offset: 0.5, action: .unfocusField)], origin: 0) { performed.append($0) }
        scheduler.advance(to: 0.5)

        #expect(performed == [.unfocusField])
    }

    @Test func cancelDropsEverythingPending() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run([DockTimedAction(offset: 0.5, action: .focusField)], origin: 0) { performed.append($0) }
        clock.cancel()
        scheduler.advance(to: 0.5)

        #expect(performed.isEmpty)
    }

    @Test func cancelledWorkThatFiresLaterDoesNothing() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run([DockTimedAction(offset: 0.2, action: .focusField)], origin: 0) { performed.append($0) }
        clock.cancel()
        scheduler.fireEverythingEverScheduled()

        #expect(performed.isEmpty)
    }

    @Test func cancelAsksTheSchedulerToDropArmedWork() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)

        clock.run([DockTimedAction(offset: 0.5, action: .focusField)], origin: 0) { _ in }
        clock.cancel()

        #expect(scheduler.pendingCount == 0)
    }

    @Test func aNewRunAsksTheSchedulerToDropArmedWork() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)

        clock.run([DockTimedAction(offset: 0.5, action: .focusField)], origin: 0) { _ in }
        clock.run([], origin: 0) { _ in }

        #expect(scheduler.pendingCount == 0)
    }

    @Test func cancelFromAnActionStopsTheRestOfItsZeroOffsetGroup() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run(
            [
                DockTimedAction(offset: 0, action: .focusField),
                DockTimedAction(offset: 0, action: .submitSwap)
            ],
            origin: 0
        ) { action in
            performed.append(action)
            clock.cancel()
        }

        #expect(performed == [.focusField])
    }

    @Test func cancelFromAZeroOffsetActionLeavesNothingArmed() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)

        clock.run(
            [
                DockTimedAction(offset: 0, action: .focusField),
                DockTimedAction(offset: 0.4, action: .submitSwap)
            ],
            origin: 0
        ) { _ in
            clock.cancel()
        }

        #expect(scheduler.pendingCount == 0)
    }

    @Test func cancelFromAnActionStopsTheRestOfItsScheduledGroup() {
        let scheduler = FakeDockScheduler()
        let clock = DockClock(scheduler: scheduler)
        var performed: [DockAction] = []

        clock.run(
            [
                DockTimedAction(offset: 0.3, action: .focusField),
                DockTimedAction(offset: 0.3, action: .submitSwap)
            ],
            origin: 0
        ) { action in
            performed.append(action)
            clock.cancel()
        }

        scheduler.advance(to: 0.3)

        #expect(performed == [.focusField])
    }
}
