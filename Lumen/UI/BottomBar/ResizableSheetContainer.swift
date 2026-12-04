import SwiftUI
import UIKit

struct ResizableSheetContainer<Content: View>: View {
    @Binding var isExpanded: Bool
    @Binding var isCollapsed: Bool
    var isLoading: Bool
    var progress: Double
    var expandedHeightRatio: CGFloat
    var themeColor: UIColor?
    var backdropOpacity: CGFloat
    var hideProgressBar: Bool = false
    var instantCollapse: Bool = false
    var peekHeightRatio: CGFloat?
    var stateMotion: Animation = AppTheme.Motion.sheet
    var onDragStart: (() -> Void)?
    var onExpand: (() -> Void)?
    var onCollapse: (() -> Void)?
    var onDismissFocused: (() -> Void)?
    var onDragProgress: ((CGFloat) -> Void)?
    let content: () -> Content

    @GestureState private var activeDragTranslation: CGFloat = 0
    @State private var releaseOffset: CGFloat = 0
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.palette) var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let collapsedHeight: CGFloat = 80
    private let sliverHeight: CGFloat = 20
    private let handleHeight: CGFloat = 60
    private let overscrollAllowance: CGFloat = 600
    private var expandedCornerRadius: CGFloat { PillState.dockCornerRadius }

    init(
        isExpanded: Binding<Bool>,
        isCollapsed: Binding<Bool>,
        isLoading: Bool,
        progress: Double,
        expandedHeightRatio: CGFloat = 0.65,
        themeColor: UIColor? = nil,
        backdropOpacity: CGFloat = 1,
        hideProgressBar: Bool = false,
        instantCollapse: Bool = false,
        peekHeightRatio: CGFloat? = nil,
        stateMotion: Animation = AppTheme.Motion.sheet,
        onDragStart: (() -> Void)? = nil,
        onExpand: (() -> Void)? = nil,
        onCollapse: (() -> Void)? = nil,
        onDismissFocused: (() -> Void)? = nil,
        onDragProgress: ((CGFloat) -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._isExpanded = isExpanded
        self._isCollapsed = isCollapsed
        self.isLoading = isLoading
        self.progress = progress
        self.expandedHeightRatio = expandedHeightRatio
        self.themeColor = themeColor
        self.backdropOpacity = backdropOpacity
        self.hideProgressBar = hideProgressBar
        self.instantCollapse = instantCollapse
        self.peekHeightRatio = peekHeightRatio
        self.stateMotion = stateMotion
        self.onDragStart = onDragStart
        self.onExpand = onExpand
        self.onCollapse = onCollapse
        self.onDismissFocused = onDismissFocused
        self.onDragProgress = onDragProgress
        self.content = content
    }

    var body: some View {
        GeometryReader { outerGeometry in
            let screenHeight = outerGeometry.size.height
            let panelHeight = screenHeight * expandedHeightRatio
            let visibleHeight = currentHeight(screenHeight: screenHeight)
            let cornerR = animatedCornerRadius(screenHeight: screenHeight, visibleHeight: visibleHeight)

            ZStack(alignment: .bottom) {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
                            isExpanded = false
                        }
                        onCollapse?()
                    }
                    .opacity(isExpanded ? 1 : 0)
                    .allowsHitTesting(isExpanded)
                    .zIndex(0)

                content()
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .frame(height: panelHeight, alignment: .top)
                    .opacity(isCollapsed ? 0 : 1)
                    .background(alignment: .top) {
                        ZStack(alignment: .top) {
                            panelSurface(cornerRadius: cornerR)
                                .frame(height: panelHeight + overscrollAllowance)

                            ProgressView(
                                progress: progress,
                                isLoading: isLoading,
                                width: outerGeometry.size.width,
                                cornerRadius: cornerR,
                            )
                            .opacity(hideProgressBar ? 0 : 1)
                            .animation(.easeInOut(duration: 0.05), value: hideProgressBar)
                        }
                        .frame(height: panelHeight + overscrollAllowance, alignment: .top)
                    }
                    .offset(y: panelHeight - visibleHeight)
                    .gesture(
                        DragGesture(minimumDistance: 10, coordinateSpace: .global)
                            .updating($activeDragTranslation) { value, state, _ in
                                state = value.translation.height

                                let screenH = outerGeometry.size.height
                                guard screenH > 0 else { return }
                                let expandedH = screenH * expandedHeightRatio

                                if !isExpanded {
                                    let upDrag = max(0, -value.translation.height)
                                    let resistedHeight = logarithmicResistance(upDrag)
                                    let totalTravel = expandedH - collapsedHeight
                                    if totalTravel > 0 {
                                        let progress = resistedHeight / totalTravel
                                        onDragProgress?(max(0, min(progress, 1)))
                                    }
                                } else {
                                    let downDrag = max(0, value.translation.height)
                                    let totalTravel = expandedH - collapsedHeight
                                    if totalTravel > 0 {
                                        let progress = 1 - min(1, downDrag / totalTravel)
                                        onDragProgress?(max(0, progress))
                                    }
                                }
                            }
                            .onChanged { value in
                                onDragStart?()

                                if abs(value.translation.height) > 10 {
                                    onDismissFocused?()
                                }
                            }
                            .onEnded { value in
                                let translation = value.translation.height
                                let velocity = value.velocity.height
                                let finalOffset: CGFloat

                                if isExpanded {
                                    if translation > 0 {
                                        finalOffset = translation
                                    } else {
                                        finalOffset = 0
                                    }
                                } else {
                                    if translation < 0 {
                                        finalOffset = translation
                                    } else {
                                        finalOffset = 0
                                    }
                                }

                                releaseOffset = finalOffset

                                let shouldExpand: Bool

                                if isExpanded {
                                    shouldExpand = translation < 100 && velocity < 500
                                } else {
                                    shouldExpand = translation < -50 || velocity < -500
                                }

                                withAnimation(reduceMotion ? nil : AppTheme.Motion.sheet) {
                                    isExpanded = shouldExpand
                                    releaseOffset = 0
                                }

                                if shouldExpand {
                                    onExpand?()
                                } else if !shouldExpand {
                                    onCollapse?()
                                }
                            }
                    )
                    .animation(
                        instantCollapse || reduceMotion ? nil : stateMotion,
                        value: SheetAnimationKey(
                            isExpanded: isExpanded,
                            expandedHeightRatio: expandedHeightRatio,
                            isCollapsed: isCollapsed,
                            peekHeightRatio: peekHeightRatio
                        )
                    )
                    .zIndex(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea(.all, edges: isExpanded ? .all : .bottom)
            .allowsHitTesting(peekHeightRatio == nil)
            .haptic(.snap, trigger: isExpanded)
            .haptic(.soft, trigger: isCollapsed)
        }
    }

    private var panelTint: Color {
        if palette.isIncognito {
            return palette.background.opacity(0.85)
        }
        return colorScheme == .dark ? Color.black.opacity(0.28) : Color.white.opacity(0.22)
    }

    private func panelSurface(cornerRadius: CGFloat) -> some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: cornerRadius,
            topTrailingRadius: cornerRadius,
            style: .circular
        )
        return ZStack {
            shape
                .fill(.regularMaterial)
                .environment(\.colorScheme, palette.isIncognito ? .dark : colorScheme)
            shape.fill(panelTint)
            shape.stroke(palette.text.opacity(0.15), lineWidth: 0.5)
        }
        .ignoresSafeArea(.all, edges: isExpanded ? .all : .bottom)
        .opacity(backdropOpacity)
    }

    private var effectiveDrag: CGFloat {
        if activeDragTranslation != 0 {
            return activeDragTranslation
        }

        return releaseOffset
    }

    private func logarithmicResistance(_ raw: CGFloat) -> CGFloat {
        guard raw > 0 else { return 0 }
        let k: CGFloat = 600
        return k * (1 - exp(-raw / k))
    }

    private func currentHeight(screenHeight: CGFloat) -> CGFloat {
        if isCollapsed { return sliverHeight }

        let expandedH = screenHeight * expandedHeightRatio
        let drag = effectiveDrag

        if isExpanded, let peekHeightRatio {
            return screenHeight * peekHeightRatio
        }

        if isExpanded {
            if drag < 0 {
                return expandedH + logarithmicResistance(-drag)
            }
            return max(expandedH - drag, sliverHeight)
        } else {
            if drag < 0 {
                return min(collapsedHeight + logarithmicResistance(-drag), expandedH)
            }
            return max(collapsedHeight - logarithmicResistance(drag) * 0.35, sliverHeight)
        }
    }

    private func animatedCornerRadius(screenHeight: CGFloat, visibleHeight: CGFloat) -> CGFloat {
        let fullyRoundedHeight = screenHeight * (peekHeightRatio ?? expandedHeightRatio)
        let travel = fullyRoundedHeight - collapsedHeight
        guard travel > 0 else { return expandedCornerRadius }
        let fraction = max(0, min(1, (visibleHeight - collapsedHeight) / travel))

        return expandedCornerRadius * fraction
    }
}

private struct SheetAnimationKey: Equatable {
    let isExpanded: Bool
    let expandedHeightRatio: CGFloat
    let isCollapsed: Bool
    let peekHeightRatio: CGFloat?
}
