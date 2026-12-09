import Foundation

nonisolated struct DockKeyboardMemory {
    private static let heightKey = "dock.keyboardHeight"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var rememberedHeight: Double? {
        let height = defaults.double(forKey: Self.heightKey)

        return height > 0 ? height : nil
    }

    func remember(height: Double) {
        guard height > 0 else { return }

        defaults.set(height, forKey: Self.heightKey)
    }
}
