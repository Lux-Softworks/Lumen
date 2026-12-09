import SwiftUI
import UIKit

struct FrontFolderShape: Shape {
    var tabWidth: CGFloat
    var tabHeight: CGFloat
    var cornerRadius: CGFloat
    var filletRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let baseCornerRadius = cornerRadius

        let tabCornerRadius = min(cornerRadius, tabHeight / 2)
        let tabFilletRadius = min(filletRadius, tabHeight / 2)

        path.move(to: CGPoint(x: 0, y: height - baseCornerRadius))
        path.addLine(to: CGPoint(x: 0, y: tabCornerRadius))
        path.addQuadCurve(to: CGPoint(x: tabCornerRadius, y: 0), control: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: tabWidth - tabCornerRadius - tabFilletRadius, y: 0))

        path.addQuadCurve(
            to: CGPoint(x: tabWidth - tabFilletRadius, y: tabCornerRadius),
            control: CGPoint(x: tabWidth - tabFilletRadius, y: 0))

        path.addLine(to: CGPoint(x: tabWidth - tabFilletRadius, y: tabHeight - tabFilletRadius))

        path.addQuadCurve(
            to: CGPoint(x: tabWidth, y: tabHeight), control: CGPoint(x: tabWidth - tabFilletRadius, y: tabHeight)
        )

        path.addLine(to: CGPoint(x: width - baseCornerRadius, y: tabHeight))

        path.addQuadCurve(
            to: CGPoint(x: width, y: tabHeight + baseCornerRadius), control: CGPoint(x: width, y: tabHeight))

        path.addLine(to: CGPoint(x: width, y: height - baseCornerRadius))
        path.addQuadCurve(to: CGPoint(x: width - baseCornerRadius, y: height), control: CGPoint(x: width, y: height))
        path.addLine(to: CGPoint(x: baseCornerRadius, y: height))
        path.addQuadCurve(to: CGPoint(x: 0, y: height - baseCornerRadius), control: CGPoint(x: 0, y: height))
        path.closeSubpath()

        return path
    }
}

struct BackFolderShape: Shape {
    var tabWidth: CGFloat
    var tabHeight: CGFloat
    var cornerRadius: CGFloat
    var filletRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let baseCornerRadius = cornerRadius

        let tabCornerRadius = min(cornerRadius, tabHeight / 2)
        let tabFilletRadius = min(filletRadius, tabHeight / 2)

        path.move(to: CGPoint(x: baseCornerRadius, y: tabHeight))
        path.addLine(to: CGPoint(x: width - tabWidth, y: tabHeight))

        path.addQuadCurve(
            to: CGPoint(x: width - tabWidth + tabFilletRadius, y: tabHeight - tabFilletRadius),
            control: CGPoint(x: width - tabWidth + tabFilletRadius, y: tabHeight))

        path.addLine(to: CGPoint(x: width - tabWidth + tabFilletRadius, y: tabCornerRadius))

        path.addQuadCurve(
            to: CGPoint(x: width - tabWidth + tabFilletRadius + tabCornerRadius, y: 0),
            control: CGPoint(x: width - tabWidth + tabFilletRadius, y: 0))

        path.addLine(to: CGPoint(x: width - tabCornerRadius, y: 0))
        path.addQuadCurve(to: CGPoint(x: width, y: tabCornerRadius), control: CGPoint(x: width, y: 0))
        path.addLine(to: CGPoint(x: width, y: height - baseCornerRadius))
        path.addQuadCurve(to: CGPoint(x: width - baseCornerRadius, y: height), control: CGPoint(x: width, y: height))
        path.addLine(to: CGPoint(x: baseCornerRadius, y: height))
        path.addQuadCurve(to: CGPoint(x: 0, y: height - baseCornerRadius), control: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: 0, y: tabHeight + baseCornerRadius))
        path.addQuadCurve(to: CGPoint(x: baseCornerRadius, y: tabHeight), control: CGPoint(x: 0, y: tabHeight))
        path.closeSubpath()

        return path
    }
}

struct FolderItemButton: View {
    var topic: Topic
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.palette) private var palette

    let cornerRadius: CGFloat = 13
    let filletRadius: CGFloat = 18
    let frontTabWidth: CGFloat = 55
    let backTabWidth: CGFloat = 75
    let tabHeight: CGFloat = 13

    private var topicColor: Color {
        if let colorStr = topic.color, let uiColor = UIColor.fromAnyString(colorStr) {
            return Color(uiColor)
        }

        if let uiColor = UIColor.fromAnyString(TopicColorPalette.hex(for: topic.name)) {
            return Color(uiColor)
        }

        return palette.accent
    }

    private var rearFlapColor: Color {
        colorScheme == .dark
            ? Color(.sRGB, red: 1.0, green: 0.96, blue: 0.88, opacity: 1.0)
            : Color(.sRGB, red: 0.11, green: 0.11, blue: 0.13, opacity: 1.0)
    }

    private var rearFlapStrokeColor: Color {
        colorScheme == .dark
            ? Color.black.opacity(0.12)
            : Color.white.opacity(0.07)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                BackFolderShape(
                    tabWidth: backTabWidth, tabHeight: tabHeight, cornerRadius: cornerRadius,
                    filletRadius: filletRadius
                )
                .fill(rearFlapColor)

                BackFolderShape(
                    tabWidth: backTabWidth, tabHeight: tabHeight, cornerRadius: cornerRadius,
                    filletRadius: filletRadius
                )
                .stroke(rearFlapStrokeColor, lineWidth: 0.5)
            }
            .frame(height: 65)

            ZStack {
                FrontFolderShape(
                    tabWidth: frontTabWidth, tabHeight: tabHeight, cornerRadius: cornerRadius,
                    filletRadius: filletRadius
                )
                .fill(topicColor)
                .blur(radius: 18)
                .opacity(0.28)
                .blendMode(colorScheme == .dark ? .plusLighter : .normal)

                Rectangle()
                    .fill(.ultraThinMaterial)
                    .clipShape(
                        FrontFolderShape(
                            tabWidth: frontTabWidth, tabHeight: tabHeight,
                            cornerRadius: cornerRadius, filletRadius: filletRadius))

                FrontFolderShape(
                    tabWidth: frontTabWidth, tabHeight: tabHeight, cornerRadius: cornerRadius,
                    filletRadius: filletRadius
                )
                .fill(
                    LinearGradient(
                        colors: [
                            topicColor.opacity(0.38),
                            topicColor.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

                FrontFolderShape(
                    tabWidth: frontTabWidth, tabHeight: tabHeight, cornerRadius: cornerRadius,
                    filletRadius: filletRadius
                )
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.55),
                            topicColor.opacity(0.3),
                            Color.white.opacity(0.1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
            }
            .frame(height: 60)
        }
        .frame(maxWidth: .infinity)
    }
}

struct WebsitePageButton: View {
    var website: Website
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var domainLabelSize: CGFloat = 10
    @ScaledMetric(relativeTo: .body) private var statsLabelSize: CGFloat = 10
    @ScaledMetric(relativeTo: .body) private var monogramLabelSize: CGFloat = 11

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated

        return formatter
    }()

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.uiElement)
                    .shadow(color: palette.text.opacity(0.06), radius: 6, x: 0, y: 3)

                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(palette.text.opacity(0.06), lineWidth: 0.5)

                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: 6) {
                        faviconView
                            .frame(width: 20, height: 20)

                        Spacer(minLength: 4)

                        Text(website.domain)
                            .microText()
                            .foregroundStyle(palette.text.opacity(0.45))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }

                    Spacer(minLength: 0)

                    Text(statsLine)
                        .microText()
                        .foregroundStyle(palette.text.opacity(0.35))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(10)
            }
            .aspectRatio(3 / 4, contentMode: .fit)

            Text(website.displayName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.text)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var faviconView: some View {
        FaviconView(
            url: URL(string: "https://\(website.domain)"),
            size: 20,
            cornerRadius: 4
        )
    }

    private var monogram: some View {
        let letter = String(website.displayName.first ?? Character("?")).uppercased()

        return Text(letter)
            .font(.system(size: monogramLabelSize, weight: .bold))
            .foregroundStyle(palette.accent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.accent.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    private var statsLine: String {
        let pages = "\(website.pageCount) page\(website.pageCount == 1 ? "" : "s")"
        let when = Self.relativeFormatter.localizedString(for: website.lastVisit, relativeTo: Date())

        return "\(pages) · \(when)"
    }
}

@MainActor
struct KnowledgeFolderView: View {
    @Bindable var viewModel: KnowledgeMenuViewModel

    @State private var topicToDelete: Topic?
    @State private var websiteToDelete: Website?
    @State private var pageToDelete: PageContent?
    @State private var exportSheet: ExportSheetItem?
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct ExportSheetItem: Identifiable {
        let id = UUID()
        let scope: ExportCoordinator.Request.Scope
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack {
                topicSelectionGrid
                    .frame(width: width)
                    .offset(x: offsetFor(index: 0, width: width))
                    .opacity(opacityFor(index: 0))
                    .allowsHitTesting(levelIndex == 0)

                topicKnowledgeView
                    .frame(width: width)
                    .offset(x: offsetFor(index: 1, width: width))
                    .opacity(opacityFor(index: 1))
                    .allowsHitTesting(levelIndex == 1)

                pagesView
                    .frame(width: width)
                    .offset(x: offsetFor(index: 2, width: width))
                    .opacity(opacityFor(index: 2))
                    .allowsHitTesting(levelIndex == 2)

                detailView
                    .frame(width: width)
                    .offset(x: offsetFor(index: 3, width: width))
                    .opacity(opacityFor(index: 3))
                    .allowsHitTesting(levelIndex == 3)
            }
            .animation(.smooth(duration: 0.3), value: viewModel.navigationPath)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dynamicTypeSize(.xSmall ... .accessibility2)
        .sheet(item: $exportSheet) { item in
            ExportView(
                initialScope: initialScope(for: item.scope),
                fixedCoordinatorScope: item.scope,
                onDismiss: { exportSheet = nil }
            )
            .environment(\.palette, palette)
        }
        .alert(
            "Delete \"\(topicToDelete?.name ?? "Folder")\"?",
            isPresented: Binding(
                get: { topicToDelete != nil },
                set: { if !$0 { topicToDelete = nil } }
            ),
            presenting: topicToDelete
        ) { topic in
            Button("Delete", role: .destructive) {
                Task { await viewModel.deleteTopic(topic) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("All websites and saved pages inside this folder will be permanently deleted.")
        }
        .alert(
            "Delete \"\(websiteToDelete?.displayName ?? "Website")\"?",
            isPresented: Binding(
                get: { websiteToDelete != nil },
                set: { if !$0 { websiteToDelete = nil } }
            ),
            presenting: websiteToDelete
        ) { website in
            Button("Delete", role: .destructive) {
                Task { await viewModel.deleteWebsite(website) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This website and all its saved pages will be permanently deleted.")
        }
        .alert(
            "Delete \"\(pageToDelete?.displayTitle ?? "Page")\"?",
            isPresented: Binding(
                get: { pageToDelete != nil },
                set: { if !$0 { pageToDelete = nil } }
            ),
            presenting: pageToDelete
        ) { page in
            Button("Delete", role: .destructive) {
                Task { await viewModel.deletePage(page) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This saved page will be permanently deleted.")
        }
    }

    private func initialScope(for scope: ExportCoordinator.Request.Scope) -> ExportView.Scope {
        switch scope {
        case .wholeBase: return .wholeBase
        case .topic: return .topic
        case .site: return .site
        case .page: return .page
        case .dateRange: return .dateRange
        }
    }

    private func offsetFor(index: Int, width: CGFloat) -> CGFloat {
        if index == levelIndex { return 0 }
        if index < levelIndex { return -width * 0.25 }

        return width
    }

    private func opacityFor(index: Int) -> Double {
        index == levelIndex ? 1.0 : 0.0
    }

    private var levelIndex: Int {
        switch viewModel.currentLevel {
        case .topics: return 0
        case .websites: return 1
        case .pages: return 2
        case .detail: return 3
        }
    }

    @ViewBuilder
    private var detailView: some View {
        if let page = viewModel.selectedPage {
            PageDetailView(page: page, onBack: { viewModel.navigateBack() })
                .id(page.id)
        }
    }

    private var topicSelectionGrid: some View {
        ZStack {
            if viewModel.topics.isEmpty {
                VStack(spacing: 16) {
                    Text("No topics yet")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(palette.text.opacity(0.35))

                    if seedKnowledge {
                        Button {
                            Task { await viewModel.seedData() }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.square.fill.on.square.fill")
                                Text("Seed test data")
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(palette.accent.opacity(0.1))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 24),
                                GridItem(.flexible(), spacing: 24),
                                GridItem(.flexible(), spacing: 24)
                            ],
                            spacing: 32
                        ) {
                            ForEach(Array(viewModel.topics.enumerated()), id: \.element.id) { index, topic in
                                Button {
                                    Task { await viewModel.selectTopic(topic) }
                                } label: {
                                    VStack(alignment: .center) {
                                        FolderItemButton(topic: topic)

                                        Text(topic.name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(palette.text)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .modifier(StaggerFadeModifier(delay: Double(index) * 0.04))
                                .contextMenu {
                                    if !topic.isUncategorized {
                                        Button {
                                            exportSheet = ExportSheetItem(scope: .topic(id: topic.id))
                                        } label: {
                                            Label("Export", systemImage: "square.and.arrow.up")
                                        }
                                    }

                                    Button(role: .destructive) {
                                        topicToDelete = topic
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 32)
                    }
                }
            }
        }
    }

    private var topicKnowledgeView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    viewModel.navigateBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(palette.accent)
                        .frame(width: 40, height: 40)
                        .background(palette.accent.opacity(0.1))
                        .cornerRadius(20)
                        .padding(2)
                        .contentShape(Rectangle())
                        .padding(-2)
                }
                Text(viewModel.selectedTopic?.name ?? "")
                    .font(.body.weight(.bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 20),
                        GridItem(.flexible(), spacing: 20),
                        GridItem(.flexible(), spacing: 20)
                    ], spacing: 24
                ) {
                    ForEach(viewModel.websites.indices, id: \.self) { index in
                        let website = viewModel.websites[index]
                        Button {
                            Task { await viewModel.selectWebsite(website) }
                        } label: {
                            WebsitePageButton(website: website)
                        }
                        .buttonStyle(.plain)
                        .modifier(StaggerFadeModifier(delay: Double(index) * 0.05))
                        .contextMenu {
                            Button {
                                exportSheet = ExportSheetItem(scope: .site(id: website.id))
                            } label: {
                                Label("Export", systemImage: "square.and.arrow.up")
                            }

                            let destinations = KnowledgeMenuViewModel.moveDestinations(
                                for: website, among: viewModel.topics)
                            if !destinations.isEmpty {
                                Menu {
                                    ForEach(destinations) { topic in
                                        Button(topic.name) {
                                            Task { await viewModel.moveWebsite(website, to: topic) }
                                        }
                                    }
                                } label: {
                                    Label("Move to…", systemImage: "folder")
                                }
                            }

                            Button(role: .destructive) {
                                websiteToDelete = website
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
    }

    @ViewBuilder
    private var pagesView: some View {
        if let websiteVM = viewModel.websiteViewModel {
            KnowledgeWebsiteView(
                viewModel: websiteVM,
                onBack: { viewModel.navigateBack() },
                onSelectPage: { page in viewModel.selectPage(page) },
                onExportPage: { page in
                    exportSheet = ExportSheetItem(scope: .page(id: page.id))
                },
                onDeletePage: { page in pageToDelete = page }
            )
        }
    }
}

private struct StaggerFadeModifier: ViewModifier {
    let delay: Double
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)
            .blur(radius: appeared ? 0 : 2)
            .onAppear {
                if reduceMotion {
                    appeared = true
                } else {
                    withAnimation(.easeOut(duration: 0.35).delay(delay)) {
                        appeared = true
                    }
                }
            }
    }
}

private struct PageDetailView: View {
    let page: PageContent
    var onBack: () -> Void

    @State private var annotations: [Annotation] = []
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var deleteIconSize: CGFloat = 10

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(palette.accent)
                        .frame(width: 40, height: 40)
                        .background(palette.accent.opacity(0.1))
                        .cornerRadius(20)
                        .padding(2)
                        .contentShape(Rectangle())
                        .padding(-2)
                }
                Text(page.title ?? page.domain)
                    .font(.body.weight(.bold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    if let summary = page.summary, !summary.isEmpty {
                        Text((try? AttributedString(markdown: summary)) ?? AttributedString(summary))
                            .font(.subheadline.weight(.regular))
                            .foregroundStyle(palette.text.opacity(0.5))
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                    }

                    if let meta = pageMetaLine {
                        Text(meta)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.text.opacity(0.25))
                            .padding(.horizontal, 16)
                            .padding(.bottom, 20)
                    }

                    if !annotations.isEmpty {
                        highlightsSection
                            .padding(.bottom, 20)
                            .transition(.opacity)
                    }

                    Rectangle()
                        .fill(palette.text.opacity(0.06))
                        .frame(height: 0.5)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)

                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(Array(contentParagraphs.enumerated()), id: \.offset) { _, para in
                            Text(para)
                                .font(.subheadline)
                                .foregroundStyle(palette.text.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                                .lineSpacing(5)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 32)
                .animation(.smooth(duration: 0.25), value: annotations.isEmpty)
            }
            .dynamicTypeSize(.xSmall ... .accessibility5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await loadAnnotations() }
    }

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Highlights")
                .displayLabel()
                .foregroundStyle(palette.text.opacity(0.35))
                .padding(.horizontal, 16)

            VStack(spacing: 6) {
                ForEach(annotations) { annotation in
                    annotationRow(annotation)
                        .padding(.horizontal, 16)
                }
            }
        }
    }

    private func annotationRow(_ annotation: Annotation) -> some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Color(red: 1.0, green: 0.84, blue: 0.4))
                .frame(width: 3)

            Text(annotation.text)
                .font(.footnote)
                .foregroundStyle(palette.text.opacity(0.75))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                Task { await delete(annotation) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: deleteIconSize, weight: .semibold))
                    .foregroundStyle(palette.text.opacity(0.3))
                    .frame(width: 22, height: 22)
                    .padding(11)
                    .contentShape(Rectangle())
                    .padding(-11)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.text.opacity(0.025))
        )
    }

    private func loadAnnotations() async {
        let loaded = (try? await KnowledgeStorage.shared.fetchAnnotations(normalizedURL: page.normalizedURL)) ?? []
        await MainActor.run { annotations = loaded }
    }

    private func delete(_ annotation: Annotation) async {
        try? await KnowledgeStorage.shared.deleteAnnotation(id: annotation.id)
        let refreshed = (try? await KnowledgeStorage.shared.fetchAnnotations(normalizedURL: page.normalizedURL)) ?? []
        await MainActor.run {
            withAnimation(.smooth(duration: 0.25)) { annotations = refreshed }
        }
    }

    private var contentParagraphs: [String] {
        page.content
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private var pageMetaLine: String? {
        var parts: [String] = []
        parts.append(page.domain)

        if let time = page.readingTime, time > 0 {
            parts.append("\(ReadingDuration.label(seconds: time)) reading")
        }

        if let depth = page.scrollDepth, depth > 0 {
            parts.append("\(Int(depth * 100))% read")
        }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

#Preview {
    @Previewable @State var vm = KnowledgeMenuViewModel()
    KnowledgeFolderView(viewModel: vm)
}
