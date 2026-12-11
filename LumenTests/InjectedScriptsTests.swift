import Testing
import WebKit
@testable import Lumen

@MainActor
struct InjectedScriptsTests {
    @Test func registryListsScriptsInInstallOrder() {
        let ids = InjectedScripts.all(readingSignalConfig: .default).map(\.id)
        #expect(ids == [.insetStart, .insetEnd, .fingerprinting, .trackerScan, .readingSignal, .annotationCapture])
    }

    @Test func registryKeepsTodaysTimingAndFrames() {
        let scripts = InjectedScripts.all(readingSignalConfig: .default)

        #expect(
            scripts.map(\.injectionTime) == [
                .atDocumentStart, .atDocumentEnd, .atDocumentStart, .atDocumentEnd, .atDocumentEnd, .atDocumentEnd
            ])

        #expect(scripts.map(\.isMainFrameOnly) == [true, true, false, false, true, true])
    }

    @Test func registryUsesExistingSources() {
        let scripts = InjectedScripts.all(readingSignalConfig: .default)
        #expect(scripts[0].source == BrowserInsetScript.atDocumentStart)
        #expect(scripts[1].source == BrowserInsetScript.atDocumentEnd)
        #expect(scripts[2].source == FingerprintingScript.source)
        #expect(scripts[3].source == TrackerScanScript.source)
        #expect(scripts[4].source == ReadingSignalScript.makeScript(config: .default))
        #expect(scripts[5].source == AnnotationScript.captureJS)
    }

    @Test func registryRunsEveryScriptButFingerprintingInLumenWorld() {
        let worlds = InjectedScripts.all(readingSignalConfig: .default).map(\.world)
        #expect(worlds == [.lumen, .lumen, .page, .lumen, .lumen, .lumen])
    }

    @Test(arguments: InjectedScriptID.allCases)
    func everyHandlerAScriptPostsToIsRegisteredInThatScriptsWorld(id: InjectedScriptID) throws {
        let script = try #require(InjectedScripts.all(readingSignalConfig: .default).first { $0.id == id })
        #expect(try handlerWorlds(postedToBy: script.source).allSatisfy { $0 == script.world })
    }

    @Test func highlightRedrawPostsOnlyToHandlersInTheHighlightWorld() throws {
        let worlds = try handlerWorlds(postedToBy: AnnotationScript.applyFunctionBody)
        #expect(!worlds.isEmpty)
        #expect(worlds.allSatisfy { $0 == AnnotationScript.world })
    }

    @Test func lumenWorldIsOneNamedWorld() {
        #expect(InjectedScriptWorld.lumen.contentWorld.name == "lumen")
        #expect(InjectedScriptWorld.lumen.contentWorld === InjectedScriptWorld.lumen.contentWorld)
    }

    @Test func disabledScriptIsLeftOutAndOthersKeepOrder() {
        let ids = InjectedScripts.enabled(readingSignalConfig: .default, disabled: [.fingerprinting, .readingSignal])
            .map(\.id)
        #expect(ids == [.insetStart, .insetEnd, .trackerScan, .annotationCapture])
    }

    @Test func launchValueMapsNamesToScripts() {
        #expect(
            InjectedScripts.disabledIDs(fromLaunchValue: "inset-end,fingerprinting") == [.insetEnd, .fingerprinting])
    }

    @Test func launchValueToleratesSpacesAndEmptyEntries() {
        #expect(
            InjectedScripts.disabledIDs(fromLaunchValue: " inset-end , fingerprinting, ") == [
                .insetEnd, .fingerprinting
            ])
    }

    @Test func launchValueIgnoresUnknownNames() {
        #expect(InjectedScripts.disabledIDs(fromLaunchValue: "fingerprint,tracker-scan") == [.trackerScan])
    }

    @Test func missingLaunchValueDisablesNothing() {
        #expect(InjectedScripts.disabledIDs(fromLaunchValue: nil).isEmpty)
    }

    @Test func fingerprintingSourceKeepsReportingHooks() {
        let source = FingerprintingScript.source
        #expect(source.contains("fingerprintObserver.postMessage"))
        #expect(source.contains("HTMLCanvasElement.prototype.toDataURL"))
        #expect(source.contains("CanvasRenderingContext2D.prototype.getImageData"))
        #expect(source.contains("WebGLRenderingContext.prototype.getParameter"))
        #expect(source.contains("AudioContext.prototype.createOscillator"))
    }

    @Test func configurationInstallsRegistryScriptsInOrder() {
        let configuration = BrowserEngine.makeConfiguration(policy: PrivacyPolicy())
        let installed = configuration.userContentController.userScripts.map(\.source)

        let expected = InjectedScripts.enabled(
            readingSignalConfig: .default, disabled: InjectedScripts.disabledAtLaunch
        ).map(\.source)

        #expect(installed == expected)
    }

    private func handlerWorlds(postedToBy source: String) throws -> [InjectedScriptWorld?] {
        let postMessageCall = try Regex(#"messageHandlers\.(\w+)\.postMessage"#, as: (Substring, Substring).self)

        return source.matches(of: postMessageCall).map {
            ScriptMessageHandlerID(rawValue: String($0.output.1))?.world
        }
    }
}
