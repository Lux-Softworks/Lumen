import Combine
import QuartzCore
import os

@MainActor
protocol SettlingStar: AnyObject {
    func settle(then completion: @escaping @MainActor () -> Void)
}

@MainActor
final class LaunchIntro: ObservableObject {
    enum Phase: Comparable {
        case spinning
        case settling
        case revealingTagline
        case finished

        var showsTagline: Bool {
            self >= .revealingTagline
        }
    }

    typealias DelayedWork = @MainActor (Double, @escaping @MainActor () -> Void) -> Void

    static let shared = LaunchIntro()
    static let taglineFadeSeconds = 0.35

    private static let logger = AppLogger.make("launch.intro")

    @Published private(set) var phase: Phase = .spinning

    private weak var star: SettlingStar?
    private var waitingWork: [@MainActor () -> Void] = []
    private let afterDelay: DelayedWork

    init(afterDelay: @escaping DelayedWork = LaunchIntro.afterMainActorDelay) {
        self.afterDelay = afterDelay
    }

    var isFinished: Bool {
        phase == .finished
    }

    var wantsStar: Bool {
        phase == .spinning && star == nil
    }

    func register(star: SettlingStar) {
        guard wantsStar else { return }

        self.star = star
        logPhase("star spinning")
    }

    func keyboardWarmed() {
        guard phase == .spinning else { return }
        guard let star else {
            logPhase("no star on screen")
            finish()

            return
        }

        phase = .settling
        logPhase("star settling")
        star.settle { [weak self] in
            self?.revealTagline()
        }
    }

    func whenFinished(_ work: @escaping @MainActor () -> Void) {
        if isFinished {
            work()
        } else {
            waitingWork.append(work)
        }
    }

    private func revealTagline() {
        guard phase == .settling else { return }

        phase = .revealingTagline
        logPhase("tagline fading in")
        afterDelay(Self.taglineFadeSeconds) { [weak self] in
            self?.finish()
        }
    }

    private func finish() {
        guard phase != .finished else { return }

        phase = .finished
        logPhase("intro finished")
        let work = waitingWork
        waitingWork = []
        work.forEach { $0() }
    }

    private func logPhase(_ event: StaticString) {
        let milliseconds = Int(CACurrentMediaTime() * 1000)
        Self.logger.info("\(String(describing: event), privacy: .public) at \(milliseconds, privacy: .public) ms")
    }

    private static func afterMainActorDelay(seconds: Double, work: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            work()
        }
    }
}
