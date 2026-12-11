import Foundation
import WebKit

enum InjectedScriptID: String, CaseIterable, Sendable {
    case insetStart = "inset-start"
    case insetEnd = "inset-end"
    case fingerprinting = "fingerprinting"
    case trackerScan = "tracker-scan"
    case readingSignal = "reading-signal"
    case annotationCapture = "annotation-capture"
}

struct InjectedScript: Sendable {
    let id: InjectedScriptID
    let source: String
    let injectionTime: WKUserScriptInjectionTime
    let isMainFrameOnly: Bool
    let world: InjectedScriptWorld

    func makeUserScript() -> WKUserScript {
        WKUserScript(
            source: source,
            injectionTime: injectionTime,
            forMainFrameOnly: isMainFrameOnly,
            in: world.contentWorld
        )
    }
}

enum InjectedScripts {
    static let disabledScriptsLaunchKey = "LumenDisabledScripts"

    static func all(readingSignalConfig: ReadingSignalConfig) -> [InjectedScript] {
        [
            InjectedScript(
                id: .insetStart,
                source: BrowserInsetScript.atDocumentStart,
                injectionTime: .atDocumentStart,
                isMainFrameOnly: true,
                world: .lumen
            ),
            InjectedScript(
                id: .insetEnd,
                source: BrowserInsetScript.atDocumentEnd,
                injectionTime: .atDocumentEnd,
                isMainFrameOnly: true,
                world: .lumen
            ),
            InjectedScript(
                id: .fingerprinting,
                source: FingerprintingScript.source,
                injectionTime: .atDocumentStart,
                isMainFrameOnly: false,
                world: .page
            ),
            InjectedScript(
                id: .trackerScan,
                source: TrackerScanScript.source,
                injectionTime: .atDocumentEnd,
                isMainFrameOnly: false,
                world: .lumen
            ),
            InjectedScript(
                id: .readingSignal,
                source: ReadingSignalScript.makeScript(config: readingSignalConfig),
                injectionTime: .atDocumentEnd,
                isMainFrameOnly: true,
                world: .lumen
            ),
            InjectedScript(
                id: .annotationCapture,
                source: AnnotationScript.captureJS,
                injectionTime: .atDocumentEnd,
                isMainFrameOnly: true,
                world: AnnotationScript.world
            )
        ]
    }

    static func enabled(readingSignalConfig: ReadingSignalConfig, disabled: Set<InjectedScriptID>) -> [InjectedScript] {
        all(readingSignalConfig: readingSignalConfig).filter { !disabled.contains($0.id) }
    }

    static func disabledIDs(fromLaunchValue value: String?) -> Set<InjectedScriptID> {
        guard let value else { return [] }

        let names = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }

        return Set(names.compactMap(InjectedScriptID.init(rawValue:)))
    }

    static var disabledAtLaunch: Set<InjectedScriptID> {
        #if DEBUG
        disabledIDs(fromLaunchValue: UserDefaults.standard.string(forKey: disabledScriptsLaunchKey))
        #else
        []
        #endif
    }
}
