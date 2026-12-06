import CoreGraphics
import Testing
@testable import Lumen

struct DockFieldLimitTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)
    nonisolated static let noText = DockTrailingContent(hasText: false, incognitoLabelShare: 0)
    nonisolated static let withText = DockTrailingContent(hasText: true, incognitoLabelShare: 0)
    nonisolated static let incognito = DockTrailingContent(hasText: false, incognitoLabelShare: 88)
    nonisolated static let incognitoWithText = DockTrailingContent(hasText: true, incognitoLabelShare: 88)
    nonisolated static let midTransition: Double = 0.05

    private static func frame(for state: BottomBarState, content: DockTrailingContent) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil, content: content)
    }

    private static func transition(
        from fromState: BottomBarState,
        to toState: BottomBarState,
        content: DockTrailingContent
    ) -> DockSequence {
        DockTimeline.transition(
            from: frame(for: fromState, content: content),
            fromState: fromState,
            to: toState,
            geometry: phoneGeometry,
            reduceMotion: false,
            content: content
        )
    }

    private static func encroachment(of state: BottomBarState, content: DockTrailingContent) -> Double {
        DockAppearance.make(frame: frame(for: state, content: content), geometry: phoneGeometry)[.searchTextEncroachment]
    }

    @Test func incognitoToggleIsOneAndThreeQuarterGlassesWideWhenRegular() {
        let width = DockTopRowLayout.incognitoToggleWidth(
            magGlassSize: 19,
            labelWidth: 70,
            padding: 4,
            isIncognitoActive: false
        )

        #expect(width == 33.25)
    }

    @Test func incognitoToggleWidensByItsLabelSpacingAndPaddingWhenActive() {
        let width = DockTopRowLayout.incognitoToggleWidth(
            magGlassSize: 19,
            labelWidth: 70,
            padding: 4,
            isIncognitoActive: true
        )

        #expect(width == 121.25)
    }

    @Test func incognitoLabelShareIsTheLabelWithItsSpacingAndPadding() {
        let share = DockTopRowLayout.incognitoLabelShare(labelWidth: 70, padding: 4, isIncognitoActive: true)

        #expect(share == 88)
    }

    @Test func incognitoLabelShareIsZeroWhenNotIncognito() {
        let share = DockTopRowLayout.incognitoLabelShare(labelWidth: 70, padding: 4, isIncognitoActive: false)

        #expect(share == 0)
    }

    @Test func searchReservesOnlyTheEyesToggleWithoutText() {
        #expect(Self.frame(for: .search, content: Self.noText)[.fieldTrailingReserve] == 33.25)
    }

    @Test func searchReservesTheClearButtonAndEyesToggleWithText() {
        #expect(Self.frame(for: .search, content: Self.withText)[.fieldTrailingReserve] == 77.25)
    }

    @Test func searchReservesTheIncognitoLabelBesideTheEyes() {
        #expect(Self.frame(for: .search, content: Self.incognito)[.fieldTrailingReserve] == 121.25)
    }

    @Test func searchReservesClearButtonAndIncognitoLabelTogether() {
        #expect(Self.frame(for: .search, content: Self.incognitoWithText)[.fieldTrailingReserve] == 165.25)
    }

    @Test func collapsedReservesNoClearButtonEvenWithText() {
        #expect(Self.frame(for: .collapsed, content: Self.withText)[.fieldTrailingReserve] == 33.25)
    }

    @Test func siteSettingsReservesTheReloadButtonOnly() {
        #expect(Self.frame(for: .siteSettings, content: Self.incognitoWithText)[.fieldTrailingReserve] == 44)
    }

    @Test func browserSettingsReservesNothing() {
        #expect(Self.frame(for: .browserSettings, content: Self.incognitoWithText)[.fieldTrailingReserve] == 0)
    }

    @Test func clearButtonShowsInSearchWithText() {
        #expect(Self.frame(for: .search, content: Self.withText)[.clearAlpha] == 1)
    }

    @Test func clearButtonHidesInSearchWithoutText() {
        #expect(Self.frame(for: .search, content: Self.noText)[.clearAlpha] == 0)
    }

    @Test func clearButtonHidesOutsideSearchEvenWithText() {
        #expect(Self.frame(for: .siteSettings, content: Self.withText)[.clearAlpha] == 0)
    }

    @Test func clearButtonAlphaFollowsTheDockAlpha() {
        var frame = Self.frame(for: .search, content: Self.withText)
        frame[.dockAlpha] = 0.5

        #expect(DockAppearance.make(frame: frame, geometry: Self.phoneGeometry)[.clearAlpha] == 0.5)
    }

    @Test func searchWithTextToSiteSettingsEndsOnTheReloadReserve() {
        let sequence = Self.transition(from: .search, to: .siteSettings, content: Self.withText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 77.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 44)
    }

    @Test func searchWithTextToSiteSettingsMovesTheReserveDuringTheMotion() {
        let reserve = Self.transition(from: .search, to: .siteSettings, content: Self.withText)
            .frame(at: Self.midTransition)[.fieldTrailingReserve]

        #expect(reserve < 77.25)
        #expect(reserve > 44)
    }

    @Test func searchWithTextToSiteSettingsFadesTheClearButtonDuringTheMotion() {
        let alpha = Self.transition(from: .search, to: .siteSettings, content: Self.withText)
            .frame(at: Self.midTransition)[.clearAlpha]

        #expect(alpha < 1)
        #expect(alpha > 0)
    }

    @Test func searchToSiteSettingsWithoutTextGrowsTheReserveToTheReloadButton() {
        let sequence = Self.transition(from: .search, to: .siteSettings, content: Self.noText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 33.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 44)
    }

    @Test func incognitoSearchToSiteSettingsDropsTheLabelReserve() {
        let sequence = Self.transition(from: .search, to: .siteSettings, content: Self.incognito)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 121.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 44)
    }

    @Test func searchWithTextToCollapsedReleasesTheClearReserve() {
        let sequence = Self.transition(from: .search, to: .collapsed, content: Self.withText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 77.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 33.25)
    }

    @Test func searchWithTextToCollapsedMovesTheReserveDuringTheMotion() {
        let reserve = Self.transition(from: .search, to: .collapsed, content: Self.withText)
            .frame(at: Self.midTransition)[.fieldTrailingReserve]

        #expect(reserve < 77.25)
        #expect(reserve > 33.25)
    }

    @Test func searchToCollapsedWithoutTextKeepsTheToggleReserve() {
        let sequence = Self.transition(from: .search, to: .collapsed, content: Self.noText)

        #expect(sequence.frame(at: Self.midTransition)[.fieldTrailingReserve] == 33.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 33.25)
    }

    @Test func incognitoSearchWithTextToCollapsedKeepsTheLabelReserve() {
        let sequence = Self.transition(from: .search, to: .collapsed, content: Self.incognitoWithText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 165.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 121.25)
    }

    @Test func searchWithTextToBrowserSettingsReleasesTheWholeReserve() {
        let sequence = Self.transition(from: .search, to: .browserSettings, content: Self.withText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 77.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 0)
    }

    @Test func searchToBrowserSettingsWithoutTextReleasesTheToggleReserve() {
        let sequence = Self.transition(from: .search, to: .browserSettings, content: Self.noText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 33.25)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 0)
    }

    @Test func incognitoSearchToKnowledgeReleasesTheLabelReserveDuringTheMotion() {
        let sequence = Self.transition(from: .search, to: .knowledge, content: Self.incognito)
        let reserve = sequence.frame(at: Self.midTransition)[.fieldTrailingReserve]

        #expect(reserve < 121.25)
        #expect(reserve > 0)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 0)
    }

    @Test func knowledgeToSearchWithTextGrowsTheReserveBack() {
        let sequence = Self.transition(from: .knowledge, to: .search, content: Self.withText)

        #expect(sequence.frame(at: 0)[.fieldTrailingReserve] == 0)
        #expect(sequence.finalFrame[.fieldTrailingReserve] == 77.25)
    }

    @Test func openingSearchEndsWithTheIncognitoLabelReserved() {
        let sequence = Self.transition(from: .collapsed, to: .search, content: Self.incognito)

        #expect(sequence.finalFrame[.fieldTrailingReserve] == 121.25)
    }

    @Test func submitEndsWithTheIncognitoLabelReserved() {
        let sequence = DockTimeline.submit(
            from: Self.frame(for: .search, content: Self.incognitoWithText),
            geometry: Self.phoneGeometry,
            reduceMotion: false,
            content: Self.incognitoWithText
        )

        #expect(sequence.finalFrame[.fieldTrailingReserve] == 121.25)
    }

    @Test func releasingIntoSearchWithTextReservesTheClearButton() {
        let sequence = DockTimeline.release(
            from: Self.frame(for: .collapsed, content: Self.withText),
            to: .search,
            fromState: .collapsed,
            geometry: Self.phoneGeometry,
            reduceMotion: false,
            content: Self.withText
        )

        #expect(sequence.finalFrame[.fieldTrailingReserve] == 77.25)
        #expect(sequence.finalFrame[.clearAlpha] == 1)
    }

    @Test func searchFadeStartsAtTheFieldEndWithoutText() {
        #expect(Self.encroachment(of: .search, content: Self.noText) == 0)
    }

    @Test func searchFadeStartsBeforeTheClearButtonWithText() {
        #expect(Self.encroachment(of: .search, content: Self.withText) == 44)
    }

    @Test func searchFadeStartsBeforeTheIncognitoLabel() {
        #expect(Self.encroachment(of: .search, content: Self.incognito) == 88)
    }

    @Test func siteSettingsFadeStartsBeforeTheReloadButton() {
        #expect(Self.encroachment(of: .siteSettings, content: Self.noText) == 101.75)
    }

    @Test func browserSettingsFieldEndsBeforeTheClusterPadding() {
        #expect(Self.encroachment(of: .browserSettings, content: Self.noText) == 0)
    }

    @Test func closedPillFadeStillFollowsTheTrailingRider() {
        #expect(Self.encroachment(of: .collapsed, content: Self.noText) == 291.5)
    }

    @Test func searchFieldStopsTwelvePointsBeforeTheEyesToggle() {
        let limit = DockTopRowLayout.fieldLimit(for: .search, geometry: Self.phoneGeometry, content: Self.noText)

        #expect(limit.trailingEdge == 315.75)
        #expect(limit.visibleWidth == 277.75)
    }

    @Test func clearButtonPullsTheSearchFieldEndInByItsWidth() {
        let limit = DockTopRowLayout.fieldLimit(for: .search, geometry: Self.phoneGeometry, content: Self.withText)

        #expect(limit.trailingEdge == 271.75)
        #expect(limit.visibleWidth == 233.75)
    }

    @Test func incognitoLabelPullsTheSearchFieldEndIn() {
        let limit = DockTopRowLayout.fieldLimit(for: .search, geometry: Self.phoneGeometry, content: Self.incognito)

        #expect(limit.trailingEdge == 227.75)
    }

    @Test func siteSettingsFieldStopsBeforeTheReloadButtonAndAfterTheSiteGroup() {
        let limit = DockTopRowLayout.fieldLimit(for: .siteSettings, geometry: Self.phoneGeometry, content: Self.noText)

        #expect(limit.trailingEdge == 305)
        #expect(limit.visibleWidth == 176)
    }

    @Test func browserSettingsFieldRunsToTheClusterPaddingWithNoTrailingButtons() {
        let limit = DockTopRowLayout.fieldLimit(
            for: .browserSettings,
            geometry: Self.phoneGeometry,
            content: Self.noText
        )

        #expect(limit.trailingEdge == 349)
        #expect(limit.visibleWidth == 278)
    }

    @Test func typingInSearchShiftsOnlyTheClearChannels() {
        let shift = DockLayout.trailingContentShift(
            from: Self.frame(for: .search, content: Self.noText),
            to: Self.frame(for: .search, content: Self.withText)
        )

        #expect(shift == [.clearAlpha: 1, .fieldTrailingReserve: 44])
    }

    @Test func unchangedContentShiftsNothing() {
        let shift = DockLayout.trailingContentShift(
            from: Self.frame(for: .search, content: Self.withText),
            to: Self.frame(for: .search, content: Self.withText)
        )

        #expect(shift.isEmpty)
    }

    @Test func turningIncognitoOnShiftsTheReserveByTheLabelShare() {
        let shift = DockLayout.trailingContentShift(
            from: Self.frame(for: .search, content: Self.noText),
            to: Self.frame(for: .search, content: Self.incognito)
        )

        #expect(shift == [.fieldTrailingReserve: 88])
    }
}
