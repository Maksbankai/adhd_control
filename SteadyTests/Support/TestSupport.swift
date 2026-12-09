import Foundation
@testable import Steady

/// Deterministic recommender for state-machine tests.
struct FixedRecommender: ExerciseRecommending {
    var regulate: [ExerciseID] = [.breathSlowExhale, .tenseRelease, .pulseCounting, .pressPalms]
    var refocus: [ExerciseID] = [.grounding321, .colourHunt, .sortIt]

    private func pool(_ stage: ExerciseStage, _ state: EmergencyState) -> [ExerciseID] {
        let base = stage == .regulate ? regulate : refocus
        return base.filter { id in
            !state.excluded.contains(id)
                && !(state.breathingDeclined && ExerciseCatalog.exercise(id).usesBreath)
        }
    }

    func primary(for stage: ExerciseStage, state: EmergencyState) -> ExerciseID? {
        pool(stage, state).first
    }

    func alternatives(for stage: ExerciseStage, state: EmergencyState) -> [ExerciseID] {
        Array(pool(stage, state).filter { $0 != state.currentExercise }.prefix(3))
    }
}

extension EmergencyFlow {
    static func make(_ variant: DurationVariant = .standard,
                     config: FlowConfig = FlowConfig(),
                     recommender: any ExerciseRecommending = FixedRecommender()) -> EmergencyFlow {
        EmergencyFlow(state: EmergencyState(variant: variant), config: config, recommender: recommender)
    }

    /// Sends events in order and returns the effects of the last one.
    @discardableResult
    mutating func run(_ events: [EmergencyEvent]) -> [EmergencyEffect] {
        var last: [EmergencyEffect] = []
        for event in events { last = send(event) }
        return last
    }
}

/// Small seeded generator so fuzz tests are reproducible.
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
