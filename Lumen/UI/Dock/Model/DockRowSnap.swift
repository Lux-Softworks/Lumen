import CoreGraphics

nonisolated enum DockRowSnap {
    static func restingOffset(
        projected: CGFloat,
        rowHeight: CGFloat,
        contentHeight: CGFloat,
        containerHeight: CGFloat
    ) -> CGFloat {
        let snapped = (projected / rowHeight).rounded() * rowHeight
        let maxOffset = max(0, contentHeight - containerHeight)

        return max(0, min(snapped, maxOffset))
    }
}
