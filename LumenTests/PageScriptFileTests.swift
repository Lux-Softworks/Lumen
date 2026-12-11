import Foundation
import JavaScriptCore
import Testing
@testable import Lumen

@MainActor
struct PageScriptFileTests {
    @Test(arguments: [
        "fingerprinting", "tracker-scan", "inset-start", "inset-end", "reading-signal", "annotation-helpers",
        "annotation-capture", "theme-color", "fingerprint-neutralize", "annotation-apply"
    ])
    func bundleShipsPageScript(name: String) {
        #expect(Bundle.main.url(forResource: name, withExtension: "js") != nil)
    }

    @Test(arguments: InjectedScriptID.allCases)
    func everyRegistryScriptParses(id: InjectedScriptID) throws {
        let script = try #require(InjectedScripts.all(readingSignalConfig: .default).first { $0.id == id })
        let context = try #require(JSContext())
        context.setObject(script.source, forKeyedSubscript: "pageScriptSource" as NSString)
        context.evaluateScript("new Function(pageScriptSource)")
        #expect(context.exception == nil)
    }

    @Test func trackerScanFileNamesItsHandler() {
        #expect(TrackerScanScript.source.contains("messageHandlers.\(TrackerScanScript.handlerName).postMessage"))
    }

    @Test func insetStartFileStartsDockInsetAtZero() {
        #expect(BrowserInsetScript.atDocumentStart.contains("--lumen-safe-bottom: 0px;"))
    }

    @Test func readingSignalSourceCarriesConfigValues() {
        let config = ReadingSignalConfig(dwellThresholdSeconds: 20, scrollDepthThreshold: 0.5, pollIntervalMs: 1000)
        let source = ReadingSignalScript.makeScript(config: config)
        #expect(source.hasPrefix("window.__lumenConfig = window.__lumenConfig || {};"))
        #expect(source.contains(#""dwellThresholdSeconds":20"#))
        #expect(source.contains(#""scrollDepthThreshold":0.5"#))
        #expect(source.contains(#""pollIntervalMs":1000"#))
    }

    @Test func captureScriptDefinesHelpersBeforeCapture() {
        #expect(AnnotationScript.captureJS.hasPrefix(AnnotationScript.helpers))
        #expect(AnnotationScript.captureJS.contains("window.__lumenCaptureHighlight = function"))
    }

    @Test(arguments: ["theme-color", "fingerprint-neutralize"])
    func onDemandScriptParsesAsFunctionBody(name: String) throws {
        let context = try #require(JSContext())
        context.setObject(PageScriptFile.source(named: name), forKeyedSubscript: "functionBody" as NSString)
        context.evaluateScript("new Function(functionBody)")
        #expect(context.exception == nil)
    }

    @Test func applyFunctionBodyStartsWithHelpers() {
        #expect(AnnotationScript.applyFunctionBody.hasPrefix(AnnotationScript.helpers))
    }

    @Test func applyFunctionBodyWithNoItemsOnlyClearsOldHighlights() throws {
        let context = try #require(JSContext())
        context.setObject(AnnotationScript.applyFunctionBody, forKeyedSubscript: "functionBody" as NSString)

        context.evaluateScript(
            """
            var selectors = [];
            var document = {
                querySelectorAll: function (selector) { selectors.push(selector); return []; },
                createTreeWalker: function () { throw new Error('searched the page'); }
            };
            new Function('items', functionBody)([]);
            """
        )

        #expect(context.exception == nil)
        #expect(context.evaluateScript("selectors.join(',')").toString() == "mark[data-lumen-annot]")
    }

    @Test func applyFunctionBodyReadsItemsUnderTheArgumentNameSwiftPasses() throws {
        let context = try #require(JSContext())
        context.setObject(AnnotationScript.applyFunctionBody, forKeyedSubscript: "functionBody" as NSString)
        context.setObject(AnnotationScript.applyItemsArgumentName, forKeyedSubscript: "argumentName" as NSString)

        context.evaluateScript(
            """
            var NodeFilter = { SHOW_TEXT: 4 };
            var document = {
                querySelectorAll: function () { return []; },
                createTreeWalker: function () { throw new Error('searched the page'); }
            };
            new Function(argumentName, functionBody)([{ id: 'a', text: 'saved words', prefix: '', suffix: '' }]);
            """
        )

        #expect(context.exception?.toString().contains("searched the page") == true)
    }
}
