import Foundation
import Testing
@testable import Lumen

struct DockFieldTextTests {
    @Test func browserSettingsShowsItsTitleInsteadOfTheTypedText() {
        let displayed = DockFieldText.displayed(state: .browserSettings, text: "swift", currentURL: nil)

        #expect(displayed == "Browser Settings")
    }

    @Test func knowledgeShowsItsTitleInsteadOfTheTypedText() {
        let displayed = DockFieldText.displayed(state: .knowledge, text: "swift", currentURL: nil)

        #expect(displayed == "Knowledge")
    }

    @Test func siteSettingsShowsTheCurrentSiteHostWithoutWww() {
        let displayed = DockFieldText.displayed(
            state: .siteSettings,
            text: "swift",
            currentURL: URL(string: "https://www.apple.com/mac/")
        )

        #expect(displayed == "apple.com")
    }

    @Test func siteSettingsWithoutAPageFallsBackToTheTypedText() {
        let displayed = DockFieldText.displayed(state: .siteSettings, text: "swift", currentURL: nil)

        #expect(displayed == "swift")
    }

    @Test func searchShowsTheTypedText() {
        let displayed = DockFieldText.displayed(state: .search, text: "swift", currentURL: nil)

        #expect(displayed == "swift")
    }

    @Test func neatenKeepsHostsThatDoNotStartWithWww() {
        #expect(DockFieldText.neaten(url: "https://developer.apple.com/documentation") == "developer.apple.com")
    }

    @Test func neatenShowsThePlaceholderForAnEmptyAddress() {
        #expect(DockFieldText.neaten(url: "") == "Search...")
    }

    @Test func neatenLeavesTextWithoutAHostUnchanged() {
        #expect(DockFieldText.neaten(url: "swift") == "swift")
    }

    @Test func completionPrefersAPastSearchOverAVisitedPage() {
        let completion = DockFieldText.completion(
            typed: "sw",
            state: .search,
            isFocused: true,
            searchQueries: ["swift testing"],
            historyURLs: ["swiftui.dev"]
        )

        #expect(completion == "ift testing")
    }

    @Test func completionSkipsAPastSearchThatIsNotLongerThanTheTypedText() {
        let completion = DockFieldText.completion(
            typed: "swift",
            state: .search,
            isFocused: true,
            searchQueries: ["swift", "swift charts"],
            historyURLs: []
        )

        #expect(completion == " charts")
    }

    @Test func completionMatchesAVisitedPageByItsFullAddress() {
        let completion = DockFieldText.completion(
            typed: "https://ap",
            state: .search,
            isFocused: true,
            searchQueries: [],
            historyURLs: ["https://apple.com"]
        )

        #expect(completion == "ple.com")
    }

    @Test func completionMatchesAVisitedPageWithItsSchemeAndWwwStripped() {
        let completion = DockFieldText.completion(
            typed: "ap",
            state: .search,
            isFocused: true,
            searchQueries: [],
            historyURLs: ["https://www.apple.com/mac"]
        )

        #expect(completion == "ple.com/mac")
    }

    @Test func completionIsCaseSensitive() {
        let completion = DockFieldText.completion(
            typed: "Sw",
            state: .search,
            isFocused: true,
            searchQueries: ["swift"],
            historyURLs: []
        )

        #expect(completion.isEmpty)
    }

    @Test func completionIsEmptyWhileTheFieldIsNotFocused() {
        let completion = DockFieldText.completion(
            typed: "sw",
            state: .search,
            isFocused: false,
            searchQueries: ["swift"],
            historyURLs: []
        )

        #expect(completion.isEmpty)
    }

    @Test func completionIsEmptyOutsideSearch() {
        let completion = DockFieldText.completion(
            typed: "sw",
            state: .siteSettings,
            isFocused: true,
            searchQueries: ["swift"],
            historyURLs: []
        )

        #expect(completion.isEmpty)
    }

    @Test func completionIsEmptyBeforeAnythingIsTyped() {
        let completion = DockFieldText.completion(
            typed: "",
            state: .search,
            isFocused: true,
            searchQueries: ["swift"],
            historyURLs: []
        )

        #expect(completion.isEmpty)
    }

    @Test func blankTextCannotBeSubmitted() {
        #expect(!DockFieldText.isSubmittable("  \n"))
    }

    @Test func textWithAVisibleCharacterCanBeSubmitted() {
        #expect(DockFieldText.isSubmittable(" swift "))
    }
}
