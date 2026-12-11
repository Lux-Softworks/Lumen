import WebKit

enum InjectedScriptWorld: Sendable {
    case page
    case lumen

    static let lumenWorldName = "lumen"

    var contentWorld: WKContentWorld {
        switch self {
        case .page: .page
        case .lumen: .world(name: Self.lumenWorldName)
        }
    }
}

enum ScriptMessageHandlerID: String, CaseIterable, Sendable {
    case fingerprintObserver
    case trackerScan
    case readingSignal
    case annotation
    case firstPaint

    var world: InjectedScriptWorld {
        switch self {
        case .fingerprintObserver: .page
        case .trackerScan, .readingSignal, .annotation, .firstPaint: .lumen
        }
    }
}

extension WKUserContentController {
    func add(_ handler: any WKScriptMessageHandler, for id: ScriptMessageHandlerID) {
        add(handler, contentWorld: id.world.contentWorld, name: id.rawValue)
    }

    func removeScriptMessageHandler(for id: ScriptMessageHandlerID) {
        removeScriptMessageHandler(forName: id.rawValue, contentWorld: id.world.contentWorld)
    }
}
