import Testing
@testable import Lumen

struct DockCompletionCacheTests {
    @Test func repeatingTheSameQuerySkipsTheHistoryScan() {
        var cache = DockCompletionCache()
        var scanCount = 0
        let query = DockCompletionQuery(typed: "lu", state: .search, isFocused: true)

        _ = cache.refresh(for: query) {
            scanCount += 1; return "men.app"
        }
        _ = cache.refresh(for: query) {
            scanCount += 1; return "men.app"
        }

        #expect(scanCount == 1)
    }

    @Test func typingAnotherCharacterScansAgain() {
        var cache = DockCompletionCache()
        var scanCount = 0

        _ = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: true)) {
            scanCount += 1; return "men.app"
        }
        _ = cache.refresh(for: DockCompletionQuery(typed: "lum", state: .search, isFocused: true)) {
            scanCount += 1; return "en.app"
        }

        #expect(scanCount == 2)
    }

    @Test func losingFocusScansAgain() {
        var cache = DockCompletionCache()
        var scanCount = 0

        _ = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: true)) {
            scanCount += 1; return "men.app"
        }
        _ = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: false)) {
            scanCount += 1; return ""
        }

        #expect(scanCount == 2)
    }

    @Test func aNewCompletionIsReportedAsAChange() {
        var cache = DockCompletionCache()

        let changed = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: true)) {
            "men.app"
        }

        #expect(changed)
        #expect(cache.completion == "men.app")
    }

    @Test func aScanThatFindsTheSameCompletionIsNotAChange() {
        var cache = DockCompletionCache()
        _ = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: true)) { "men.app" }

        let changed = cache.refresh(for: DockCompletionQuery(typed: "lu", state: .search, isFocused: false)) {
            "men.app"
        }

        #expect(!changed)
    }

    @Test func aSkippedScanIsNotAChange() {
        var cache = DockCompletionCache()
        let query = DockCompletionQuery(typed: "lu", state: .search, isFocused: true)
        _ = cache.refresh(for: query) { "men.app" }

        let changed = cache.refresh(for: query) { "men.app" }

        #expect(!changed)
        #expect(cache.completion == "men.app")
    }
}
