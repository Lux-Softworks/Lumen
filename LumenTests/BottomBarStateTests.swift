import Testing
@testable import Lumen

struct BottomBarStateTests {
    @Test func openingTheDockFromRestFocusesTheSearchField() {
        #expect(BottomBarState.focusesSearchField(from: .collapsed, to: .search))
        #expect(BottomBarState.focusesSearchField(from: .hidden, to: .search))
    }

    @Test func launchFocusesTheSearchFieldAsTheDockStartsRising() {
        #expect(BottomBarState.focusesSearchField(from: .collapsed, to: .launchPeek))
    }

    @Test func launchRetargetToSearchDoesNotAskForFocusAgain() {
        #expect(!BottomBarState.focusesSearchField(from: .launchPeek, to: .search))
    }

    @Test func settingsAndKnowledgeNeverFocusTheSearchField() {
        #expect(!BottomBarState.focusesSearchField(from: .collapsed, to: .browserSettings))
        #expect(!BottomBarState.focusesSearchField(from: .search, to: .knowledge))
    }

    @Test func launchPeekKeepsTheFieldFocusedSoTheKeyboardIsNotDropped() {
        #expect(BottomBarState.launchPeek.keepsSearchFieldFocused)
        #expect(!BottomBarState.submittingSearch.keepsSearchFieldFocused)
    }
}
