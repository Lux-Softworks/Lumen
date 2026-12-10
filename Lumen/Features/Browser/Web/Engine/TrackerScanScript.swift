import Foundation
import WebKit

enum TrackerScanScript {
    static let handlerName = "trackerScan"

    static let source = PageScriptFile.source(named: "tracker-scan")
}

final class TrackerScanMessageHandler: NSObject, WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
    ) {
        guard message.name == TrackerScanScript.handlerName,
            let body = message.body as? [String: Any],
            let urlStrings = body["urls"] as? [String],
            let interceptor = message.webView?.navigationDelegate as? NetworkInterceptor
        else {
            return
        }

        interceptor.recordResourceURLs(urlStrings.compactMap(URL.init(string:)))
    }
}
