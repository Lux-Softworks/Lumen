import Foundation

nonisolated enum DockTimeBase: Equatable, Sendable {
    case startingNow
    case continuing(origin: Double)

    func origin(capturedAt now: Double) -> Double {
        switch self {
        case .startingNow: now
        case .continuing(let origin): origin
        }
    }
}
