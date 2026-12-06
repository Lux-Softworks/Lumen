import SwiftUI
import UIKit

struct DockSuggestionsList: View {
    let model: DockHostedModel
    let callbacks: DockCallbacks

    @ObservedObject private var historyStore = HistoryStore.shared
    @ObservedObject private var searchHistoryStore = SearchHistoryStore.shared
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1.0
    @State private var keyboardHeight: CGFloat = 0

    private var rowFaviconSize: CGFloat { scaled(21, max: 24) }
    private var urlFontSize: CGFloat { scaled(20, max: 24) }
    private var historyIconSize: CGFloat { DockScaledSize.historyIcon.value { $0 * textScale } }

    private func scaled(_ base: CGFloat, max: CGFloat) -> CGFloat {
        min(base * textScale, max)
    }

    var body: some View {
        Group {
            if model.isActive[.suggestions, default: false] {
                suggestionsList
            } else {
                EmptyView()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
        ) { notification in
            handleKeyboardWillShow(notification)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
        ) { notification in
            handleKeyboardWillHide(notification)
        }
    }

    private var activeRowBinding: Binding<String?> {
        Binding(
            get: { model.activeRowId },
            set: { model.activeRowId = $0 }
        )
    }

    private var suggestionsList: some View {
        let trimmed = model.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasInput = !trimmed.isEmpty

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                if hasInput {
                    Color.clear
                        .frame(height: 52)
                        .id(DockHostedModel.typedRowId)
                    ForEach(model.searchSuggestions) { suggestion in
                        SearchSuggestionRow(
                            suggestion: suggestion,
                            query: trimmed,
                            onTap: { callbacks.onSuggestionTap(suggestion.text) }
                        )
                        .frame(height: 52)
                        .id(suggestion.id)
                    }
                } else {
                    ForEach(searchHistoryStore.entries.prefix(3)) { entry in
                        historyRow(
                            title: entry.query,
                            leading: Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: historyIconSize, weight: .medium))
                                .foregroundStyle(palette.text.opacity(0.6)),
                            onTap: { callbacks.onSuggestionTap(entry.query) }
                        )
                    }
                    ForEach(historyStore.entries.prefix(4)) { entry in
                        historyRow(
                            title: entry.title.isEmpty ? entry.url : entry.title,
                            leading: FaviconView(url: URL(string: entry.url), size: rowFaviconSize, cornerRadius: 4),
                            onTap: { callbacks.onHistoryTap(entry.url) }
                        )
                    }
                }
            }
            .scrollTargetLayout()
            .frame(minHeight: 10)
            .transaction { $0.animation = nil }
        }
        .scrollTargetBehavior(RowSnapBehavior(rowHeight: 52))
        .scrollPosition(id: activeRowBinding)
        .scrollDismissesKeyboard(.never)
        .onScrollPhaseChange { _, newPhase in
            model.caretActive = (newPhase == .idle)
        }
        .onChange(of: model.activeRowId) { oldId, newId in
            handleActiveRowChange(from: oldId, to: newId)
        }
        .padding(.top, model.suggestionsKeepSearchLayout ? 0 : 12)
        .scrollContentBackground(.hidden)
        .contentMargins(
            .bottom,
            (model.isFocused ? keyboardHeight + 60 : 0) + (hasInput ? 500 : 0),
            for: .scrollContent
        )
    }

    private func handleActiveRowChange(from oldId: String?, to newId: String?) {
        if oldId != nil && oldId != newId {
            Haptics.fire(.tap)
        }
        callbacks.onEditingSuggestionChange(newId != nil && newId != DockHostedModel.typedRowId)
        if let newId, newId != DockHostedModel.typedRowId,
            let suggestion = model.searchSuggestions.first(where: { $0.id == newId }) {
            withTransaction(Transaction(animation: nil)) {
                model.text = suggestion.text
            }
            callbacks.onTextChange(suggestion.text)
        }
    }

    private func handleKeyboardWillShow(_ notification: Notification) {
        guard let info = notification.userInfo,
            let frame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
        else { return }
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
            keyboardHeight = frame.height
        }
    }

    private func handleKeyboardWillHide(_ notification: Notification) {
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) {
            keyboardHeight = 0
        }
    }

    private func historyRow(
        title: String,
        leading: some View,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                leading
                    .frame(width: max(22, rowFaviconSize + 4))

                Text(title)
                    .font(.system(size: urlFontSize, weight: .bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct SearchSuggestionRow: View {
    let suggestion: SearchSuggestion
    let query: String
    let onTap: () -> Void
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var rowFontSize: CGFloat = 20
    @ScaledMetric(relativeTo: .body) private var rowIconSize: CGFloat = 20

    @State private var cachedAttr: AttributedString = AttributedString("")

    private var fontSize: CGFloat { min(rowFontSize, 24) }
    private var iconSize: CGFloat { min(rowIconSize, 24) }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: iconSize, weight: .medium))
                    .foregroundStyle(palette.text.opacity(0.6))
                    .frame(width: max(22, iconSize + 4))

                Text(cachedAttr)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear { recomputeAttr() }
        .onChange(of: query) { recomputeAttr() }
        .onChange(of: suggestion.text) { recomputeAttr() }
    }

    private func recomputeAttr() {
        var result = AttributedString(suggestion.text)
        if !query.isEmpty {
            var searchRange = suggestion.text.startIndex..<suggestion.text.endIndex
            while let range = suggestion.text.range(of: query, options: .caseInsensitive, range: searchRange) {
                if let attrRange = Range(range, in: result) {
                    result[attrRange].foregroundColor = palette.accent
                }
                searchRange = range.upperBound..<suggestion.text.endIndex
            }
        }
        cachedAttr = result
    }
}

private struct RowSnapBehavior: ScrollTargetBehavior {
    let rowHeight: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let projectedY = target.rect.minY
        let snappedY = (projectedY / rowHeight).rounded() * rowHeight

        let maxY = max(0, context.contentSize.height - context.containerSize.height)
        let maxSnap = (maxY / rowHeight).rounded(.down) * rowHeight
        target.rect.origin.y = max(0, min(snappedY, maxSnap))
    }
}
