import Testing
@testable import Lumen

struct DockStateTests {
    @Test func openingTheDockFromRestFocusesTheSearchField() {
        #expect(DockState.focusesSearchField(from: .collapsed, to: .search))
        #expect(DockState.focusesSearchField(from: .hidden, to: .search))
    }

    @Test func launchRiseLeavesTheSearchFieldUnfocused() {
        #expect(!DockState.focusesSearchField(from: .collapsed, to: .launchPeek))
    }

    @Test func launchRetargetToSearchFocusesTheSearchField() {
        #expect(DockState.focusesSearchField(from: .launchPeek, to: .search))
    }

    @Test func settingsAndKnowledgeNeverFocusTheSearchField() {
        #expect(!DockState.focusesSearchField(from: .collapsed, to: .browserSettings))
        #expect(!DockState.focusesSearchField(from: .search, to: .knowledge))
    }

    @Test func launchPeekLeavesTheFieldUnfocused() {
        #expect(!DockState.launchPeek.keepsSearchFieldFocused)
    }

    @Test func onlySearchKeepsTheFieldFocused() {
        #expect(DockState.search.keepsSearchFieldFocused)
        #expect(!DockState.submittingSearch.keepsSearchFieldFocused)
    }
}
