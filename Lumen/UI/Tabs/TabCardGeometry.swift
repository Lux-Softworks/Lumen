import CoreGraphics

nonisolated struct TabCardGeometry: Equatable, Sendable {
    nonisolated enum ZoomTarget: Equatable, Sendable {
        case slot(CGFloat)
        case frame(CGRect, slotOffset: CGFloat)

        var slotOffset: CGFloat {
            switch self {
            case .slot(let slotOffset), .frame(_, let slotOffset):
                return slotOffset
            }
        }
    }

    nonisolated struct HeaderFade: Equatable, Sendable {
        let iconOpacity: CGFloat
        let titleOpacity: CGFloat
    }

    static let scale: CGFloat = 0.69
    static let toolbarHeight: CGFloat = 80
    static let cardCornerRadius: CGFloat = 16
    static let roundedScreenCornerRadius: CGFloat = 39

    let screenSize: CGSize
    let statusBarHeight: CGFloat

    init(screenSize: CGSize, statusBarHeight: CGFloat) {
        self.screenSize = CGSize(
            width: Self.sanitized(screenSize.width),
            height: Self.sanitized(screenSize.height)
        )

        self.statusBarHeight = Self.sanitized(statusBarHeight)
    }

    var cardWidth: CGFloat {
        screenSize.width * Self.scale
    }

    var cardHeight: CGFloat {
        min(screenSize.height * Self.scale, max(0, screenSize.height - Self.toolbarHeight))
    }

    var cardHeaderHeight: CGFloat {
        statusBarHeight * Self.scale
    }

    var topSpace: CGFloat {
        max(0, (screenSize.height - Self.toolbarHeight - cardHeight) / 2)
    }

    var swipeExitOffset: CGFloat {
        -(topSpace + cardHeight)
    }

    var horizontalPadding: CGFloat {
        max(0, (screenSize.width - cardWidth) / 2)
    }

    static func cardScale(slotOffset: CGFloat) -> CGFloat {
        slotOffset >= 0
            ? min(1.04, 1 + slotOffset * 0.02)
            : max(0.90, 1 + slotOffset * 0.03)
    }

    func visualDisplacement(slotOffset: CGFloat) -> CGFloat {
        if slotOffset >= 0 {
            return slotOffset * cardWidth * 0.90
        }

        return -cardWidth * 0.55 * (1 - exp(slotOffset * 1.2))
    }

    func visualFrame(slotOffset: CGFloat) -> CGRect {
        let nominal = CGRect(
            x: horizontalPadding + slotOffset * cardWidth,
            y: topSpace,
            width: cardWidth,
            height: cardHeight
        )

        let xOffset = visualDisplacement(slotOffset: slotOffset) - slotOffset * cardWidth

        return Self.visualFrame(nominal: nominal, scale: Self.cardScale(slotOffset: slotOffset), xOffset: xOffset)
    }

    static func visualFrame(nominal: CGRect, scale: CGFloat, xOffset: CGFloat) -> CGRect {
        let width = nominal.width * scale
        let height = nominal.height * scale

        return CGRect(
            x: nominal.midX + xOffset - width / 2,
            y: nominal.midY - height / 2,
            width: width,
            height: height
        )
    }

    func frame(for target: ZoomTarget) -> CGRect {
        switch target {
        case .slot(let slotOffset):
            return visualFrame(slotOffset: slotOffset)
        case .frame(let measured, _):
            return measured
        }
    }

    static func headerTitleOpacity(slotOffset: CGFloat) -> CGFloat {
        max(0, 1 - abs(slotOffset) * 2.5)
    }

    static func zoomHeaderFade(progress: CGFloat, target: ZoomTarget) -> HeaderFade {
        let cardProgress = clampedProgress(progress)

        return HeaderFade(
            iconOpacity: cardProgress,
            titleOpacity: cardProgress * headerTitleOpacity(slotOffset: target.slotOffset)
        )
    }

    static func zoomHeaderLift(progress: CGFloat, headerSlotHeight: CGFloat) -> CGFloat {
        -headerSlotHeight * (1 - clampedProgress(progress))
    }

    static func screenCornerRadius(bottomSafeAreaInset: CGFloat) -> CGFloat {
        bottomSafeAreaInset > 0 ? roundedScreenCornerRadius : 0
    }

    static func zoomCornerRadius(progress: CGFloat, screenCornerRadius: CGFloat) -> CGFloat {
        let cardProgress = clampedProgress(progress)
        let cardRadiusBeforeScaling = cardCornerRadius / scale

        return screenCornerRadius + (cardRadiusBeforeScaling - screenCornerRadius) * cardProgress
    }

    static func zoomOutlineTop(progress: CGFloat, headerSlotHeight: CGFloat) -> CGFloat {
        headerSlotHeight + zoomHeaderLift(progress: progress, headerSlotHeight: headerSlotHeight)
    }

    private static func clampedProgress(_ progress: CGFloat) -> CGFloat {
        progress.isFinite ? min(1, max(0, progress)) : 0
    }

    private static func sanitized(_ value: CGFloat) -> CGFloat {
        value.isFinite ? max(0, value) : 0
    }
}
