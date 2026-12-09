import Foundation

nonisolated struct DockCompletionQuery: Equatable, Sendable {
    let typed: String
    let state: DockState
    let isFocused: Bool
}

nonisolated struct DockCompletionCache: Sendable {
    private(set) var completion = ""
    private var lastQuery: DockCompletionQuery?

    mutating func refresh(for query: DockCompletionQuery, scan: () -> String) -> Bool {
        guard query != lastQuery else { return false }

        lastQuery = query
        let next = scan()
        guard next != completion else { return false }

        completion = next

        return true
    }
}
