import CoreGraphics
import Foundation

nonisolated enum DockProperty: CaseIterable, Hashable, Sendable {
    case backdropAlpha, sheetY, sheetCornerRadius, surfaceMaskAlpha
    case pillWidth, pillMaskAlpha, leadingRiderX, trailingRiderX
    case searchTextX, searchTextEncroachment, searchRowAlpha, magGlassAlpha, collapsedControlsAlpha
    case leadingSlotWidth, leadingSlotPadding, leadingContentInset, trailingContentInset
    case siteGroupAlpha, gearAlpha, folderAlpha, reloadAlpha, incognitoToggleAlpha, clearAlpha
    case suggestionsAlpha, settingsAlpha, knowledgeAlpha, coverY, coverDarkness
}

nonisolated struct DockAppearance: Equatable, Sendable {
    private static let backdropMaximumAlpha = 0.35
    private static let controlsFadeStart: CGFloat = 0.25
    private static let suggestionsRevealRate = 2.0

    private let values: [DockProperty: Double]

    subscript(property: DockProperty) -> Double {
        values[property] ?? 0
    }

    static func make(frame: DockFrame, geometry: DockGeometry) -> DockAppearance {
        let dockAlpha = frame[.dockAlpha]
        let pillProgress = CGFloat(frame[.pillProgress])
        let pillWidthProgress = CGFloat(frame[.pillWidthProgress])
        let rowWidth = CGFloat(geometry.rowWidth)
        let edgeInset = PillState.edgeInset(progress: pillWidthProgress, openWidth: rowWidth)

        let searchTextX = PillState.searchTextOffset(
            progress: pillWidthProgress,
            openWidth: rowWidth,
            glassLeadingInset: PillState.closedWidth / 2 - CGFloat(geometry.magGlassSize) / 2,
            restingInset: CGFloat(
                frame[.leadingContentInset] + frame[.leadingSlotWidth] + frame[.leadingSlotPadding]
            )
        )

        let searchRowRamp = PillState.rampOpacity(
            progress: pillWidthProgress,
            from: PillState.searchRowStartProgress,
            to: PillState.searchRowSettledProgress
        )

        let magGlassRamp = PillState.rampOpacity(
            progress: pillWidthProgress, from: PillState.glassFadedOutProgress, to: 0)

        let controlsRamp = PillState.rampOpacity(progress: pillProgress, from: controlsFadeStart, to: 0)
        let stripReveal = 1 - DockScrollHide(visibleHeight: frame[.sheetVisibleHeight]).amount

        let encroachment = DockTopRowLayout.fadeEncroachment(
            frame: frame,
            geometry: geometry,
            edgeInset: Double(edgeInset),
            searchTextX: Double(searchTextX)
        )

        let values: [DockProperty: Double] = [
            .backdropAlpha: backdropMaximumAlpha * frame[.backdropAlpha] * dockAlpha,
            .sheetY: geometry.screenHeight - frame[.sheetVisibleHeight] + frame[.dockOffset],
            .sheetCornerRadius: frame[.sheetCornerRadius],
            .surfaceMaskAlpha: dockAlpha,
            .pillWidth: Double(
                PillState.width(
                    progress: pillWidthProgress,
                    closedWidth: PillState.closedWidth,
                    openWidth: rowWidth
                )),
            .pillMaskAlpha: stripReveal * dockAlpha,
            .leadingRiderX: Double(edgeInset),
            .trailingRiderX: -Double(edgeInset),
            .searchTextX: Double(searchTextX),
            .searchTextEncroachment: encroachment,
            .searchRowAlpha: searchRowRamp * dockAlpha,
            .magGlassAlpha: magGlassRamp * frame[.magGlassOpacity] * stripReveal * dockAlpha,
            .collapsedControlsAlpha: controlsRamp * stripReveal * dockAlpha,
            .leadingSlotWidth: frame[.leadingSlotWidth],
            .leadingSlotPadding: frame[.leadingSlotPadding],
            .leadingContentInset: frame[.leadingContentInset],
            .trailingContentInset: frame[.trailingContentInset],
            .siteGroupAlpha: frame[.siteGroupAlpha] * dockAlpha,
            .gearAlpha: frame[.gearAlpha] * dockAlpha,
            .folderAlpha: frame[.folderAlpha] * dockAlpha,
            .reloadAlpha: frame[.reloadAlpha] * dockAlpha,
            .incognitoToggleAlpha: frame[.incognitoToggleAlpha] * dockAlpha,
            .clearAlpha: frame[.clearAlpha] * dockAlpha,
            .suggestionsAlpha: frame[.suggestionsAlpha]
                * min(1, suggestionsRevealRate * Double(pillProgress)) * dockAlpha,
            .settingsAlpha: frame[.settingsAlpha] * dockAlpha,
            .knowledgeAlpha: frame[.knowledgeAlpha] * dockAlpha,
            .coverY: geometry.screenHeight - frame[.coverVisibleHeight],
            .coverDarkness: frame[.coverDarkness]
        ]

        return DockAppearance(values: values)
    }
}
