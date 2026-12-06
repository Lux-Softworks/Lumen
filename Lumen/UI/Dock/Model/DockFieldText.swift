import Foundation

nonisolated enum DockFieldText {
    static let placeholder = "Search..."

    private static let urlChromePrefixes = ["https://www.", "http://www.", "https://", "http://"]

    static func displayed(state: BottomBarState, text: String, currentURL: URL?) -> String {
        switch state {
        case .browserSettings:
            return "Browser Settings"
        case .siteSettings:
            return neaten(url: currentURL?.absoluteString ?? text)
        case .knowledge:
            return "Knowledge"
        default:
            return text
        }
    }

    static func neaten(url: String) -> String {
        guard let urlComponents = URLComponents(string: url), let host = urlComponents.host else {
            return url.isEmpty ? placeholder : url
        }
        var cleanHost = host
        if cleanHost.hasPrefix("www.") {
            cleanHost.removeFirst(4)
        }
        return cleanHost
    }

    static func completion(
        typed: String,
        state: BottomBarState,
        isFocused: Bool,
        searchQueries: some Sequence<String>,
        historyURLs: some Sequence<String>
    ) -> String {
        guard state == .search, isFocused else { return "" }
        let typedCount = typed.count
        guard typedCount >= 1 else { return "" }
        for query in searchQueries where query.count > typedCount && query.hasPrefix(typed) {
            return String(query.dropFirst(typedCount))
        }
        for url in historyURLs {
            if url.count > typedCount, url.hasPrefix(typed) {
                return String(url.dropFirst(typedCount))
            }
            let stripped = strippingURLChrome(url)
            if stripped.count > typedCount, stripped.hasPrefix(typed) {
                return String(stripped.dropFirst(typedCount))
            }
        }
        return ""
    }

    static func isSubmittable(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func strippingURLChrome(_ url: String) -> String {
        let lower = url.lowercased()
        guard let prefix = urlChromePrefixes.first(where: { lower.hasPrefix($0) }) else { return url }
        return String(url.dropFirst(prefix.count))
    }
}
