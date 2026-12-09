actor KnowledgeClassifier {
    static func summarize(content: String? = nil, title: String? = nil) async -> String {
        guard let content = content, !content.isEmpty else { return "" }

        do {
            return try await LocalKnowledgeProvider.shared.summarizeWithLLM(content: content, title: title)
        } catch {
            return ""
        }
    }

    static func summarizeWebsite(content: String? = nil, title: String? = nil) async -> String {
        guard let content = content, !content.isEmpty else { return "" }

        do {
            return try await LocalKnowledgeProvider.shared.summarizeWebsiteWithLLM(content: content, title: title)
        } catch {
            return ""
        }
    }

    static func synthesizeWebsiteReading(summaries: [String]) async -> String {
        do {
            return try await LocalKnowledgeProvider.shared.synthesizeWebsiteReadingWithLLM(summaries: summaries)
        } catch {
            return ""
        }
    }

    static func pickTopic(summary: String, candidates: [String]) async -> String? {
        await LocalKnowledgeProvider.shared.pickTopic(summary: summary, candidates: candidates)
    }
}
