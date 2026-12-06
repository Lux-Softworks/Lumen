import Foundation

nonisolated enum DockChannel: CaseIterable, Hashable, Sendable {
    case sheetVisibleHeight, sheetCornerRadius, dockOffset, dockAlpha, backdropAlpha
    case pillProgress, pillWidthProgress, magGlassOpacity
    case leadingSlotWidth, leadingSlotPadding, leadingContentInset, trailingContentInset
    case siteGroupAlpha, gearAlpha, folderAlpha, reloadAlpha, incognitoToggleAlpha
    case clearAlpha, fieldTrailingReserve
    case suggestionsAlpha, settingsAlpha, knowledgeAlpha
    case coverVisibleHeight, coverDarkness

    static let coverChannels: Set<DockChannel> = [.coverVisibleHeight, .coverDarkness]
}

nonisolated struct DockFrame: Equatable, Sendable {
    private var values: [DockChannel: Double]

    init(_ values: [DockChannel: Double]) {
        self.values = values
    }

    subscript(channel: DockChannel) -> Double {
        get { values[channel] ?? 0 }
        set { values[channel] = newValue }
    }

    func offsetting(_ deltas: [DockChannel: Double]) -> DockFrame {
        var frame = self
        
        for (channel, delta) in deltas {
            frame[channel] += delta
        }
        
        return frame
    }

    static func == (lhs: DockFrame, rhs: DockFrame) -> Bool {
        DockChannel.allCases.allSatisfy { lhs[$0] == rhs[$0] }
    }
}
