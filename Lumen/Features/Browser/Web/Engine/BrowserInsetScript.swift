import Foundation
import WebKit

struct BrowserInsetScript {
    static let atDocumentStart = PageScriptFile.source(named: "inset-start")

    static let atDocumentEnd = PageScriptFile.source(named: "inset-end")

    static func update(safeTop: Int = 0, safeBottom: Int) -> String {
        return """
            (function() {
                document.documentElement.style.setProperty('--lumen-safe-bottom', '\(safeBottom)px');
            })();
            """
    }
}
