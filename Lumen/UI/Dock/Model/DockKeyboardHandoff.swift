import Foundation

nonisolated struct DockSheetMove: Equatable, Sendable {
    let from: Double
    let to: Double
}

nonisolated struct DockKeyboardAnimation: Equatable, Sendable {
    let duration: Double

    init?(userInfo: [AnyHashable: Any], durationKey: String) {
        guard let duration = (userInfo[durationKey] as? NSNumber)?.doubleValue, duration > 0 else { return nil }

        self.duration = duration
    }
}

nonisolated struct DockActionLead: Equatable, Sendable {
    let unfocusesFirst: Bool
    let remaining: [DockTimedAction]
}

nonisolated enum DockKeyboardHandoff {
    private static let settledTolerance = 0.5

    static func lead(of actions: [DockTimedAction], timeBase: DockTimeBase, isSubmit: Bool) -> DockActionLead {
        let leadingUnfocus = DockTimedAction(offset: 0, action: .unfocusField)
        guard timeBase == .startingNow, !isSubmit, actions.contains(leadingUnfocus) else {
            return DockActionLead(unfocusesFirst: false, remaining: actions)
        }

        return DockActionLead(unfocusesFirst: true, remaining: actions.filter { $0 != leadingUnfocus })
    }

    static func sheetMove(
        of running: DockSequence,
        at elapsed: Double,
        geometry: DockGeometry,
        isSubmitRunning: Bool
    ) -> DockSheetMove? {
        guard running.finalState.keepsSearchFieldFocused, !isSubmitRunning else { return nil }

        return settledDockMove(
            of: running,
            at: elapsed,
            to: DockLayout.sheetHeight(for: running.finalState, geometry: geometry)
        )
    }

    static func closingSheetMove(
        of running: DockSequence, at elapsed: Double, isSubmitRunning: Bool
    ) -> DockSheetMove? {
        guard !running.finalState.keepsSearchFieldFocused, !isSubmitRunning else { return nil }

        return settledDockMove(of: running, at: elapsed, to: running.finalFrame[.sheetVisibleHeight])
    }

    private static func settledDockMove(
        of running: DockSequence, at elapsed: Double, to target: Double
    ) -> DockSheetMove? {
        let current = running.frame(at: elapsed)
        guard abs(current[.dockOffset] - running.finalFrame[.dockOffset]) <= settledTolerance else { return nil }

        let move = DockSheetMove(from: current[.sheetVisibleHeight], to: target)
        guard abs(move.to - move.from) > settledTolerance else { return nil }

        return move
    }

    static func keyboardOverlap(keyboardTop: Double, viewBottom: Double) -> Double {
        max(0, viewBottom - keyboardTop)
    }

    static func visibleHeight(sheetY: Double, dockOffset: Double, screenHeight: Double) -> Double {
        screenHeight - sheetY + dockOffset
    }
}
