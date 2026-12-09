import Testing
@testable import Lumen

struct TabViewStateTests {
    @Test func closingACardInTheTabGridKeepsTheSearchFieldFocused() {
        #expect(TabViewState.shrunk.dismissesKeyboardOnActiveTabChange(tabsRemaining: 1) == false)
    }

    @Test func switchingTabsFromAPageDismissesTheKeyboard() {
        #expect(TabViewState.fullScreen.dismissesKeyboardOnActiveTabChange(tabsRemaining: 2) == true)
    }

    @Test func openingATabFromTheGridDismissesTheKeyboard() {
        #expect(TabViewState.expanding.dismissesKeyboardOnActiveTabChange(tabsRemaining: 2) == true)
    }

    @Test func closingTheLastTabLeavesTheKeyboardAlone() {
        #expect(TabViewState.fullScreen.dismissesKeyboardOnActiveTabChange(tabsRemaining: 0) == false)
    }
}
