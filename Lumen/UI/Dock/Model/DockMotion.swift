import Foundation

nonisolated struct DockKeyframes: Equatable, Sendable {
    let begin: Double
    let duration: Double
    let keyTimes: [Double]
    let offsets: [Double]
}

nonisolated enum DockMotion {
    static let samplesPerSecond: Double = 120

    private static let negligibleOffset = 1e-9

    private struct Sample {
        let time: Double
        let evaluationTime: Double
        let rank: Int
    }

    static func keyframes(
        sequence: DockSequence,
        geometry: DockGeometry,
        from elapsed: Double
    ) -> [DockProperty: DockKeyframes] {
        let window = sequence.duration - elapsed
        guard window > 0 else { return [:] }

        let samples = sampleTimes(sequence: sequence, from: elapsed)
        let appearances = samples.map {
            DockAppearance.make(frame: sequence.frame(at: $0.evaluationTime), geometry: geometry)
        }
        let final = DockAppearance.make(frame: sequence.finalFrame, geometry: geometry)
        let keyTimes = normalizedKeyTimes(of: samples, from: elapsed, window: window)
        var result: [DockProperty: DockKeyframes] = [:]

        for property in DockProperty.allCases {
            var offsets = appearances.map { $0[property] - final[property] }
            offsets[offsets.count - 1] = 0

            guard offsets.contains(where: { abs($0) > negligibleOffset }) else { continue }

            result[property] = DockKeyframes(begin: elapsed, duration: window, keyTimes: keyTimes, offsets: offsets)
        }

        return result
    }

    private static func normalizedKeyTimes(of samples: [Sample], from elapsed: Double, window: Double) -> [Double] {
        var keyTimes = samples.map { ($0.time - elapsed) / window }
        keyTimes[0] = 0
        keyTimes[keyTimes.count - 1] = 1

        return keyTimes
    }

    private static func sampleTimes(sequence: DockSequence, from elapsed: Double) -> [Sample] {
        let duration = sequence.duration
        let window = duration - elapsed
        let intervals = Int((window * samplesPerSecond).rounded(.up))
        let jumpTimes = interiorInstantTimes(sequence: sequence, from: elapsed)
        let grid = (0...intervals).map { Double($0) / Double(intervals) * window + elapsed }
        let keptGrid = grid.enumerated().filter { index, time in
            index == 0 || index == intervals || !jumpTimes.contains { abs($0 - time) < negligibleOffset }
        }
        let gridSamples = keptGrid.map { index, time in
            Sample(time: index == intervals ? duration : time, evaluationTime: time, rank: 0)
        }
        let jumpSamples = jumpTimes.flatMap {
            [
                Sample(time: $0, evaluationTime: $0.nextDown, rank: 0),
                Sample(time: $0, evaluationTime: $0, rank: 1)
            ]
        }

        return (gridSamples + jumpSamples).sorted { ($0.time, $0.rank) < ($1.time, $1.rank) }
    }

    private static func interiorInstantTimes(sequence: DockSequence, from elapsed: Double) -> [Double] {
        let times = sequence.segments
            .filter { $0.curve == .instant && $0.start > elapsed && $0.start < sequence.duration }
            .map(\.start)

        return Array(Set(times)).sorted()
    }
}
