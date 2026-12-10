import Foundation

enum PageScriptFile {
    static func source(named name: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
            let source = try? String(contentsOf: url, encoding: .utf8)
        else {
            fatalError("Missing page script \(name).js")
        }

        return source
    }
}
