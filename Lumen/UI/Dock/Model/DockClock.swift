import Dispatch
import Foundation
import QuartzCore

@MainActor
protocol DockScheduler: AnyObject {
    var now: Double { get }
    func schedule(at time: Double, _ work: @escaping @MainActor () -> Void)
    func cancelAll()
}

@MainActor
final class DockClock {
    private let scheduler: DockScheduler
    private var generation = 0

    init(scheduler: DockScheduler) {
        self.scheduler = scheduler
    }

    func run(_ actions: [DockTimedAction], origin: Double, perform: @escaping (DockAction) -> Void) {
        cancel()
        let runGeneration = generation
        let groups = Dictionary(grouping: actions, by: \.offset)
        for offset in groups.keys.sorted() {
            guard generation == runGeneration else { return }

            let groupActions = groups[offset, default: []].map(\.action)

            if offset == 0 {
                performGroup(groupActions, generation: runGeneration, perform: perform)
            } else {
                scheduler.schedule(at: origin + offset) { [weak self] in
                    self?.performGroup(groupActions, generation: runGeneration, perform: perform)
                }
            }
        }
    }

    func cancel() {
        generation += 1
        scheduler.cancelAll()
    }

    private func performGroup(
        _ groupActions: [DockAction], generation runGeneration: Int, perform: (DockAction) -> Void
    ) {
        for action in groupActions {
            guard generation == runGeneration else { return }

            perform(action)
        }
    }
}

@MainActor
final class MainDockScheduler: DockScheduler {
    private var timers: [ObjectIdentifier: DispatchSourceTimer] = [:]

    var now: Double {
        CACurrentMediaTime()
    }

    func cancelAll() {
        timers.values.forEach { $0.cancel() }
        timers.removeAll()
    }

    func schedule(at time: Double, _ work: @escaping @MainActor () -> Void) {
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        let key = ObjectIdentifier(timer)
        timers[key] = timer
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                self?.timers[key] = nil
                work()
            }
        }
        timer.schedule(deadline: .now() + max(0, time - now), leeway: .nanoseconds(0))
        timer.resume()
    }
}
