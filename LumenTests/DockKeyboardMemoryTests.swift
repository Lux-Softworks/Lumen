import Foundation
import Testing
@testable import Lumen

struct DockKeyboardMemoryTests {
    private static func freshDefaults() throws -> UserDefaults {
        let suiteName = "DockKeyboardMemoryTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)

        return defaults
    }

    @Test func nothingIsRememberedBeforeAKeyboardHasShown() throws {
        let memory = DockKeyboardMemory(defaults: try Self.freshDefaults())
        #expect(memory.rememberedHeight == nil)
    }

    @Test func aMeasuredHeightIsRememberedByTheNextLaunch() throws {
        let defaults = try Self.freshDefaults()
        DockKeyboardMemory(defaults: defaults).remember(height: 336)
        #expect(DockKeyboardMemory(defaults: defaults).rememberedHeight == 336)
    }

    @Test func theLatestMeasuredHeightReplacesTheEarlierOne() throws {
        let defaults = try Self.freshDefaults()
        let memory = DockKeyboardMemory(defaults: defaults)
        memory.remember(height: 336)
        memory.remember(height: 291)
        #expect(DockKeyboardMemory(defaults: defaults).rememberedHeight == 291)
    }

    @Test func aHiddenKeyboardDoesNotEraseTheRememberedHeight() throws {
        let defaults = try Self.freshDefaults()
        let memory = DockKeyboardMemory(defaults: defaults)
        memory.remember(height: 336)
        memory.remember(height: 0)
        #expect(DockKeyboardMemory(defaults: defaults).rememberedHeight == 336)
    }
}
