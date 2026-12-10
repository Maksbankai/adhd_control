import Foundation
import SwiftData

/// Maps Emergency effects to SwiftData rows. Timestamps are added here, not in the reducer.
/// When the user chose not to store history, nothing is written.
@MainActor
final class SessionRecorder {
    private let context: ModelContext?
    private let enabled: Bool
    private(set) var session: EmergencySession?
    private var stageCounter = 0

    init(context: ModelContext?, enabled: Bool, variant: DurationVariant) {
        self.context = context
        self.enabled = enabled && context != nil
        if self.enabled, let context {
            let s = EmergencySession(startedAt: Date(), variant: variant)
            context.insert(s)
            session = s
        }
    }

    var sessionID: UUID? { session?.id }

    func recordDanger(_ answer: DangerAnswer) {
        session?.dangerAnswer = answer
    }

    func recordStage(_ stage: EmergencyStage, exercise: ExerciseID?, completion: StageCompletion, intensity: Int?) {
        guard enabled, let context, let session else { return }
        let row = StageResult(orderIndex: stageCounter, stageKey: stage.key, exerciseID: exercise,
                              completion: completion, intensity: intensity)
        stageCounter += 1
        context.insert(row)
        row.session = session
        save()
    }

    func rate(_ id: ExerciseID, _ rating: HelpRating, before: Int?, after: Int?) {
        guard enabled, let context else { return }
        context.insert(ExerciseFeedback(exerciseID: id, rating: rating, ratedAt: Date(),
                                        intensityBefore: before, intensityAfter: after,
                                        context: "emergency", sessionID: session?.id))
        save()
    }

    func recordChoice(_ option: ChoiceOption) {
        session?.choiceRaw = option.storageKey
        save()
    }

    func markCrisisShown() {
        session?.crisisShown = true
        save()
    }

    func finish(_ outcome: SessionOutcome, state: EmergencyState, rating: HelpRating?) {
        guard let session else { return }
        session.endedAt = Date()
        session.outcome = outcome
        session.variant = state.variant
        session.initialIntensity = state.initialIntensity
        session.finalIntensity = state.latestIntensity
        session.emotionTag = state.tag
        session.madeWorseCount = state.madeWorseCount
        session.refocusLoops = state.refocusLoops
        session.provoked = state.provoked
        session.urgeOutcome = state.urgeOutcome
        session.extendedFromQuick = state.extendedFromQuick
        if let rating { session.helpRatingRaw = rating.rawValue }
        save()
    }

    func save() {
        guard enabled, let context else { return }
        do {
            try context.save()
        } catch {
            // Device may be locked (Complete protection). Changes stay in the context
            // and are saved on the next successful save.
        }
    }

    /// Library (stand-alone) rating, outside Emergency Mode.
    static func rateLibrary(_ id: ExerciseID, _ rating: HelpRating, context: ModelContext, enabled: Bool) {
        guard enabled else { return }
        context.insert(ExerciseFeedback(exerciseID: id, rating: rating, context: "library"))
        try? context.save()
    }
}
