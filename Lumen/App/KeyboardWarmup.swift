import UIKit
import os

@MainActor
final class KeyboardWarmup {
    static let shared = KeyboardWarmup()

    private static let logger = AppLogger.make("keyboard.warmup")
    private static let refreshesBeforeFreezing = 2

    private(set) var hasWarmed = false
    private(set) var keyboardEndFrame: CGRect?
    private var waitingWork: [() -> Void] = []
    private var keyWindowObserver: NSObjectProtocol?
    private var screenWait: ScreenRefreshWait?

    func start() {
        if let window = Self.activeKeyWindow() {
            warm(in: window)

            return
        }

        keyWindowObserver = NotificationCenter.default.addObserver(
            forName: UIWindow.didBecomeKeyNotification,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            let window = notification.object as? UIWindow
            MainActor.assumeIsolated {
                guard let window else { return }

                self?.warm(in: window)
            }
        }
    }

    func whenWarmed(_ work: @escaping () -> Void) {
        if hasWarmed {
            work()
        } else {
            waitingWork.append(work)
        }
    }

    func markWarmed() {
        guard !hasWarmed else { return }

        hasWarmed = true
        let work = waitingWork
        waitingWork = []
        work.forEach { $0() }
    }

    private func warm(in window: UIWindow) {
        guard !hasWarmed, screenWait == nil else { return }

        if let keyWindowObserver {
            NotificationCenter.default.removeObserver(keyWindowObserver)
        }

        keyWindowObserver = nil
        CATransaction.flush()
        screenWait = ScreenRefreshWait(refreshes: Self.refreshesBeforeFreezing) { [weak self] in
            self?.screenWait = nil
            self?.focusOffscreenField(in: window)
        }
    }

    private func focusOffscreenField(in window: UIWindow, isRetry: Bool = false) {
        guard !hasWarmed else { return }

        let startTime = CACurrentMediaTime()
        let field = UITextField(frame: CGRect(x: -200, y: -200, width: 1, height: 1))
        field.returnKeyType = .go
        window.addSubview(field)

        let frameObserver = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillShowNotification,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            let endFrame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
            MainActor.assumeIsolated {
                self?.keyboardEndFrame = endFrame
            }
        }

        let didFocus = field.becomeFirstResponder()
        NotificationCenter.default.removeObserver(frameObserver)
        field.resignFirstResponder()
        field.removeFromSuperview()

        guard didFocus || isRetry else {
            DispatchQueue.main.async { [weak self] in
                self?.focusOffscreenField(in: window, isRetry: true)
            }

            return
        }

        let elapsedMilliseconds = Int((CACurrentMediaTime() - startTime) * 1000)
        let reportedHeight = Int(keyboardEndFrame?.height ?? 0)

        Self.logger.info(
            "warmup took \(elapsedMilliseconds, privacy: .public) ms, focused \(didFocus, privacy: .public), keyboard height \(reportedHeight, privacy: .public)"
        )

        markWarmed()
    }

    private static func activeKeyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
    }
}

private final class ScreenRefreshWait: NSObject {
    private var remainingRefreshes: Int
    private var work: (() -> Void)?
    private var displayLink: CADisplayLink?

    init(refreshes: Int, then work: @escaping () -> Void) {
        remainingRefreshes = refreshes
        self.work = work
        super.init()
        let displayLink = CADisplayLink(target: self, selector: #selector(screenDidRefresh))
        displayLink.add(to: .main, forMode: .common)
        self.displayLink = displayLink
    }

    @objc private func screenDidRefresh() {
        remainingRefreshes -= 1
        guard remainingRefreshes <= 0 else { return }

        displayLink?.invalidate()
        displayLink = nil
        let work = work
        self.work = nil
        work?()
    }
}
