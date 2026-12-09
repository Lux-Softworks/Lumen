import os
import SwiftUI
import UIKit

protocol DockFocusableField: AnyObject {
    func focus()
    func unfocus()
}

final class DockViewController: UIViewController, UIGestureRecognizerDelegate {

    let hostedModel = DockHostedModel()
    weak var searchField: DockFocusableField?
    private(set) var inputs: DockInputs?

    var callbacks: DockCallbacks {
        get { callbackRelay.callbacks }
        set {
            callbackRelay.callbacks = newValue
            refreshForwardedCallbacks()
        }
    }

    private let rootView = DockRootView()
    private let animator = DockAnimator()
    private let clock = DockClock(scheduler: MainDockScheduler())
    private let submitEndScheduler = MainDockScheduler()
    private let callbackRelay: DockCallbackRelay
    private let hostEnvironment: DockHostEnvironment
    private let progressModel = DockProgressModel()
    private let panRecognizer = UIPanGestureRecognizer()
    private var forwardedShape: DockCallbackShape
    private var progressHost: UIHostingController<AnyView>?
    private var collapsedControlsHost: UIHostingController<AnyView>?
    private var bodyHosts: [DockBody: UIHostingController<AnyView>] = [:]

    private var geometry: DockGeometry?
    private var keyboardCurve: DockCurve = .keyboardFallback
    private var hasStarted = false
    private var pendingState: DockState?
    private var isAwaitingLaunchIntro = false
    private var dockState: DockState = .collapsed
    private var runningIsSubmit = false
    private var deferredState: DockState?
    private var unfiredActions: [DockTimedAction] = []
    private var isApplying = false
    private var isCoverVisible = false
    private var coverChannelsLive = false
    private var isIncognitoPalette: Bool?
    private var pan: DockPanSession?
    private var scrollScrub: DockScrollHide?
    private var keyboardHeight: Double?
    private let keyboardMemory = DockKeyboardMemory()
    private static let keyboardLogger = AppLogger.make("dock.keyboard")
    private var keyboardSheetAnimator: UIViewPropertyAnimator?
    private var pendingRelease: DockPendingRelease?
    private var isCatchingKeyboardHide = false
    private var caughtKeyboardHide: Notification?

    init(callbacks: DockCallbacks) {
        callbackRelay = DockCallbackRelay(callbacks: callbacks)
        forwardedShape = callbackRelay.shape
        hostEnvironment = DockHostEnvironment(callbacks: callbackRelay.forwardingCallbacks())
        super.init(nibName: nil, bundle: nil)
        installHosts()
        configureSearchField()
        configureTopRowControls()
        configureGestures()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (controller: DockViewController, _) in
            controller.handleSizeChange(controller.view.bounds.size)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        rootView.isHidden = true
        view = rootView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        keyboardCurve = DockKeyboardSpring.measureAtStartup(in: view) ?? .keyboardFallback
        keyboardHeight = keyboardMemory.rememberedHeight

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        adoptKeyboardCurve(from: notification)
        let previousHeight = geometry?.keyboardHeight
        recordKeyboardHeight(from: notification)
        handSheetToKeyboard(notification) { running, elapsed, geometry, isSubmitRunning in
            DockKeyboardHandoff.sheetMove(
                of: running, at: elapsed, geometry: geometry, isSubmitRunning: isSubmitRunning)
        }
        resizeRestingSheet(from: previousHeight)
    }

    @objc private func keyboardWillHide(_ notification: Notification) {
        adoptKeyboardCurve(from: notification)

        guard !isCatchingKeyboardHide else {
            caughtKeyboardHide = notification

            return
        }

        handSheetToHidingKeyboard(notification)
    }

    private func handSheetToHidingKeyboard(_ notification: Notification) {
        handSheetToKeyboard(notification) { running, elapsed, _, isSubmitRunning in
            DockKeyboardHandoff.closingSheetMove(of: running, at: elapsed, isSubmitRunning: isSubmitRunning)
        }
    }

    private func unfocusCatchingKeyboardHide() -> Notification? {
        isCatchingKeyboardHide = true
        performAction(.unfocusField, forcesAsync: false)
        isCatchingKeyboardHide = false
        let caught = caughtKeyboardHide
        caughtKeyboardHide = nil

        return caught
    }

    private func adoptKeyboardCurve(from notification: Notification) {
        guard let measured = DockKeyboardSpring.measure(from: notification, in: view) else { return }

        keyboardCurve = measured
        geometry?.sheetCurve = measured
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        handleSizeChange(view.bounds.size)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        handleSizeChange(size)
    }

    func applyEnvironment(_ environment: DockEnvironment, animation: Animation?) {
        callbackRelay.openKnowledgeSource = environment.openKnowledgeSource
        refreshForwardedCallbacks()

        guard isIncognitoPalette != environment.palette.isIncognito else { return }

        isIncognitoPalette = environment.palette.isIncognito
        hostEnvironment.palette = environment.palette
        animateIfNeeded(animation) { [rootView] in
            rootView.sheet.surface.apply(palette: environment.palette)
            rootView.sheet.topRow.apply(palette: environment.palette)
            rootView.cover.apply(palette: environment.palette)
        }
    }

    func apply(_ inputs: DockInputs, animation: Animation?) {
        isApplying = true
        defer { isApplying = false }
        let previous = self.inputs
        self.inputs = inputs
        updateHostedModel(inputs)
        rootView.sheet.topRow.apply(inputs, animated: previous != nil)
        updateProgress(inputs)
        updateSurfaceOpacity(inputs, previous: previous, animation: animation)
        updateAmbientTint(inputs, previous: previous, animation: animation)
        updateCover(isVisible: inputs.isNavigationCoverVisible)

        if previous?.state != inputs.state {
            handleStateChange(to: inputs.state)
        }

        syncTrailingContent(animated: previous != nil)
        updateSuggestionsPosition()
        handleTabCount(inputs.tabCount, previous: previous?.tabCount)

        if let previous, inputs.unfocusRequest > previous.unfocusRequest {
            searchField?.unfocus()
        }
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        gestureRecognizer === panRecognizer && otherGestureRecognizer.view is UIScrollView
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === panRecognizer else { return true }
        if let inputs, inputs.isTabOverlayVisible, inputs.state == .collapsed { return false }

        let velocity = panRecognizer.velocity(in: rootView)

        return abs(velocity.y) > abs(velocity.x)
    }

    private func installHosts() {
        let progressHost = makeHost { [progressModel] _ in DockProgressContent(model: progressModel) }
        progressHost.view.isUserInteractionEnabled = false
        let collapsedControlsHost = makeHost { [hostedModel] callbacks in
            DockCollapsedControls(model: hostedModel, callbacks: callbacks)
                .padding(.top, DockSheetView.knowledgeBandHeight)
        }
        let suggestionsHost = makeHost { [hostedModel] callbacks in
            DockSuggestionsList(model: hostedModel, callbacks: callbacks)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        let settingsHost = makeHost { [hostedModel] callbacks in
            DockSettingsBody(model: hostedModel, callbacks: callbacks)
        }
        let knowledgeHost = makeHost { [hostedModel] _ in DockKnowledgeBody(model: hostedModel) }

        let bodyHosts: [DockBody: UIHostingController<AnyView>] = [
            .suggestions: suggestionsHost,
            .settings: settingsHost,
            .knowledge: knowledgeHost
        ]
        for host in bodyHosts.values {
            host.view.layer.opacity = 0
        }

        rootView.sheet.install(
            progress: progressHost.view,
            collapsedControls: collapsedControlsHost.view,
            bodies: bodyHosts.mapValues(\.view)
        )

        for host in [progressHost, collapsedControlsHost] + Array(bodyHosts.values) {
            host.didMove(toParent: self)
        }

        self.progressHost = progressHost
        self.collapsedControlsHost = collapsedControlsHost
        self.bodyHosts = bodyHosts
        updateInteraction(for: hostedModel.state)
    }

    private func makeHost<Content: View>(
        _ content: @escaping (DockCallbacks) -> Content
    ) -> UIHostingController<AnyView> {
        let host = UIHostingController(
            rootView: AnyView(DockHostedRoot(environment: hostEnvironment, content: content)))

        host.safeAreaRegions = []
        host.sizingOptions = []
        host.view.backgroundColor = .clear
        addChild(host)

        return host
    }

    private func configureSearchField() {
        let field = rootView.sheet.topRow.searchField
        searchField = field
        field.onTextChange = { [weak self] text in
            guard let callbacks = self?.callbackRelay.callbacks else { return }

            callbacks.onTextChange(text)
            callbacks.onUserTyped?(text)
        }
        field.onReturn = { [weak self] in
            guard let callbacks = self?.callbackRelay.callbacks else { return }

            callbacks.onHaptic(.tap)
            callbacks.onSubmit()
        }
        field.onFocusChange = { [weak self] isFocused in
            self?.handleFocusChange(isFocused)
        }
        field.onTap = { [weak self] in
            self?.selectTypedRow()
        }
        observeCaret()
    }

    private func configureTopRowControls() {
        let leadingSlot = rootView.sheet.topRow.leadingSlot
        let trailingCluster = rootView.sheet.topRow.trailingCluster
        leadingSlot.onCopyURL = { [weak self] in self?.tapThenCall { callbacks in callbacks.onCopyUrl() } }
        leadingSlot.onBack = { [weak self] in self?.tapThenCall { callbacks in callbacks.onBack() } }
        leadingSlot.onForward = { [weak self] in self?.tapThenCall { callbacks in callbacks.onForward() } }
        leadingSlot.onSettings = { [weak self] in self?.tapThenCall { callbacks in callbacks.onSettingsPressed() } }
        trailingCluster.onReload = { [weak self] in self?.tapThenCall { callbacks in callbacks.onReload() } }
        trailingCluster.onClear = { [weak self] in self?.callbackRelay.callbacks.onTextChange("") }
        trailingCluster.onIncognito = { [weak self] in
            guard let callbacks = self?.callbackRelay.callbacks else { return }

            callbacks.onHaptic(.rigid)
            callbacks.onNewIncognitoTab?()
        }
    }

    private func tapThenCall(_ call: (DockCallbacks) -> Void) {
        let callbacks = callbackRelay.callbacks
        callbacks.onHaptic(.tap)
        call(callbacks)
    }

    private func handleFocusChange(_ isFocused: Bool) {
        deliver(forcesAsync: false) { callbacks in callbacks.onFocusChange(isFocused) }
    }

    private func selectTypedRow() {
        guard hostedModel.activeRowId != DockHostedModel.typedRowId else { return }

        hostedModel.activeRowId = DockHostedModel.typedRowId
    }

    private func observeCaret() {
        let isCaretActive = withObservationTracking {
            hostedModel.caretActive
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeCaret() }
        }
        rootView.sheet.topRow.searchField.isCaretActive = isCaretActive
    }

    private func configureGestures() {
        panRecognizer.addTarget(self, action: #selector(handlePan(_:)))
        panRecognizer.delegate = self
        rootView.sheet.addGestureRecognizer(panRecognizer)
        let backdropTap = UITapGestureRecognizer(target: self, action: #selector(handleBackdropTap))
        rootView.backdrop.addGestureRecognizer(backdropTap)
        rootView.onEscape = { [weak self] in
            self?.collapseForEscape() ?? false
        }
    }

    private func collapseForEscape() -> Bool {
        guard DockVoiceOver.isModal(dockState) else { return false }

        callbackRelay.callbacks.onRequestState(.collapsed)

        return true
    }

    private func refreshForwardedCallbacks() {
        let shape = callbackRelay.shape
        guard shape != forwardedShape else { return }

        forwardedShape = shape
        hostEnvironment.callbacks = callbackRelay.forwardingCallbacks()
        hostEnvironment.openKnowledgeSource = callbackRelay.forwardingOpenKnowledgeSource()
    }

    private func animateIfNeeded(_ animation: Animation?, changes: @escaping () -> Void) {
        if let animation {
            UIView.animate(animation, changes: changes)
        } else {
            changes()
        }
    }

    @objc private func handleBackdropTap() {
        callbackRelay.callbacks.onRequestState(.collapsed)
    }
}

extension DockViewController {
    private func updateHostedModel(_ inputs: DockInputs) {
        if hostedModel.text != inputs.text {
            hostedModel.text = inputs.text
        }

        if hostedModel.searchSuggestions != inputs.searchSuggestions {
            hostedModel.searchSuggestions = inputs.searchSuggestions
            resetActiveRowIfMissing(from: inputs.searchSuggestions)
        }

        if hostedModel.tabCount != inputs.tabCount {
            hostedModel.tabCount = inputs.tabCount
        }

        if hostedModel.isTabOverlayVisible != inputs.isTabOverlayVisible {
            hostedModel.isTabOverlayVisible = inputs.isTabOverlayVisible
        }

        if hostedModel.currentURL != inputs.currentURL {
            hostedModel.currentURL = inputs.currentURL
        }

        hostedModel.settingsInputs = inputs.settings
    }

    private func resetActiveRowIfMissing(from suggestions: [SearchSuggestion]) {
        guard let activeRowId = hostedModel.activeRowId, activeRowId != DockHostedModel.typedRowId else { return }

        if !suggestions.contains(where: { $0.id == activeRowId }) {
            hostedModel.activeRowId = DockHostedModel.typedRowId
        }
    }

    private func updateProgress(_ inputs: DockInputs) {
        if progressModel.progress != inputs.progress {
            progressModel.progress = inputs.progress
        }

        if progressModel.isLoading != inputs.isLoading {
            progressModel.isLoading = inputs.isLoading
        }

        progressHost?.view.alpha = inputs.isTabOverlayVisible ? 0 : 1
    }

    private func updateSurfaceOpacity(_ inputs: DockInputs, previous: DockInputs?, animation: Animation?) {
        guard previous?.surfaceOpacity != inputs.surfaceOpacity else { return }

        let surface = rootView.sheet.surface
        let opacity = inputs.surfaceOpacity
        animateIfNeeded(previous == nil ? nil : animation) {
            surface.apply(surfaceOpacity: opacity)
        }
    }

    private func updateAmbientTint(_ inputs: DockInputs, previous: DockInputs?, animation: Animation?) {
        guard previous?.ambientTint != inputs.ambientTint else { return }

        let topRow = rootView.sheet.topRow
        let ambientTint = inputs.ambientTint
        animateIfNeeded(previous == nil ? nil : animation) {
            topRow.apply(ambientTint: ambientTint)
        }
    }

    private func updateCover(isVisible: Bool) {
        guard isVisible != isCoverVisible else { return }

        isCoverVisible = isVisible
        rootView.cover.isHidden = !isVisible
        coverChannelsLive = false
        animator.settle([.coverY, .coverDarkness], to: DockFrame([:]))
    }

    private func updateSuggestionsPosition() {
        guard let inputs else { return }

        rootView.sheet.moveSuggestions(haveInput: Self.suggestionsHaveInput(inputs))
    }

    private static func suggestionsHaveInput(_ inputs: DockInputs) -> Bool {
        inputs.state == .search && !inputs.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func handleTabCount(_ tabCount: Int, previous: Int?) {
        guard let previous, previous > 0, tabCount == 0 else { return }

        deliver(forcesAsync: true) { $0.onRequestState(.search) }
    }

    private func handleSizeChange(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }

        let next = DockGeometry(
            screenWidth: size.width,
            screenHeight: size.height,
            magGlassSize: magGlassSize(),
            sheetCurve: keyboardCurve,
            keyboardHeight: keyboardHeight
        )
        guard next != geometry else { return }

        let isFirstBounds = geometry == nil
        geometry = next
        layoutViews(for: next)

        if isFirstBounds {
            if let pendingState {
                self.pendingState = nil
                handleStateChange(to: pendingState)
            }
        } else if hasStarted {
            restAfterSizeChange()
        }
    }

    private func magGlassSize() -> Double {
        Double(
            DockScaledSize.magGlass.value { [traitCollection] base in
                UIFontMetrics.default.scaledValue(for: base, compatibleWith: traitCollection)
            })
    }

    private func layoutViews(for geometry: DockGeometry) {
        guard let inputs else {
            rootView.layout(for: geometry, suggestionsHaveInput: false)
            progressModel.width = CGFloat(geometry.screenWidth)

            return
        }

        rootView.layout(for: geometry, suggestionsHaveInput: Self.suggestionsHaveInput(inputs))
        progressModel.width = CGFloat(geometry.screenWidth)
    }

    private func restAfterSizeChange() {
        reclaimSheetFromKeyboard()
        let leftovers = DockInterruption.sizeChange.deliverableActions(from: unfiredActions)
        let settledState = pan == nil ? dockState : inputs?.state ?? dockState
        cancelPan()
        rest(at: deferredState ?? settledState, focusesField: false)

        for action in leftovers {
            performAction(action, forcesAsync: true)
        }
    }
}

extension DockViewController {
    private func handleStateChange(to newState: DockState) {
        guard pan == nil || newState == dockState else { return }

        scrollScrub = nil
        transition(to: newState)
        pendingRelease = nil
    }

    private func transition(to newState: DockState) {
        let isSubmitRunning = runningIsSubmit && animator.isRunning

        let context = DockTransitionContext(
            currentState: dockState,
            layoutStatus: layoutStatus,
            runningFinalState: animator.isRunning ? animator.sequence?.finalState : nil,
            runningIsSubmit: isSubmitRunning,
            newState: newState
        )

        execute(DockTransitionPlanner.plan(for: context), newState: newState)
    }

    private var layoutStatus: DockLayoutStatus {
        if geometry == nil { return .awaitingBounds }

        return hasStarted ? .laidOut : .firstBounds
    }

    private func execute(_ plan: DockTransitionPlan, newState: DockState) {
        if !hasStarted, plan == .launch || plan == .rest {
            guard LaunchIntro.shared.isFinished else {
                awaitLaunchIntro(thenEnter: newState)

                return
            }

            adoptWarmupKeyboardHeight()
        }

        guard let geometry else {
            pendingState = newState

            return
        }

        let reduceMotion = UIAccessibility.isReduceMotionEnabled

        switch plan {
        case .storePending, .absorb, .deferUntilSubmitEnds:
            break
        case .launch, .rest, .submit, .transition, .retarget:
            reclaimSheetFromKeyboard()
        }

        switch plan {
        case .storePending:
            pendingState = newState
        case .launch:
            markStarted()
            rest(at: .collapsed, focusesField: false)
            performAction(.requestState(.search), forcesAsync: true)
        case .rest:
            markStarted()
            rest(at: newState, focusesField: newState.keepsSearchFieldFocused)
        case .absorb:
            deferredState = nil
            enter(newState)
        case .submit:
            let submit = DockTimeline.submit(
                from: currentFrame(),
                geometry: geometry,
                reduceMotion: reduceMotion,
                content: trailingContent
            )

            start(submit, entering: newState)
        case .transition:
            let sequence: DockSequence
            if let release = pendingRelease, release.target == newState {
                sequence = DockTimeline.release(
                    from: currentFrame(),
                    to: newState,
                    fromState: release.startState,
                    geometry: geometry,
                    fingerVelocity: release.fingerVelocity,
                    reduceMotion: reduceMotion,
                    content: trailingContent
                )
            } else {
                sequence = DockTimeline.transition(
                    from: currentFrame(),
                    fromState: dockState,
                    to: newState,
                    geometry: geometry,
                    reduceMotion: reduceMotion,
                    content: trailingContent
                )
            }

            start(sequence, entering: newState)
        case .retarget(let builder):
            retarget(with: builder, to: newState, geometry: geometry, reduceMotion: reduceMotion)
        case .deferUntilSubmitEnds:
            deferredState = newState
        }
    }

    private func retarget(
        with builder: DockTransitionBuilder,
        to newState: DockState,
        geometry: DockGeometry,
        reduceMotion: Bool
    ) {
        guard let running = animator.sequence else { return }

        let elapsed = animator.elapsed
        let pruned = running.pruned(before: elapsed)
        let from = maskedCover(pruned.frame(at: elapsed))
        let next: DockSequence
        switch builder {
        case .submit:
            next = DockTimeline.submit(
                from: from, geometry: geometry, reduceMotion: reduceMotion, content: trailingContent)
        case .transition:
            next = DockTimeline.transition(
                from: from,
                fromState: running.finalState,
                to: newState,
                geometry: geometry,
                reduceMotion: reduceMotion,
                content: trailingContent
            )
        }

        start(
            pruned.retargeted(at: elapsed, with: next),
            elapsedOffset: elapsed,
            timeBase: .continuing(origin: animator.origin),
            entering: newState
        )
    }

    private func start(
        _ sequence: DockSequence,
        elapsedOffset: Double = 0,
        timeBase: DockTimeBase = .startingNow,
        entering state: DockState
    ) {
        guard let geometry else { return }

        let isSubmit = state == .submittingSearch
        enter(state)
        activateBodies(shownIn: sequence.finalFrame)
        progressModel.cornerRadius = CGFloat(sequence.finalFrame[.sheetCornerRadius])
        dockState = sequence.finalState
        runningIsSubmit = isSubmit

        if isSubmit && isCoverVisible {
            coverChannelsLive = true
        }

        submitEndScheduler.cancelAll()
        let lead = DockKeyboardHandoff.lead(of: sequence.actions, timeBase: timeBase, isSubmit: isSubmit)
        let caughtHide = lead.unfocusesFirst ? unfocusCatchingKeyboardHide() : nil

        animator.commit(
            sequence,
            elapsedOffset: elapsedOffset,
            timeBase: timeBase,
            geometry: geometry,
            targets: layerTargets()
        )

        if let caughtHide {
            handSheetToHidingKeyboard(caughtHide)
        }

        panRecognizer.isEnabled = !isSubmit
        unfiredActions = lead.remaining
        let origin = animator.origin
        clock.run(lead.remaining, origin: origin) { [weak self] action in
            self?.performAction(action, forcesAsync: false)
        }

        if isSubmit {
            submitEndScheduler.schedule(at: origin + sequence.duration) { [weak self] in
                self?.finishSubmit()
            }
        }
    }

    private func rest(at state: DockState, focusesField: Bool) {
        guard let geometry else { return }

        clock.cancel()
        submitEndScheduler.cancelAll()
        unfiredActions = []
        runningIsSubmit = false
        deferredState = nil
        panRecognizer.isEnabled = true

        let frame = DockLayout.frame(
            for: state,
            geometry: geometry,
            carryingCoverFrom: currentFrame(),
            content: trailingContent
        )

        enter(state)
        dockState = state
        setBodies(activeIn: frame)
        progressModel.cornerRadius = CGFloat(frame[.sheetCornerRadius])
        animator.present(frame, geometry: geometry, targets: layerTargets())
        renderTrailingContent(fadeOffset: 0, animatesIncognito: false)

        if focusesField {
            searchField?.focus()
        }
    }

    private var trailingContent: DockTrailingContent {
        guard let inputs else { return .empty }

        let cluster = rootView.sheet.topRow.trailingCluster

        return DockTrailingContent(
            hasText: !inputs.text.isEmpty,
            incognitoLabelShare: cluster.incognitoLabelShare(isIncognitoActive: inputs.isIncognitoActive)
        )
    }

    private func syncTrailingContent(animated: Bool) {
        guard let inputs else { return }

        let animatesIncognito =
            animated
            && inputs.isIncognitoActive != rootView.sheet.topRow.trailingCluster.isIncognitoActive
            && !UIAccessibility.isReduceMotionEnabled
        let fadeOffset = shiftTrailingContent()
        renderTrailingContent(fadeOffset: fadeOffset, animatesIncognito: animatesIncognito)
    }

    private func shiftTrailingContent() -> Double {
        guard let geometry, hasStarted, pan == nil, let current = animator.currentFrame else { return 0 }

        let running = animator.isRunning ? animator.sequence : nil

        let target = DockLayout.frame(
            for: dockState, geometry: geometry, carryingCoverFrom: nil, content: trailingContent)

        let shift = DockLayout.trailingContentShift(from: running?.finalFrame ?? current, to: target)
        guard !shift.isEmpty else { return 0 }

        let shifted = current.offsetting(shift)

        if let running {
            animator.commit(
                running.offsetting(shift),
                elapsedOffset: animator.elapsed,
                timeBase: .continuing(origin: animator.origin),
                geometry: geometry,
                targets: layerTargets()
            )
        } else {
            animator.present(maskedCover(shifted), geometry: geometry, targets: layerTargets())
        }

        let before = DockAppearance.make(frame: current, geometry: geometry)
        let after = DockAppearance.make(frame: shifted, geometry: geometry)

        return after[.searchTextEncroachment] - before[.searchTextEncroachment]
    }

    private func renderTrailingContent(fadeOffset: Double, animatesIncognito: Bool) {
        guard let inputs else { return }

        let editingFieldWidth =
            geometry.map {
                DockTopRowLayout.fieldLimit(for: dockState, geometry: $0, content: trailingContent).visibleWidth
            } ?? 0

        rootView.sheet.topRow.applyTrailingContent(
            isIncognitoActive: inputs.isIncognitoActive,
            editingFieldWidth: CGFloat(editingFieldWidth),
            fadeOffset: CGFloat(fadeOffset),
            animatesIncognito: animatesIncognito
        )
    }

    private func awaitLaunchIntro(thenEnter state: DockState) {
        pendingState = state

        guard !isAwaitingLaunchIntro else { return }

        isAwaitingLaunchIntro = true
        LaunchIntro.shared.whenFinished { [weak self] in
            guard let self else { return }

            isAwaitingLaunchIntro = false

            guard let pendingState else { return }

            self.pendingState = nil
            handleStateChange(to: pendingState)
        }
    }

    private func markStarted() {
        hasStarted = true
        rootView.isHidden = false
    }

    private func finishSubmit() {
        runningIsSubmit = false
        panRecognizer.isEnabled = true

        guard let deferred = deferredState else { return }

        deferredState = nil

        let context = DockTransitionContext(
            currentState: dockState,
            layoutStatus: .laidOut,
            runningFinalState: nil,
            runningIsSubmit: false,
            newState: deferred
        )

        execute(DockTransitionPlanner.plan(for: context), newState: deferred)
    }

    private func enter(_ state: DockState) {
        if hostedModel.state != state {
            hostedModel.state = state
        }

        let focus = DockVoiceOver.focus(from: rootView.state, to: state)

        rootView.state = state
        updateInteraction(for: state)

        if let focus {
            announce(focus)
        }
    }

    private func announce(_ focus: DockVoiceOverFocus) {
        guard UIAccessibility.isVoiceOverRunning else { return }

        let notification: UIAccessibility.Notification = focus == .collapsedControls ? .layoutChanged : .screenChanged

        DispatchQueue.main.async { [weak self] in
            guard let self, let element = voiceOverElement(for: focus) else { return }

            UIAccessibility.post(notification: notification, argument: element)
        }
    }

    private func voiceOverElement(for focus: DockVoiceOverFocus) -> UIView? {
        switch focus {
        case .searchField:
            rootView.sheet.topRow.searchField
        case .body(let body):
            bodyHosts[body]?.view
        case .collapsedControls:
            collapsedControlsHost?.view
        }
    }

    private func updateInteraction(for state: DockState) {
        rootView.sheet.topRow.isSearchRowInteractive = DockLayout.isExpanded(state)
        setReachable(collapsedControlsHost?.view, !DockLayout.isExpanded(state))
        setReachable(bodyHosts[.suggestions]?.view, state == .search)
        setReachable(bodyHosts[.settings]?.view, state == .browserSettings || state == .siteSettings)
        setReachable(bodyHosts[.knowledge]?.view, state == .knowledge)
    }

    private func setReachable(_ view: UIView?, _ isReachable: Bool) {
        view?.isUserInteractionEnabled = isReachable
        view?.accessibilityElementsHidden = !isReachable
    }

    private func activateBodies(shownIn frame: DockFrame) {
        for body in DockBody.allCases where frame[body.alphaChannel] > 0 && hostedModel.isActive[body] != true {
            hostedModel.isActive[body] = true
        }
    }

    private func setBodies(activeIn frame: DockFrame) {
        for body in DockBody.allCases {
            let isActive = frame[body.alphaChannel] > 0
            if hostedModel.isActive[body, default: false] != isActive {
                hostedModel.isActive[body] = isActive
            }
        }
    }

    private func currentFrame() -> DockFrame {
        maskedCover(animator.currentFrame ?? DockFrame([:]))
    }

    private func maskedCover(_ frame: DockFrame) -> DockFrame {
        guard !coverChannelsLive else { return frame }

        var masked = frame

        for channel in DockChannel.coverChannels {
            masked[channel] = 0
        }

        return masked
    }

    private func layerTargets() -> [DockProperty: [DockLayerTarget]] {
        let sheet = rootView.sheet
        let surface = sheet.surface

        var targets: [DockProperty: [DockLayerTarget]] = [
            .backdropAlpha: [.opacity(of: rootView.backdrop.layer)],
            .sheetY: [.translationY(of: sheet.layer)],
            .sheetCornerRadius: [
                .cornerRadius(of: surface.effectView.layer),
                .cornerRadius(of: surface.strokeView.layer)
            ],
            .surfaceMaskAlpha: [
                .opacity(of: surface.maskContainer.layer),
                .opacity(of: surface.strokeView.layer)
            ],
            .coverY: [.translationY(of: rootView.cover.layer)],
            .coverDarkness: [.opacity(of: rootView.cover.darknessOverlay.layer)]
        ]

        for body in DockBody.allCases {
            guard let host = bodyHosts[body] else { continue }

            targets[body.alphaProperty] = [.opacity(of: host.view.layer)]
        }

        if let collapsedControlsHost {
            targets[.collapsedControlsAlpha] = [.opacity(of: collapsedControlsHost.view.layer)]
        }

        if keyboardSheetAnimator != nil {
            targets[.sheetY] = nil
        }

        return targets.merging(sheet.topRow.layerTargets()) { sheetTargets, rowTargets in sheetTargets + rowTargets }
    }

    private func performAction(_ action: DockAction, forcesAsync: Bool) {
        if let index = unfiredActions.firstIndex(where: { $0.action == action }) {
            unfiredActions.remove(at: index)
        }

        DockSignposts.actionPerformed(action)

        switch action {
        case .focusField:
            searchField?.focus()
        case .unfocusField:
            searchField?.unfocus()
        case .requestState(let state):
            deliver(forcesAsync: forcesAsync) { callbacks in callbacks.onRequestState(state) }
        case .submitSwap:
            deliver(forcesAsync: forcesAsync) { callbacks in callbacks.onSubmitSwap() }
        case .haptic(let haptic):
            callbackRelay.callbacks.onHaptic(haptic)
        case .deactivateBody(let body):
            if hostedModel.isActive[body] != false {
                hostedModel.isActive[body] = false
            }
        }
    }

    private func deliver(forcesAsync: Bool, _ call: @escaping (DockCallbacks) -> Void) {
        guard isApplying || forcesAsync else {
            call(callbackRelay.callbacks)

            return
        }

        DispatchQueue.main.async { [weak self] in
            guard let callbacks = self?.callbackRelay.callbacks else { return }

            call(callbacks)
        }
    }
}

extension DockViewController {
    private func recordKeyboardHeight(from notification: Notification) {
        guard dockState == .search,
            let endFrame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
        else { return }

        recordKeyboardHeight(screenFrame: endFrame)
    }

    private func adoptWarmupKeyboardHeight() {
        let rememberedHeight = Int(keyboardHeight ?? 0)

        if let warmupFrame = KeyboardWarmup.shared.keyboardEndFrame {
            recordKeyboardHeight(screenFrame: warmupFrame)
        }

        let launchHeight = Int(keyboardHeight ?? 0)

        Self.keyboardLogger.info(
            "launch keyboard height \(launchHeight, privacy: .public), remembered \(rememberedHeight, privacy: .public)"
        )
    }

    private func recordKeyboardHeight(screenFrame endFrame: CGRect) {
        guard let screenSpace = view.window?.screen.coordinateSpace else { return }

        let localFrame = view.convert(endFrame, from: screenSpace)

        let overlap = DockKeyboardHandoff.keyboardOverlap(
            keyboardTop: Double(localFrame.minY),
            viewBottom: Double(view.bounds.maxY)
        )

        keyboardHeight = overlap > 0 ? overlap : nil
        geometry?.keyboardHeight = keyboardHeight

        rootView.sheet.adoptKeyboardHeight(
            keyboardHeight,
            suggestionsHaveInput: inputs.map(Self.suggestionsHaveInput) ?? false
        )

        keyboardMemory.remember(height: overlap)
        Self.keyboardLogger.info("keyboard height measured \(Int(overlap), privacy: .public)")
    }

    private func handSheetToKeyboard(
        _ notification: Notification,
        planMove: (DockSequence, Double, DockGeometry, Bool) -> DockSheetMove?
    ) {
        guard keyboardSheetAnimator == nil, pan == nil, !UIAccessibility.isReduceMotionEnabled,
            let geometry, animator.isRunning, let running = animator.sequence,
            let keyboardAnimation = DockKeyboardAnimation(
                userInfo: notification.userInfo ?? [:],
                durationKey: UIResponder.keyboardAnimationDurationUserInfoKey
            )
        else { return }

        let elapsed = animator.elapsed
        guard let move = planMove(running, elapsed, geometry, runningIsSubmit) else { return }

        let followed = running.replacingMotion(
            of: .sheetVisibleHeight, from: elapsed, to: move.to, curve: keyboardCurve)

        let startY = DockAppearance.make(frame: running.frame(at: elapsed), geometry: geometry)[.sheetY]
        let targetY = DockAppearance.make(frame: followed.finalFrame, geometry: geometry)[.sheetY]
        let sheet = rootView.sheet
        UIView.performWithoutAnimation {
            sheet.transform = CGAffineTransform(translationX: 0, y: CGFloat(startY))
        }

        let sheetAnimator = UIViewPropertyAnimator(
            duration: keyboardAnimation.duration,
            timingParameters: Self.timingParameters(for: keyboardCurve)
        )

        sheetAnimator.addAnimations {
            sheet.transform = CGAffineTransform(translationX: 0, y: CGFloat(targetY))
        }
        sheetAnimator.addCompletion { [weak self, weak sheetAnimator] _ in
            guard let self, let sheetAnimator, sheetAnimator === keyboardSheetAnimator else { return }

            finishKeyboardSheet()
        }
        keyboardSheetAnimator = sheetAnimator
        sheetAnimator.startAnimation()

        animator.commit(
            followed,
            elapsedOffset: elapsed,
            timeBase: .continuing(origin: animator.origin),
            geometry: geometry,
            targets: layerTargets()
        )
    }

    private static func timingParameters(for curve: DockCurve) -> UITimingCurveProvider {
        switch curve {
        case .physicalSpring(let spring):
            UISpringTimingParameters(
                mass: spring.mass,
                stiffness: spring.stiffness,
                damping: spring.damping,
                initialVelocity: CGVector(dx: 0, dy: spring.initialVelocity)
            )
        case .bezier(let x1, let y1, let x2, let y2, _):
            UICubicTimingParameters(controlPoint1: CGPoint(x: x1, y: y1), controlPoint2: CGPoint(x: x2, y: y2))
        case .spring, .instant:
            UICubicTimingParameters(animationCurve: .easeInOut)
        }
    }

    private func finishKeyboardSheet() {
        keyboardSheetAnimator = nil

        guard let geometry, animator.isRunning, let running = animator.sequence else { return }

        let elapsed = animator.elapsed

        animator.commit(
            running.replacingMotion(
                of: .sheetVisibleHeight,
                from: elapsed,
                to: running.finalFrame[.sheetVisibleHeight],
                curve: .instant
            ),
            elapsedOffset: elapsed,
            timeBase: .continuing(origin: animator.origin),
            geometry: geometry,
            targets: layerTargets()
        )
    }

    private func reclaimSheetFromKeyboard() {
        guard let sheetAnimator = keyboardSheetAnimator, let geometry else { return }

        keyboardSheetAnimator = nil
        let current = animator.currentFrame ?? DockFrame([:])
        sheetAnimator.stopAnimation(true)

        let height = DockKeyboardHandoff.visibleHeight(
            sheetY: Double(rootView.sheet.transform.ty),
            dockOffset: current[.dockOffset],
            screenHeight: geometry.screenHeight
        )

        if animator.isRunning, let running = animator.sequence {
            let elapsed = animator.elapsed

            animator.commit(
                running.replacingMotion(of: .sheetVisibleHeight, from: elapsed, to: height, curve: .instant),
                elapsedOffset: elapsed,
                timeBase: .continuing(origin: animator.origin),
                geometry: geometry,
                targets: layerTargets()
            )
        } else {
            var frame = current
            frame[.sheetVisibleHeight] = height
            animator.present(frame, geometry: geometry, targets: layerTargets())
        }
    }

    private func resizeRestingSheet(from previousHeight: Double?) {
        guard let geometry, hasStarted, dockState == .search, inputs?.state == .search,
            geometry.keyboardHeight != previousHeight,
            pan == nil, keyboardSheetAnimator == nil, !animator.isRunning
        else { return }

        let resize = DockTimeline.keyboardResize(
            from: currentFrame(),
            geometry: geometry,
            reduceMotion: UIAccessibility.isReduceMotionEnabled,
            content: trailingContent
        )
        guard !resize.segments.isEmpty else { return }

        start(resize, entering: .search)
    }
}

private struct DockPendingRelease {
    let target: DockState
    let startState: DockState
    let fingerVelocity: Double
}

private struct DockPanSession {
    let startFrame: DockFrame
    let startState: DockState
    var hasDismissedKeyboard = false

    var isExpanded: Bool {
        DockLayout.isExpanded(startState)
    }

    func expandedHeight(geometry: DockGeometry) -> Double {
        DockLayout.sheetHeight(for: isExpanded ? startState : .search, geometry: geometry)
    }
}

extension DockViewController {
    @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
        let translation = Double(recognizer.translation(in: rootView).y)

        switch recognizer.state {
        case .began, .changed:
            if pan == nil {
                guard abs(translation) >= DockPan.minimumDistance else { return }

                beginPan()
            }

            updatePan(translation: translation)
        case .ended:
            endPan(translation: translation, velocity: Double(recognizer.velocity(in: rootView).y))
        case .cancelled, .failed:
            endPan(translation: 0, velocity: 0)
        default:
            break
        }
    }

    private func beginPan() {
        guard let geometry else { return }

        reclaimSheetFromKeyboard()
        clock.cancel()
        let leftovers = DockInterruption.pan.deliverableActions(from: unfiredActions)
        unfiredActions = []
        let frame = currentFrame()
        animator.present(frame, geometry: geometry, targets: layerTargets())
        setBodies(activeIn: frame)
        pendingRelease = nil
        pan = DockPanSession(startFrame: frame, startState: dockState)

        for action in leftovers {
            performAction(action, forcesAsync: true)
        }
    }

    private func updatePan(translation: Double) {
        guard var session = pan, let geometry else { return }

        let expandedHeight = session.expandedHeight(geometry: geometry)
        let start = session.startFrame
        let startHeight = start[.sheetVisibleHeight]

        let visibleHeight = DockPan.visibleHeight(
            translation: translation,
            startHeight: startHeight,
            isExpanded: session.isExpanded,
            expandedHeight: expandedHeight
        )

        var frame = start
        frame[.sheetVisibleHeight] = visibleHeight

        frame[.sheetCornerRadius] = DockPan.cornerRadius(
            visibleHeight: visibleHeight,
            startHeight: startHeight,
            startCornerRadius: start[.sheetCornerRadius],
            expandedHeight: expandedHeight
        )

        frame[.pillProgress] = DockPan.progress(
            visibleHeight: visibleHeight,
            startHeight: startHeight,
            startProgress: start[.pillProgress],
            expandedHeight: expandedHeight
        )

        if session.isExpanded && translation > 0 {
            frame[.pillWidthProgress] = DockPan.progress(
                visibleHeight: visibleHeight,
                startHeight: startHeight,
                startProgress: start[.pillWidthProgress],
                expandedHeight: expandedHeight
            )
        }

        animator.present(frame, geometry: geometry, targets: layerTargets())

        if !session.hasDismissedKeyboard && DockPan.dismissesKeyboard(translation: translation) {
            session.hasDismissedKeyboard = true
            searchField?.unfocus()
        }

        pan = session
    }

    private func endPan(translation: Double, velocity: Double) {
        guard let session = pan, let geometry else { return }

        pan = nil
        let expands = DockPan.shouldExpand(translation: translation, velocity: velocity, isExpanded: session.isExpanded)
        let target = DockPan.releaseTarget(startState: session.startState, expands: expands, appState: inputs?.state)

        if !session.isExpanded && expands {
            callbackRelay.callbacks.onTextChange("")
        }

        guard target == session.startState || inputs?.state == target else {
            pendingRelease = DockPendingRelease(
                target: target, startState: session.startState, fingerVelocity: velocity)

            performAction(.requestState(target), forcesAsync: false)

            return
        }

        let sequence = DockTimeline.release(
            from: currentFrame(),
            to: target,
            fromState: session.startState,
            geometry: geometry,
            fingerVelocity: velocity,
            reduceMotion: UIAccessibility.isReduceMotionEnabled,
            content: trailingContent
        )

        start(sequence, entering: target)
    }

    private func cancelPan() {
        guard pan != nil else { return }

        pan = nil
        panRecognizer.isEnabled = false
        panRecognizer.isEnabled = true
    }
}

extension DockViewController {
    func pageScrolled(to offset: Double, by delta: Double, maxOffset: Double, isDragging: Bool) {
        guard let geometry, hasStarted, pan == nil, dockState == .collapsed || dockState == .hidden else {
            scrollScrub = nil

            return
        }

        if scrollScrub == nil && isDragging {
            beginScrollScrub(geometry: geometry)
        }

        guard let scrub = scrollScrub else {
            revealNearTop(offset: offset)

            return
        }

        let next = scrub.scrolled(to: offset, by: delta, maxOffset: maxOffset)
        scrollScrub = next

        guard next != scrub else { return }

        let frame = next.frame(geometry: geometry, carryingCoverFrom: currentFrame(), content: trailingContent)
        animator.present(frame, geometry: geometry, targets: layerTargets())
    }

    func pageReleased(velocity: Double, at offset: Double) {
        guard let scrub = scrollScrub, let geometry else { return }

        scrollScrub = nil
        let target = scrub.released(pageVelocity: velocity, at: offset)
        let startState = dockState
        guard target == startState || inputs?.state == target else {
            pendingRelease = DockPendingRelease(target: target, startState: startState, fingerVelocity: velocity)
            performAction(.requestState(target), forcesAsync: false)

            return
        }

        let sequence = DockTimeline.release(
            from: currentFrame(),
            to: target,
            fromState: startState,
            geometry: geometry,
            fingerVelocity: velocity,
            reduceMotion: UIAccessibility.isReduceMotionEnabled,
            content: trailingContent
        )

        start(sequence, entering: target)
    }

    private func beginScrollScrub(geometry: DockGeometry) {
        let frame = currentFrame()

        let resting = DockLayout.frame(
            for: dockState, geometry: geometry, carryingCoverFrom: frame, content: trailingContent)
        guard DockScrollHide.isStripMotion(from: frame, to: resting) else { return }

        clock.cancel()
        let leftovers = DockInterruption.pan.deliverableActions(from: unfiredActions)
        unfiredActions = []
        animator.present(frame, geometry: geometry, targets: layerTargets())
        setBodies(activeIn: frame)
        pendingRelease = nil
        scrollScrub = DockScrollHide(visibleHeight: frame[.sheetVisibleHeight])

        for action in leftovers {
            performAction(action, forcesAsync: true)
        }
    }

    private func revealNearTop(offset: Double) {
        guard offset < DockScrollHide.revealZone, dockState == .hidden, inputs?.state == .hidden else { return }

        performAction(.requestState(.collapsed), forcesAsync: false)
    }
}

private extension DockBody {
    var alphaProperty: DockProperty {
        switch self {
        case .suggestions: .suggestionsAlpha
        case .settings: .settingsAlpha
        case .knowledge: .knowledgeAlpha
        }
    }
}
