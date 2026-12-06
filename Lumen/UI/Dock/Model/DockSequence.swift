import Foundation

nonisolated enum DockBody: CaseIterable, Hashable, Sendable {
    case suggestions, settings, knowledge

    var alphaChannel: DockChannel {
        switch self {
        case .suggestions: .suggestionsAlpha
        case .settings: .settingsAlpha
        case .knowledge: .knowledgeAlpha
        }
    }
}

nonisolated struct DockSegment: Equatable, Sendable {
    let channel: DockChannel
    let start: Double
    let target: Double
    let curve: DockCurve
}

nonisolated enum DockAction: Equatable, Sendable {
    case focusField, unfocusField, requestState(BottomBarState), submitSwap
    case haptic(DockHaptic), deactivateBody(DockBody)
}

nonisolated struct DockTimedAction: Equatable, Sendable {
    let offset: Double
    let action: DockAction
}

nonisolated struct DockSequence: Equatable, Sendable {
    let start: DockFrame
    let segments: [DockSegment]
    let actions: [DockTimedAction]
    let finalState: BottomBarState

    func frame(at elapsed: Double) -> DockFrame {
        var frame = start
        
        for channel in DockChannel.allCases {
            frame[channel] = value(of: channel, at: elapsed)
        }
        
        return frame
    }

    var finalFrame: DockFrame {
        var frame = start
        
        for segment in segments {
            frame[segment.channel] = segment.target
        }
        
        return frame
    }

    var duration: Double {
        let segmentEnds = segments.map { $0.start + $0.curve.settleDuration }
        let actionOffsets = actions.map(\.offset)
        
        return (segmentEnds + actionOffsets).max() ?? 0
    }

    func offsetting(_ deltas: [DockChannel: Double]) -> DockSequence {
        let offsetSegments = segments.map {
            DockSegment(
                channel: $0.channel,
                start: $0.start,
                target: $0.target + deltas[$0.channel, default: 0],
                curve: $0.curve
            )
        }
        
        return DockSequence(
            start: start.offsetting(deltas),
            segments: offsetSegments,
            actions: actions,
            finalState: finalState
        )
    }

    func retargeted(at elapsed: Double, with next: DockSequence) -> DockSequence {
        let shifted = next.segments.map {
            DockSegment(channel: $0.channel, start: $0.start + elapsed, target: $0.target, curve: $0.curve)
        }
        let movedByNext = Set(next.segments.map(\.channel))
        let ownFinalFrame = finalFrame
        let nextFinalFrame = next.finalFrame
        let freezes = DockChannel.allCases
            .filter { !movedByNext.contains($0) && ownFinalFrame[$0] != nextFinalFrame[$0] }
            .map { DockSegment(channel: $0, start: elapsed, target: nextFinalFrame[$0], curve: .instant) }
        let shiftedActions = next.actions.map {
            DockTimedAction(offset: $0.offset + elapsed, action: $0.action)
        }
        return DockSequence(
            start: start,
            segments: segments + shifted + freezes,
            actions: shiftedActions,
            finalState: next.finalState
        )
    }

    func replacingMotion(
        of channel: DockChannel,
        from elapsed: Double,
        to target: Double,
        curve: DockCurve
    ) -> DockSequence {
        let earlier = segments.filter { $0.channel != channel || $0.start <= elapsed }
        let pin = DockSegment(channel: channel, start: elapsed, target: value(of: channel, at: elapsed), curve: .instant)
        let move = DockSegment(channel: channel, start: elapsed, target: target, curve: curve)
        return DockSequence(start: start, segments: earlier + [pin, move], actions: actions, finalState: finalState)
    }

    func pruned(before elapsed: Double) -> DockSequence {
        var prunedStart = start
        var droppedIndices = Set<Int>()
        for channel in DockChannel.allCases {
            let indices = segments.indices.filter { segments[$0].channel == channel }
            var remaining = indices[...]
            if let instantIndex = indices.last(where: { isSettledInstant(segments[$0], by: elapsed) }) {
                prunedStart[channel] = segments[instantIndex].target
                remaining = indices.drop { $0 <= instantIndex }
                droppedIndices.formUnion(indices.filter { $0 <= instantIndex })
            }
            let settledPrefix = remaining.prefix { isSettled(segments[$0], by: elapsed) }
            if let lastFolded = settledPrefix.last {
                prunedStart[channel] = segments[lastFolded].target
                droppedIndices.formUnion(settledPrefix)
            }
        }
        let keptSegments = segments.indices
            .filter { !droppedIndices.contains($0) }
            .map { segments[$0] }
        return DockSequence(start: prunedStart, segments: keptSegments, actions: actions, finalState: finalState)
    }

    private func isSettledInstant(_ segment: DockSegment, by elapsed: Double) -> Bool {
        segment.curve == .instant && segment.start <= elapsed
    }

    private func isSettled(_ segment: DockSegment, by elapsed: Double) -> Bool {
        segment.start + segment.curve.settleDuration <= elapsed
    }

    private func value(of channel: DockChannel, at elapsed: Double) -> Double {
        let channelSegments = segments.filter { $0.channel == channel }
        var base = start[channel]
        var summed = channelSegments[...]
        if let instantIndex = channelSegments.lastIndex(where: { isSettledInstant($0, by: elapsed) }) {
            base = channelSegments[instantIndex].target
            summed = channelSegments[(instantIndex + 1)...]
        }
        var previousTarget = base
        var value = base
        for segment in summed {
            value += (segment.target - previousTarget) * segment.curve.progress(at: elapsed - segment.start)
            previousTarget = segment.target
        }
        return value
    }
}
