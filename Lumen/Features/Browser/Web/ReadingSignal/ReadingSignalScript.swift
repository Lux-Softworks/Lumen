import Foundation

enum ReadingSignalScript {
    static func makeScript(config: ReadingSignalConfig = .default) -> String {
        configLine(for: config) + "\n" + PageScriptFile.source(named: "reading-signal")
    }

    private static func configLine(for config: ReadingSignalConfig) -> String {
        let values = PageValues(
            dwellThresholdSeconds: config.dwellThresholdSeconds,
            scrollDepthThreshold: config.scrollDepthThreshold,
            pollIntervalMs: config.pollIntervalMs
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let json = (try? encoder.encode(values)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"

        return "window.__lumenConfig = window.__lumenConfig || {};\nwindow.__lumenConfig.readingSignal = \(json);"
    }

    nonisolated private struct PageValues: Encodable {
        let dwellThresholdSeconds: Int
        let scrollDepthThreshold: Double
        let pollIntervalMs: Int
    }
}
