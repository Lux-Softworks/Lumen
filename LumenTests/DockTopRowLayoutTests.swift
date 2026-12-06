import CoreGraphics
import Testing
@testable import Lumen

struct DockTopRowLayoutTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)
    nonisolated static let largeTextGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 22)

    @Test func magnifyingGlassSitsAtTheCentreOfTheCollapsedDock() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.magGlass == CGRect(x: 171, y: 15.5, width: 19, height: 19))
    }

    @Test func magnifyingGlassGrowsAroundTheSameCentre() {
        let frames = DockTopRowLayout.frames(for: Self.largeTextGeometry)
        #expect(frames.magGlass == CGRect(x: 169.5, y: 14, width: 22, height: 22))
    }

    @Test func fieldSpansFromItsRestingEdgeToTheSearchToggleCluster() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.fieldContainer == CGRect(x: 0, y: 3, width: 277.75, height: 44))
    }

    @Test func fieldNarrowsAsTheIncognitoToggleGrowsWithText() {
        let frames = DockTopRowLayout.frames(for: Self.largeTextGeometry)
        #expect(frames.fieldContainer.width == 272.5)
    }

    @Test func fieldMaskIsSolidAcrossTheWholeFieldAtRest() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.fieldSolidMask == CGRect(x: 0, y: 0, width: 277.75, height: 44))
    }

    @Test func fieldFadeWaitsJustPastTheFieldTrailingEdge() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.fieldFadeMask == CGRect(x: 277.75, y: 0, width: 16, height: 44))
    }

    @Test func leadingSlotIsWideEnoughForTheSiteSettingsGroup() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.leadingSlot == CGRect(x: 0, y: 3, width: 96, height: 44))
    }

    @Test func trailingClusterHugsTheRowTrailingEdgeAcrossHalfTheRow() {
        let frames = DockTopRowLayout.frames(for: Self.phoneGeometry)
        #expect(frames.trailingCluster == CGRect(x: 180.5, y: 3, width: 180.5, height: 44))
    }

    @Test func openEyesDrawLargerThanTheMagnifyingGlass() {
        #expect(abs(DockTopRowLayout.incognitoEyesPointSize(magGlassSize: 19) - 22) < 0.0001)
    }

    @Test func closedEyesGrowWithTheOpenEyes() {
        let size = DockTopRowLayout.closedEyesSize(magGlassSize: 19)
        #expect(abs(size.width - 27.7895) < 0.0001)
        #expect(abs(size.height - 18.5263) < 0.0001)
    }
}

struct DockTextEdgeFadeTests {
    @Test func textEdgeStaysSolidUntilTheLastSixteenPoints() {
        #expect(abs(DockTopRowLayout.textEdgeFadeStart(width: 312.25) - 0.94876) < 0.00001)
    }

    @Test func narrowTextFieldFadesAcrossItsWholeWidth() {
        #expect(DockTopRowLayout.textEdgeFadeStart(width: 12) == 0)
    }

    @Test func zeroWidthTextFieldHasNoSolidPart() {
        #expect(DockTopRowLayout.textEdgeFadeStart(width: 0) == 0)
    }
}
