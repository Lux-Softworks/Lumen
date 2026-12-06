import Testing
@testable import Lumen

struct DockVoiceOverTests {
    @Test func sheetsThatCoverThePageAreModal() {
        #expect(DockVoiceOver.isModal(.search))
        #expect(DockVoiceOver.isModal(.knowledge))
        #expect(DockVoiceOver.isModal(.browserSettings))
        #expect(DockVoiceOver.isModal(.siteSettings))
    }

    @Test func barStatesThatLeaveThePageReachableAreNotModal() {
        #expect(!DockVoiceOver.isModal(.hidden))
        #expect(!DockVoiceOver.isModal(.collapsed))
        #expect(!DockVoiceOver.isModal(.launchPeek))
        #expect(!DockVoiceOver.isModal(.submittingSearch))
    }

    @Test func openingSearchMovesFocusToTheSearchField() {
        #expect(DockVoiceOver.focus(from: .collapsed, to: .search) == .searchField)
    }

    @Test func openingKnowledgeMovesFocusToTheKnowledgePanel() {
        #expect(DockVoiceOver.focus(from: .collapsed, to: .knowledge) == .body(.knowledge))
    }

    @Test func bothSettingsSheetsMoveFocusToTheSettingsPanel() {
        #expect(DockVoiceOver.focus(from: .collapsed, to: .browserSettings) == .body(.settings))
        #expect(DockVoiceOver.focus(from: .search, to: .siteSettings) == .body(.settings))
    }

    @Test func closingASheetReturnsFocusToTheCollapsedControls() {
        #expect(DockVoiceOver.focus(from: .knowledge, to: .collapsed) == .collapsedControls)
    }

    @Test func submittingASearchReturnsFocusToTheCollapsedControls() {
        #expect(DockVoiceOver.focus(from: .search, to: .submittingSearch) == .collapsedControls)
    }

    @Test func reenteringTheSameStateMovesNoFocus() {
        #expect(DockVoiceOver.focus(from: .search, to: .search) == nil)
    }

    @Test func movingBetweenBarStatesMovesNoFocus() {
        #expect(DockVoiceOver.focus(from: .collapsed, to: .hidden) == nil)
        #expect(DockVoiceOver.focus(from: .submittingSearch, to: .collapsed) == nil)
    }
}
