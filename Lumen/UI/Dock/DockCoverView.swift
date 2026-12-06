import SwiftUI
import UIKit

final class DockCoverView: UIView {
    private static let cornerRadius = CGFloat(DockLayout.raisedCornerRadius)
    private static let incognitoTintOpacity: CGFloat = 0.6

    let darknessOverlay = UIView()
    private let effectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterialLight))
    private let incognitoTint = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isHidden = true
        backgroundColor = .clear
        layer.cornerRadius = Self.cornerRadius
        layer.cornerCurve = .circular
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        clipsToBounds = true
        darknessOverlay.backgroundColor = .black
        darknessOverlay.layer.opacity = 0
        incognitoTint.isHidden = true
        effectView.contentView.addSubview(incognitoTint)
        effectView.contentView.addSubview(darknessOverlay)
        addSubview(effectView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        effectView.frame = bounds
        incognitoTint.frame = effectView.contentView.bounds
        darknessOverlay.frame = effectView.contentView.bounds
    }

    func layout(for geometry: DockGeometry) {
        let size = CGSize(width: geometry.screenWidth, height: geometry.screenHeight + DockLayout.overscroll)
        bounds = CGRect(origin: .zero, size: size)
        center = CGPoint(x: size.width / 2, y: size.height / 2)
    }

    func apply(palette: ActivePalette) {
        effectView.effect = UIBlurEffect(style: palette.isIncognito ? .systemMaterialDark : .systemMaterialLight)
        incognitoTint.backgroundColor = UIColor(palette.background).withAlphaComponent(Self.incognitoTintOpacity)
        incognitoTint.isHidden = !palette.isIncognito
    }
}
