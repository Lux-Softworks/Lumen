import Testing
@testable import Lumen

struct DockLayoutTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private func frame(for state: DockState, geometry: DockGeometry = phoneGeometry) -> DockFrame {
        DockLayout.frame(for: state, geometry: geometry, carryingCoverFrom: nil)
    }

    @Test func raisedSheetCornerSharesItsCentreWithThePillEnds() {
        #expect(DockLayout.raisedCornerRadius == 40)
        #expect(DockLayout.raisedCornerRadius - Double(PillState.edgeGap) == Double(PillState.height) / 2)
    }

    @Test func searchFrameScalesWithScreenHeight() {
        let tallGeometry = DockGeometry(screenWidth: 393, screenHeight: 1000, magGlassSize: 19)
        #expect(frame(for: .search)[.sheetVisibleHeight] == 852 * 0.67)
        #expect(frame(for: .search, geometry: tallGeometry)[.sheetVisibleHeight] == 670)
    }

    @Test func searchSheetSitsAFixedClearanceAboveTheKeyboard() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 336
        #expect(frame(for: .search, geometry: geometry)[.sheetVisibleHeight] == 571)
    }

    @Test func searchSheetAboveAShortKeyboardKeepsItsHeightWithoutTheKeyboard() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 260
        #expect(frame(for: .search, geometry: geometry)[.sheetVisibleHeight] == 852 * 0.67)
    }

    @Test func searchSheetNeverRisesAboveTheKnowledgeHeight() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 700
        #expect(frame(for: .search, geometry: geometry)[.sheetVisibleHeight] == 852 * 0.9)
    }

    @Test func suggestionsEndAtTheKeyboardTop() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 336
        #expect(DockLayout.suggestionsBottom(geometry: geometry) == 235)
    }

    @Test func suggestionsEndAtTheKeyboardTopWhenTheSheetIsCapped() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 700
        #expect(abs(DockLayout.suggestionsBottom(geometry: geometry) - 66.8) < 0.000_001)
    }

    @Test func suggestionsEndAtTheSearchSheetBottomWhenNoKeyboardIsKnown() {
        #expect(DockLayout.suggestionsBottom(geometry: Self.phoneGeometry) == 852 * 0.67)
    }

    @Test func settingsSheetKeepsItsHeightWhenTheKeyboardIsKnown() {
        var geometry = Self.phoneGeometry
        geometry.keyboardHeight = 336
        #expect(frame(for: .browserSettings, geometry: geometry)[.sheetVisibleHeight] == 852 * 0.67)
    }

    @Test func collapsedFrameShowsControlsAndClosedPill() {
        let collapsed = frame(for: .collapsed)
        #expect(collapsed[.sheetVisibleHeight] == 80)
        #expect(collapsed[.sheetCornerRadius] == 0)
        #expect(collapsed[.backdropAlpha] == 0)
        #expect(collapsed[.pillProgress] == 0)
        #expect(collapsed[.magGlassOpacity] == 1)
        #expect(collapsed[.suggestionsAlpha] == 1)
    }

    @Test func launchPeekRisesToThirtyPercentWithOpenPill() {
        let launchPeek = frame(for: .launchPeek)
        #expect(launchPeek[.sheetVisibleHeight] == 852 * 0.30)
        #expect(launchPeek[.pillProgress] == 1)
        #expect(launchPeek[.sheetCornerRadius] == 40)
    }

    @Test func knowledgeOpensTallerWithFolderSlot() {
        let knowledge = frame(for: .knowledge)
        #expect(knowledge[.sheetVisibleHeight] == 852 * 0.9)
        #expect(knowledge[.leadingSlotWidth] == 44)
        #expect(knowledge[.leadingSlotPadding] == 12)
        #expect(knowledge[.folderAlpha] == 1)
        #expect(knowledge[.gearAlpha] == 0)
        #expect(knowledge[.knowledgeAlpha] == 1)
        #expect(knowledge[.suggestionsAlpha] == 0)
    }

    @Test func siteSettingsShowsNavigationGroupAndReload() {
        let siteSettings = frame(for: .siteSettings)
        #expect(siteSettings[.leadingSlotWidth] == 96)
        #expect(siteSettings[.siteGroupAlpha] == 1)
        #expect(siteSettings[.reloadAlpha] == 1)
        #expect(siteSettings[.leadingContentInset] == 14)
    }

    @Test func browserSettingsShowsGearAndHidesToggle() {
        let browserSettings = frame(for: .browserSettings)
        #expect(browserSettings[.gearAlpha] == 1)
        #expect(browserSettings[.incognitoToggleAlpha] == 0)
    }

    @Test func settingsGlyphsSitAsFarFromThePillEdgesAsTheSearchText() {
        let browserSettings = frame(for: .browserSettings)
        let knowledge = frame(for: .knowledge)
        #expect(browserSettings[.leadingContentInset] == 8)
        #expect(browserSettings[.trailingContentInset] == 7)
        #expect(knowledge[.leadingContentInset] == 8)
    }

    @Test func searchTextSitsTwentyPointsInAndTheEyesBoxEighteen() {
        let search = frame(for: .search)
        #expect(search[.leadingContentInset] == 20)
        #expect(search[.trailingContentInset] == 18)
    }

    @Test func coverChannelsCarryOverFromThePreviousFrame() {
        let previous = DockFrame([.coverVisibleHeight: 500, .coverDarkness: 0.95])
        let carried = DockLayout.frame(for: .collapsed, geometry: Self.phoneGeometry, carryingCoverFrom: previous)
        #expect(carried[.coverVisibleHeight] == 500)
        #expect(carried[.coverDarkness] == 0.95)
    }

    @Test func rowWidthLeavesSixteenPointsEachSide() {
        #expect(Self.phoneGeometry.rowWidth == 361)
    }

    @Test func aStoredZeroEqualsAMissingChannel() {
        #expect(DockFrame([.dockAlpha: 0]) == DockFrame([:]))
    }

    @Test func everyStateExceptHiddenAndCollapsedIsExpanded() {
        #expect(!DockLayout.isExpanded(.hidden))
        #expect(!DockLayout.isExpanded(.collapsed))
        #expect(DockLayout.isExpanded(.launchPeek))
        #expect(DockLayout.isExpanded(.submittingSearch))
    }
}
