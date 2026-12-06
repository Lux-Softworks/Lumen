import Testing
@testable import Lumen

struct DockTimeBaseTests {
    @Test func freshStartUsesTheTimeCapturedBeforeSampling() {
        #expect(DockTimeBase.startingNow.origin(capturedAt: 12.5) == 12.5)
    }

    @Test func retargetKeepsTheRunningOriginWhateverTheCurrentTime() {
        #expect(DockTimeBase.continuing(origin: 10).origin(capturedAt: 12.5) == 10)
    }
}
