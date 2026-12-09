import SwiftUI
import UIKit

final class DockSearchField: UIView, DockFocusableField, UITextFieldDelegate, UIGestureRecognizerDelegate {
    private static let font = UIFont.systemFont(ofSize: 20, weight: .bold)
    private static let completionHighlightOpacity: CGFloat = 0.30
    private static let completionFadeDuration: TimeInterval = 0.05

    var onFocusChange: (Bool) -> Void = { _ in }
    var onTextChange: (String) -> Void = { _ in }
    var onReturn: () -> Void = {}
    var onTap: () -> Void = {}

    var editingTrailingInset: CGFloat = 0 {
        didSet {
            guard editingTrailingInset != oldValue else { return }

            setNeedsLayout()
            layoutIfNeeded()
        }
    }

    var isCaretActive = true {
        didSet {
            guard isCaretActive != oldValue else { return }

            renderCaret()
        }
    }

    private let textClip = UIView()
    private let textField = UITextField()
    private let completionLabel = UILabel()
    private let textEdgeFade = CAGradientLayer()
    private var palette = ActivePalette.standard
    private var state: DockState = .collapsed
    private var text = ""
    private var displayedText = ""
    private var completionCache = DockCompletionCache()
    private var completion: String { completionCache.completion }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        configureCompletionLabel()
        configureTextField()
        configureTextEdgeFade()
        configureTap()
        textClip.backgroundColor = .clear
        textClip.addSubview(completionLabel)
        textClip.addSubview(textField)
        addSubview(textClip)
        render()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let editingInset = textField.isEditing ? editingTrailingInset : 0
        let fieldWidth = max(bounds.width + CGFloat(DockTopRowLayout.fieldFadeWidth) - editingInset, 0)
        textClip.frame = CGRect(x: 0, y: 0, width: fieldWidth, height: bounds.height)
        textField.frame = textClip.bounds
        completionLabel.frame = textField.textRect(forBounds: textField.bounds)
        layoutTextEdgeFade(isNarrowerThanMask: editingInset > 0)
    }

    func focus() {
        textField.becomeFirstResponder()
    }

    func unfocus() {
        textField.resignFirstResponder()
    }

    func apply(palette: ActivePalette) {
        self.palette = palette
        render()
    }

    func apply(state: DockState, text: String, currentURL: URL?) {
        self.state = state
        self.text = text
        displayedText = DockFieldText.displayed(state: state, text: text, currentURL: currentURL)
        if textField.markedTextRange == nil && textField.text != displayedText {
            textField.text = displayedText
        }

        refreshCompletion()
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        setNeedsLayout()
        layoutIfNeeded()
        refreshCompletion()
        onFocusChange(true)
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        setNeedsLayout()
        layoutIfNeeded()
        refreshCompletion()
        onFocusChange(false)
    }

    func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        state == .search
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if DockFieldText.isSubmittable(text) {
            onReturn()
        }

        return false
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    private func configureTextField() {
        textField.font = Self.font
        textField.adjustsFontForContentSizeCategory = false
        textField.borderStyle = .none
        textField.backgroundColor = .clear
        textField.placeholder = DockFieldText.placeholder
        textField.returnKeyType = .go
        textField.accessibilityIdentifier = "browser.urlField"
        textField.delegate = self
        textField.addTarget(self, action: #selector(handleEditingChanged), for: .editingChanged)
    }

    private func configureCompletionLabel() {
        completionLabel.font = Self.font
        completionLabel.numberOfLines = 1
        completionLabel.lineBreakMode = .byClipping
        completionLabel.isUserInteractionEnabled = false
        completionLabel.isAccessibilityElement = false
        completionLabel.isHidden = true
    }

    private func configureTextEdgeFade() {
        textEdgeFade.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
        textEdgeFade.startPoint = CGPoint(x: 0, y: 0.5)
        textEdgeFade.endPoint = CGPoint(x: 1, y: 0.5)
    }

    private func layoutTextEdgeFade(isNarrowerThanMask: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        guard isNarrowerThanMask else {
            textClip.layer.mask = nil

            return
        }

        let fadeStart = DockTopRowLayout.textEdgeFadeStart(width: Double(textClip.bounds.width))
        textEdgeFade.frame = textClip.bounds
        textEdgeFade.locations = [0, NSNumber(value: fadeStart), 1]
        textClip.layer.mask = textEdgeFade
    }

    private func configureTap() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        addGestureRecognizer(tap)
    }

    @objc private func handleTap() {
        onTap()
        focus()
    }

    @objc private func handleEditingChanged() {
        let editedText = textField.text ?? ""

        guard state == .search else {
            textField.text = displayedText

            return
        }
        guard editedText != text else { return }

        text = editedText
        displayedText = editedText
        onTextChange(editedText)
        refreshCompletion()
    }

    private func refreshCompletion() {
        let query = DockCompletionQuery(typed: text, state: state, isFocused: textField.isFirstResponder)
        let changed = completionCache.refresh(for: query) {
            DockFieldText.completion(
                typed: query.typed,
                state: query.state,
                isFocused: query.isFocused,
                searchQueries: SearchHistoryStore.shared.entries.lazy.map(\.query),
                historyURLs: HistoryStore.shared.entries.lazy.map(\.url)
            )
        }
        guard changed else { return }

        renderCompletion()
    }

    private func render() {
        textField.textColor = UIColor(palette.text)
        renderCaret()
        renderCompletion()
    }

    private func renderCaret() {
        textField.tintColor = isCaretActive ? UIColor(palette.accent) : .clear
    }

    private func renderCompletion() {
        guard !completion.isEmpty else {
            if text.isEmpty {
                removeCompletion()
            } else {
                fadeOutCompletion()
            }

            return
        }

        let wasHidden = completionLabel.isHidden
        completionLabel.layer.removeAllAnimations()
        completionLabel.isHidden = false
        completionLabel.attributedText = completionText()

        if wasHidden {
            fadeInCompletion()
        } else {
            completionLabel.alpha = 1
        }
    }

    private func completionText() -> NSAttributedString {
        let typedPart = NSAttributedString(
            string: text,
            attributes: [.font: Self.font, .foregroundColor: UIColor.clear]
        )

        let completionPart = NSAttributedString(
            string: completion,
            attributes: [
                .font: Self.font,
                .foregroundColor: UIColor(palette.text),
                .backgroundColor: UIColor(palette.accent.opacity(Self.completionHighlightOpacity))
            ]
        )

        let combined = NSMutableAttributedString(attributedString: typedPart)
        combined.append(completionPart)

        return combined
    }

    private func fadeInCompletion() {
        guard !UIAccessibility.isReduceMotionEnabled else {
            completionLabel.alpha = 1

            return
        }

        completionLabel.alpha = 0

        UIView.animate(
            withDuration: Self.completionFadeDuration, delay: 0, options: [.curveEaseOut]
        ) { [completionLabel] in
            completionLabel.alpha = 1
        }
    }

    private func fadeOutCompletion() {
        guard !completionLabel.isHidden else { return }
        guard !UIAccessibility.isReduceMotionEnabled else {
            hideCompletion()

            return
        }

        UIView.animate(
            withDuration: Self.completionFadeDuration, delay: 0, options: [.curveEaseOut]
        ) { [completionLabel] in
            completionLabel.alpha = 0
        } completion: { [weak self] finished in
            guard finished, let self, self.completion.isEmpty else { return }

            self.hideCompletion()
        }
    }

    private func removeCompletion() {
        completionLabel.layer.removeAllAnimations()
        hideCompletion()
    }

    private func hideCompletion() {
        completionLabel.isHidden = true
        completionLabel.attributedText = nil
    }
}
