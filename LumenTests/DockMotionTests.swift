import Testing
@testable import Lumen

struct DockMotionTests {
    nonisolated static let phoneGeometry = DockGeometry(screenWidth: 393, screenHeight: 852, magGlassSize: 19)

    private static func frame(for state: BottomBarState) -> DockFrame {
        DockLayout.frame(for: state, geometry: phoneGeometry, carryingCoverFrom: nil)
    }

    private static func transition(
        _ fromState: BottomBarState,
        to toState: BottomBarState,
        reduceMotion: Bool = false
    ) -> DockSequence {
        DockTimeline.transition(
            from: frame(for: fromState),
            fromState: fromState,
            to: toState,
            geometry: phoneGeometry,
            reduceMotion: reduceMotion
        )
    }

    private static func appearance(of frame: DockFrame) -> DockAppearance {
        DockAppearance.make(frame: frame, geometry: phoneGeometry)
    }

    private static func keyframes(
        _ property: DockProperty,
        _ sequence: DockSequence,
        from elapsed: Double = 0
    ) -> DockKeyframes? {
        DockMotion.keyframes(sequence: sequence, geometry: phoneGeometry, from: elapsed)[property]
    }

    @Test func keyframesEndAtZeroOffset() {
        let sequence = Self.transition(.collapsed, to: .search)
        let batched = DockMotion.keyframes(sequence: sequence, geometry: Self.phoneGeometry, from: 0)

        #expect(!batched.isEmpty)
        for keyframes in batched.values {
            #expect(keyframes.offsets.last == 0)
        }
    }

    @Test func keyframesSampleAtOneHundredTwentyPerSecond() {
        let sequence = Self.transition(.collapsed, to: .search)

        #expect(Self.keyframes(.sheetY, sequence)?.offsets.count == 89)
    }

    @Test func firstOffsetIsStartMinusFinal() throws {
        let sequence = Self.transition(.collapsed, to: .search)
        let keyframes = try #require(Self.keyframes(.sheetY, sequence))

        #expect(abs(keyframes.offsets[0] - ((852 - 80) - (852 - 570.84))) < 1e-9)
    }

    @Test func unchangedPropertyHasNoKeyframes() {
        let sequence = Self.transition(.collapsed, to: .search)

        #expect(Self.keyframes(.coverY, sequence) == nil)
    }

    @Test func keyframesFromMidwayStartAtTheMidwayValue() throws {
        let sequence = Self.transition(.collapsed, to: .search)
        let keyframes = try #require(Self.keyframes(.sheetY, sequence, from: 0.2))
        let midway = Self.appearance(of: sequence.frame(at: 0.2))[.sheetY]
        let final = Self.appearance(of: sequence.finalFrame)[.sheetY]

        #expect(keyframes.begin == 0.2)
        #expect(abs(keyframes.offsets[0] - (midway - final)) < 1e-9)
    }

    @Test func instantSequenceHasNoKeyframes() {
        let sequence = Self.transition(.collapsed, to: .search, reduceMotion: true)

        for property in DockProperty.allCases {
            #expect(Self.keyframes(property, sequence) == nil)
        }
    }

    @Test func keyTimesSpanZeroToOneWithOneEntryPerOffset() throws {
        let sequence = Self.transition(.collapsed, to: .search)
        let keyframes = try #require(Self.keyframes(.sheetY, sequence))

        #expect(keyframes.keyTimes.count == keyframes.offsets.count)
        #expect(keyframes.keyTimes.first == 0)
        #expect(keyframes.keyTimes.last == 1)
    }

    @Test func instantJumpLandsExactlyOnItsTime() throws {
        let sequence = DockTimeline.submit(
            from: Self.frame(for: .search),
            geometry: Self.phoneGeometry,
            reduceMotion: false
        )
        let keyframes = try #require(Self.keyframes(.sheetY, sequence))
        let jumpKeyTime = 0.30 / sequence.duration
        let jumpIndices = keyframes.keyTimes.indices.filter { abs(keyframes.keyTimes[$0] - jumpKeyTime) < 1e-12 }
        let final = Self.appearance(of: sequence.finalFrame)[.sheetY]
        let before = Self.appearance(of: sequence.frame(at: Double(0.30).nextDown))[.sheetY]
        let after = Self.appearance(of: sequence.frame(at: 0.30))[.sheetY]

        #expect(jumpIndices.count == 2)
        #expect(abs(keyframes.offsets[jumpIndices[0]] - (before - final)) < 1e-9)
        #expect(abs(keyframes.offsets[jumpIndices[1]] - (after - final)) < 1e-9)
    }

    @Test func batchedKeyframesMatchPerProperty() {
        let sequence = Self.transition(.collapsed, to: .search)
        let batched = DockMotion.keyframes(sequence: sequence, geometry: Self.phoneGeometry, from: 0)

        #expect(batched[.sheetY] == Self.keyframes(.sheetY, sequence))
    }
}
