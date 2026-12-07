import UIKit

final class DockGlyphButton: UIControl {
    private static let highlightedOpacity: CGFloat = 0.5

    let content = UIView()

    override var isHighlighted: Bool {
        didSet { content.alpha = isHighlighted ? Self.highlightedOpacity : 1 }
    }

    override var isEnabled: Bool {
        didSet { accessibilityTraits = isEnabled ? .button : [.button, .notEnabled] }
    }

    init(accessibilityLabel: String) {
        super.init(frame: .zero)
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .button
        self.accessibilityLabel = accessibilityLabel
        content.isUserInteractionEnabled = false
        addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        content.bounds = CGRect(origin: .zero, size: bounds.size)
        content.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
}
