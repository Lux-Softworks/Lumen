import Foundation

nonisolated enum DockInterruption: Equatable, Sendable {
    case sizeChange, pan

    func deliverableActions(from leftovers: [DockTimedAction]) -> [DockAction] {
        leftovers.map(\.action).filter(delivers)
    }

    private func delivers(_ action: DockAction) -> Bool {
        switch action {
        case .submitSwap, .unfocusField:
            true
        case .focusField:
            self == .sizeChange
        case .requestState, .haptic, .deactivateBody:
            false
        }
    }
}
