import CoreGraphics
import Foundation

nonisolated struct DockTopRowFrames: Equatable, Sendable {
    let magGlass: CGRect
    let leadingSlot: CGRect
    let fieldContainer: CGRect
    let fieldSolidMask: CGRect
    let fieldFadeMask: CGRect
    let trailingCluster: CGRect
}

nonisolated struct DockFieldLimit: Equatable, Sendable {
    let trailingEdge: Double
    let visibleWidth: Double
}

nonisolated enum DockTopRowLayout {
    static let slotHeight: Double = 44
    static let fieldFadeWidth: Double = 16
    static let trailingButtonWidth: Double = 44
    static let incognitoLabelSpacing: Double = 6
    static let incognitoToggleScale: Double = 1.75
    static let closedEyesDesignSize = CGSize(width: 24, height: 16)

    private static let leadingSlotMaximumWidth: Double = 96
    private static let trailingClusterLeadingPadding: Double = 12
    private static let incognitoEyesScale: Double = 22.0 / 19.0
    private static let closedEyesDesignPointSize: Double = 19

    static func frames(for geometry: DockGeometry) -> DockTopRowFrames {
        let rowWidth = geometry.rowWidth
        let rowHeight = Double(PillState.height)
        let slotTop = (rowHeight - slotHeight) / 2
        let fieldWidth = searchFieldWidth(for: geometry)
        let trailingClusterWidth = rowWidth / 2

        return DockTopRowFrames(
            magGlass: magGlassFrame(for: geometry),
            leadingSlot: CGRect(x: 0, y: slotTop, width: leadingSlotMaximumWidth, height: slotHeight),
            fieldContainer: CGRect(x: 0, y: slotTop, width: fieldWidth, height: slotHeight),
            fieldSolidMask: CGRect(x: 0, y: 0, width: fieldWidth, height: slotHeight),
            fieldFadeMask: CGRect(x: fieldWidth, y: 0, width: fieldFadeWidth, height: slotHeight),
            trailingCluster: CGRect(
                x: rowWidth - trailingClusterWidth,
                y: slotTop,
                width: trailingClusterWidth,
                height: slotHeight
            )
        )
    }

    static func incognitoToggleWidth(
        magGlassSize: Double,
        labelWidth: Double,
        padding: Double,
        isIncognitoActive: Bool
    ) -> Double {
        magGlassSize * incognitoToggleScale
            + incognitoLabelShare(labelWidth: labelWidth, padding: padding, isIncognitoActive: isIncognitoActive)
    }

    static func incognitoEyesPointSize(magGlassSize: Double) -> Double {
        magGlassSize * incognitoEyesScale
    }

    static func closedEyesSize(magGlassSize: Double) -> CGSize {
        let scale = incognitoEyesPointSize(magGlassSize: magGlassSize) / closedEyesDesignPointSize

        return CGSize(
            width: closedEyesDesignSize.width * scale,
            height: closedEyesDesignSize.height * scale
        )
    }

    static func incognitoLabelShare(labelWidth: Double, padding: Double, isIncognitoActive: Bool) -> Double {
        guard isIncognitoActive else { return 0 }

        return 3 * padding + labelWidth + incognitoLabelSpacing
    }

    static func fieldLimit(
        for state: DockState,
        geometry: DockGeometry,
        content: DockTrailingContent
    ) -> DockFieldLimit {
        let frame = DockLayout.frame(for: state, geometry: geometry, carryingCoverFrom: nil, content: content)
        let trailingEdge = limitEdge(of: frame, geometry: geometry)

        return DockFieldLimit(
            trailingEdge: trailingEdge,
            visibleWidth: trailingEdge - frame[.trailingContentInset] - restingLeadingEdge(of: frame)
        )
    }

    static func fadeEncroachment(
        frame: DockFrame, geometry: DockGeometry, edgeInset: Double, searchTextX: Double
    ) -> Double {
        let riderEncroachment = edgeInset + searchTextX
        let fieldTrailingEdge = restingLeadingEdge(of: frame) + searchTextX + searchFieldWidth(for: geometry)
        let displayedLimit = limitEdge(of: frame, geometry: geometry) - frame[.trailingContentInset] - edgeInset

        return max(0, riderEncroachment, fieldTrailingEdge - displayedLimit)
    }

    static func textEdgeFadeStart(width: Double) -> Double {
        guard width > 0 else { return 0 }

        return max(width - fieldFadeWidth, 0) / width
    }

    private static func limitEdge(of frame: DockFrame, geometry: DockGeometry) -> Double {
        geometry.rowWidth - frame[.fieldTrailingReserve] - trailingClusterLeadingPadding
    }

    private static func restingLeadingEdge(of frame: DockFrame) -> Double {
        frame[.leadingContentInset] + frame[.leadingSlotWidth] + frame[.leadingSlotPadding]
    }

    private static func magGlassFrame(for geometry: DockGeometry) -> CGRect {
        let size = geometry.magGlassSize
        let centreY = DockLayout.collapsedHeight / 2 - Double(PillState.edgeGap)

        return CGRect(x: geometry.rowWidth / 2 - size / 2, y: centreY - size / 2, width: size, height: size)
    }

    private static func searchFieldWidth(for geometry: DockGeometry) -> Double {
        let search = DockLayout.frame(for: .search, geometry: geometry, carryingCoverFrom: nil)
        let toggleWidth = geometry.magGlassSize * incognitoToggleScale
        let trailingReserve = trailingClusterLeadingPadding + toggleWidth + search[.trailingContentInset]

        return geometry.rowWidth - restingLeadingEdge(of: search) - trailingReserve
    }
}
