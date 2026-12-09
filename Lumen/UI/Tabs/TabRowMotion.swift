import SwiftUI

nonisolated enum TabRowMotion {
    static func animation(previousCount: Int, currentCount: Int, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion, currentCount < previousCount else { return nil }

        return .spring(response: 0.28, dampingFraction: 0.85)
    }
}
