import os

enum DockSignposts {
    static let signposter = OSSignposter(subsystem: "app.lumen", category: "Dock")

    static func sequenceStarted(finalState: BottomBarState) {
        signposter.emitEvent("sequence", "\(String(describing: finalState), privacy: .public)")
    }

    static func actionPerformed(_ action: DockAction) {
        signposter.emitEvent("action", "\(String(describing: action), privacy: .public)")
    }
}
