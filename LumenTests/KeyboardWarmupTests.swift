import Testing
@testable import Lumen

@MainActor
struct KeyboardWarmupTests {
    @Test func workQueuedBeforeTheWarmupWaitsForIt() {
        let warmup = KeyboardWarmup()
        var ranCount = 0
        warmup.whenWarmed { ranCount += 1 }
        #expect(ranCount == 0)
        warmup.markWarmed()
        #expect(ranCount == 1)
    }

    @Test func workQueuedAfterTheWarmupRunsImmediately() {
        let warmup = KeyboardWarmup()
        warmup.markWarmed()
        var ranCount = 0
        warmup.whenWarmed { ranCount += 1 }
        #expect(ranCount == 1)
    }

    @Test func queuedWorkRunsOnceEvenIfTheWarmupFinishesTwice() {
        let warmup = KeyboardWarmup()
        var ranCount = 0
        warmup.whenWarmed { ranCount += 1 }
        warmup.markWarmed()
        warmup.markWarmed()
        #expect(ranCount == 1)
    }
}
