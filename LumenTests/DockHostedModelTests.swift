import Testing
@testable import Lumen

struct DockHostedModelTests {
    @Test func browserSettingsStaysLatchedWhileStateReturnsToCollapsed() {
        let model = DockHostedModel()
        model.state = .browserSettings
        model.state = .collapsed
        #expect(model.settingsState == .browserSettings)
    }

    @Test func siteSettingsLatchesSiteSettingsState() {
        let model = DockHostedModel()
        model.state = .browserSettings
        model.state = .siteSettings
        model.state = .collapsed
        #expect(model.settingsState == .siteSettings)
    }

    @Test func suggestionsKeepSearchLayoutWhenSearchGoesToKnowledge() {
        let model = DockHostedModel()
        model.state = .search
        model.state = .knowledge
        #expect(model.suggestionsKeepSearchLayout)
    }

    @Test func suggestionsKeepSearchLayoutWhenSearchGoesToBrowserSettings() {
        let model = DockHostedModel()
        model.state = .search
        model.state = .browserSettings
        #expect(model.suggestionsKeepSearchLayout)
    }

    @Test func suggestionsUseIdleLayoutWhenSearchGoesToCollapsed() {
        let model = DockHostedModel()
        model.state = .search
        model.state = .collapsed
        #expect(!model.suggestionsKeepSearchLayout)
    }

    @Test func suggestionsKeepIdleLayoutWhenCollapsedGoesToKnowledge() {
        let model = DockHostedModel()
        model.state = .collapsed
        model.state = .knowledge
        #expect(!model.suggestionsKeepSearchLayout)
    }

    @Test func suggestionsUseIdleLayoutWhenSearchWasNeverShown() {
        let model = DockHostedModel()
        model.state = .collapsed
        #expect(!model.suggestionsKeepSearchLayout)
    }
}
