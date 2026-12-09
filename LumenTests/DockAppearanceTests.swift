import CoreGraphics
import Testing
@testable import Lumen

struct DockAppearanceTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private static func frame(for state: DockState) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil)
    }

    private static func appearance(of frame: DockFrame) -> DockAppearance {
        DockAppearance.make(frame: frame, geometry: phoneGeometry)
    }

    @Test func collapsedPillShowsControlsAndGlass() {
        let appearance = Self.appearance(of: Self.frame(for: .collapsed))

        #expect(appearance[.collapsedControlsAlpha] == 1)
        #expect(appearance[.magGlassAlpha] == 1)
        #expect(appearance[.searchRowAlpha] == 0)
        #expect(appearance[.pillWidth] == 80)
    }

    @Test func hiddenStripHidesTheButtons() {
        let appearance = Self.appearance(of: Self.frame(for: .hidden))

        #expect(appearance[.collapsedControlsAlpha] == 0)
    }

    @Test func buttonsFadeInStepWithTheSheetHeight() {
        var frame = Self.frame(for: .collapsed)
        frame[.sheetVisibleHeight] = 50
        let appearance = Self.appearance(of: frame)

        #expect(appearance[.collapsedControlsAlpha] == 0.5)
    }

    @Test func hiddenStripHidesTheSearchButton() {
        let appearance = Self.appearance(of: Self.frame(for: .hidden))

        #expect(appearance[.pillMaskAlpha] == 0)
        #expect(appearance[.magGlassAlpha] == 0)
    }

    @Test func searchButtonFadesInStepWithTheSheetHeight() {
        var frame = Self.frame(for: .collapsed)
        frame[.sheetVisibleHeight] = 50
        let appearance = Self.appearance(of: frame)

        #expect(appearance[.pillMaskAlpha] == 0.5)
        #expect(appearance[.magGlassAlpha] == 0.5)
    }

    @Test func openPillShowsSearchRowOnly() {
        let appearance = Self.appearance(of: Self.frame(for: .search))

        #expect(appearance[.searchRowAlpha] == 1)
        #expect(appearance[.collapsedControlsAlpha] == 0)
        #expect(appearance[.magGlassAlpha] == 0)
        #expect(appearance[.pillWidth] == 361)
    }

    @Test func glassAndSearchRowOverlapAtAQuarter() {
        var frame = Self.frame(for: .collapsed)
        frame[.pillWidthProgress] = 0.25
        let appearance = Self.appearance(of: frame)

        #expect(appearance[.magGlassAlpha] > 0)
        #expect(appearance[.searchRowAlpha] > 0)
    }

    @Test func suggestionsRevealByHalfwayOpen() {
        var frame = Self.frame(for: .search)
        frame[.suggestionsAlpha] = 1
        frame[.pillProgress] = 0.25
        let quarter = Self.appearance(of: frame)
        frame[.pillProgress] = 0.6
        let sixtyPercent = Self.appearance(of: frame)

        #expect(quarter[.suggestionsAlpha] == 0.5)
        #expect(sixtyPercent[.suggestionsAlpha] == 1)
    }

    @Test func dockAlphaFadesEverythingButGeometry() {
        var frame = Self.frame(for: .search)
        frame[.dockAlpha] = 0.5
        let appearance = Self.appearance(of: frame)

        #expect(appearance[.searchRowAlpha] == 0.5)
        #expect(appearance[.surfaceMaskAlpha] == 0.5)
        #expect(appearance[.backdropAlpha] == 0.175)
        #expect(appearance[.pillWidth] == 361)
    }

    @Test func sheetPositionAddsTheDropOffset() {
        var frame = Self.frame(for: .collapsed)
        frame[.sheetVisibleHeight] = 80
        frame[.dockOffset] = 80
        let appearance = Self.appearance(of: frame)

        #expect(appearance[.sheetY] == 852)
    }

    @Test func searchTextStartsUnderTheGlass() {
        let appearance = Self.appearance(of: Self.frame(for: .collapsed))

        let expected = PillState.searchTextOffset(
            progress: 0,
            openWidth: 361,
            glassLeadingInset: 30.5,
            restingInset: 20
        )

        #expect(appearance[.searchTextX] == Double(expected))
    }
}
