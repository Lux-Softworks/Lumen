import CoreGraphics

nonisolated enum DockScaledSize {
    case magGlass, historyIcon, incognitoFont, incognitoPadding

    var base: CGFloat {
        switch self {
        case .magGlass: 19
        case .historyIcon: 20
        case .incognitoFont: 14
        case .incognitoPadding: 4
        }
    }

    var maximum: CGFloat {
        switch self {
        case .magGlass: 22
        case .historyIcon: 24
        case .incognitoFont: 17
        case .incognitoPadding: 6
        }
    }

    func value(scaling: (CGFloat) -> CGFloat) -> CGFloat {
        min(scaling(base), maximum)
    }
}
