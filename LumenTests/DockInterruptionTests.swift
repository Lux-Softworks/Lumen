import Testing
@testable import Lumen

struct DockInterruptionTests {
    @Test func panDropsFocusBecauseTheDragDismissesTheKeyboard() {
        let leftovers = [DockTimedAction(offset: 0, action: .focusField)]
        #expect(DockInterruption.pan.deliverableActions(from: leftovers).isEmpty)
    }

    @Test func panStillDeliversUnfocusAndSubmitSwap() {
        let leftovers = [
            DockTimedAction(offset: 0, action: .unfocusField),
            DockTimedAction(offset: 0.3, action: .submitSwap)
        ]

        #expect(DockInterruption.pan.deliverableActions(from: leftovers) == [.unfocusField, .submitSwap])
    }

    @Test func sizeChangeDeliversFocusUnfocusAndSubmitSwapInOrder() {
        let leftovers = [
            DockTimedAction(offset: 0.42, action: .focusField),
            DockTimedAction(offset: 0.5, action: .unfocusField),
            DockTimedAction(offset: 0.6, action: .submitSwap)
        ]

        let delivered = DockInterruption.sizeChange.deliverableActions(from: leftovers)
        #expect(delivered == [.focusField, .unfocusField, .submitSwap])
    }

    @Test func panDropsHapticsAndBodyDeactivation() {
        let leftovers = [
            DockTimedAction(offset: 0, action: .haptic(.snap)),
            DockTimedAction(offset: 0.3, action: .deactivateBody(.settings))
        ]

        #expect(DockInterruption.pan.deliverableActions(from: leftovers).isEmpty)
    }

    @Test func sizeChangeDropsHapticsAndBodyDeactivation() {
        let leftovers = [
            DockTimedAction(offset: 0, action: .haptic(.soft)),
            DockTimedAction(offset: 0.3, action: .deactivateBody(.knowledge))
        ]

        #expect(DockInterruption.sizeChange.deliverableActions(from: leftovers).isEmpty)
    }
}
