import CoreGraphics
import Testing
@testable import Lumen

struct DockScaledSizeTests {
    @Test func defaultTextSizeKeepsEveryBaseSize() {
        let unscaled: (CGFloat) -> CGFloat = { $0 }

        #expect(DockScaledSize.magGlass.value(scaling: unscaled) == 19)
        #expect(DockScaledSize.historyIcon.value(scaling: unscaled) == 20)
        #expect(DockScaledSize.incognitoFont.value(scaling: unscaled) == 14)
        #expect(DockScaledSize.incognitoPadding.value(scaling: unscaled) == 4)
    }

    @Test func largerTextGrowsASizeBelowItsCap() {
        let slightlyLarger: (CGFloat) -> CGFloat = { $0 * 1.125 }

        #expect(DockScaledSize.incognitoFont.value(scaling: slightlyLarger) == 15.75)
    }

    @Test func accessibilityTextSizesStopEverySizeAtItsCap() {
        let huge: (CGFloat) -> CGFloat = { $0 * 3 }

        #expect(DockScaledSize.magGlass.value(scaling: huge) == 22)
        #expect(DockScaledSize.historyIcon.value(scaling: huge) == 24)
        #expect(DockScaledSize.incognitoFont.value(scaling: huge) == 17)
        #expect(DockScaledSize.incognitoPadding.value(scaling: huge) == 6)
    }
}
