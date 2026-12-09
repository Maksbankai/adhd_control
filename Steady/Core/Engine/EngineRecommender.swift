import Foundation

/// Adapts RecommendationEngine for EmergencyFlow. Built from a value snapshot
/// (profile, stats, favourites) taken when the session starts, so the reducer stays pure.
struct EngineRecommender: ExerciseRecommending {
    var engine = RecommendationEngine()
    var profile: ProfileFlags
    var stats: [ExerciseID: ExerciseStats]
    var favourites: Set<ExerciseID>
    var unknownIntensity = 7

    func input(for stage: ExerciseStage, state: EmergencyState) -> RecommendationInput {
        RecommendationInput(stage: stage,
                            profile: profile,
                            intensity: state.latestIntensity ?? unknownIntensity,
                            tag: state.tag,
                            variant: state.variant,
                            stats: stats,
                            favourites: favourites,
                            sessionExcluded: state.excluded,
                            breathingDeclinedThisSession: state.breathingDeclined)
    }

    func primary(for stage: ExerciseStage, state: EmergencyState) -> ExerciseID? {
        engine.recommend(input(for: stage, state: state)).primary
    }

    func alternatives(for stage: ExerciseStage, state: EmergencyState) -> [ExerciseID] {
        let ranked = engine.rankedExercises(input(for: stage, state: state)).map(\.id)
        return Array(ranked.filter { $0 != state.currentExercise }.prefix(3))
    }
}
