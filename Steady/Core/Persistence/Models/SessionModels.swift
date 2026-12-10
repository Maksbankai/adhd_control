import Foundation
import SwiftData

// Conventions: enums stored as String raw values with typed accessors; every stored
// property has a default value; relationship inverse declared on one side only.

@Model
final class EmergencySession {
    var id: UUID = UUID()
    var startedAt: Date = Date()
    var endedAt: Date?
    var variantRaw: String = DurationVariant.standard.rawValue
    var dangerAnswerRaw: String?
    var initialIntensity: Int?
    var finalIntensity: Int?
    var emotionTagRaw: String?
    var outcomeRaw: String = SessionOutcome.abandoned.rawValue
    var crisisShown: Bool = false
    var madeWorseCount: Int = 0
    var refocusLoops: Int = 0
    var choiceRaw: String?
    var helpRatingRaw: String?
    /// "Someone provoked this / it's about a person". nil = not answered.
    var provoked: Bool?
    /// "Did you avoid doing the thing you felt the urge to do?" (UrgeOutcome raw). nil = skipped.
    var urgeOutcomeRaw: String?
    /// Started as Quick, then chose "Keep going".
    var extendedFromQuick: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \StageResult.session)
    var stages: [StageResult] = []

    init(startedAt: Date = Date(), variant: DurationVariant = .standard) {
        self.id = UUID()
        self.startedAt = startedAt
        self.variantRaw = variant.rawValue
    }

    var outcome: SessionOutcome {
        get { SessionOutcome(rawValue: outcomeRaw) ?? .abandoned }
        set { outcomeRaw = newValue.rawValue }
    }

    var dangerAnswer: DangerAnswer? {
        get { dangerAnswerRaw.flatMap(DangerAnswer.init(rawValue:)) }
        set { dangerAnswerRaw = newValue?.rawValue }
    }

    var emotionTag: EmotionTag? {
        get { emotionTagRaw.flatMap(EmotionTag.init(rawValue:)) }
        set { emotionTagRaw = newValue?.rawValue }
    }

    var variant: DurationVariant {
        get { DurationVariant(rawValue: variantRaw) ?? .standard }
        set { variantRaw = newValue.rawValue }
    }

    var urgeOutcome: UrgeOutcome? {
        get { urgeOutcomeRaw.flatMap(UrgeOutcome.init(rawValue:)) }
        set { urgeOutcomeRaw = newValue?.rawValue }
    }
}

@Model
final class StageResult {
    var orderIndex: Int = 0
    var stageRaw: String = ""
    var exerciseIDRaw: String?
    var startedAt: Date = Date()
    var completionRaw: String = StageCompletion.completed.rawValue
    var intensity: Int?
    var session: EmergencySession?

    init(orderIndex: Int, stageKey: String, exerciseID: ExerciseID?, completion: StageCompletion,
         intensity: Int? = nil, at date: Date = Date()) {
        self.orderIndex = orderIndex
        self.stageRaw = stageKey
        self.exerciseIDRaw = exerciseID?.rawValue
        self.completionRaw = completion.rawValue
        self.intensity = intensity
        self.startedAt = date
    }

    var exerciseID: ExerciseID? { exerciseIDRaw.flatMap(ExerciseID.init(rawValue:)) }
    var completion: StageCompletion { StageCompletion(rawValue: completionRaw) ?? .completed }
}

/// The only input of the personalisation part of the engine.
@Model
final class ExerciseFeedback {
    var exerciseIDRaw: String = ""
    var ratedAt: Date = Date()
    var ratingRaw: String = HelpRating.neutral.rawValue
    var intensityBefore: Int?
    var intensityAfter: Int?
    /// emergency | library
    var contextRaw: String = "emergency"
    var sessionID: UUID?

    init(exerciseID: ExerciseID, rating: HelpRating, ratedAt: Date = Date(),
         intensityBefore: Int? = nil, intensityAfter: Int? = nil,
         context: String = "emergency", sessionID: UUID? = nil) {
        self.exerciseIDRaw = exerciseID.rawValue
        self.ratingRaw = rating.rawValue
        self.ratedAt = ratedAt
        self.intensityBefore = intensityBefore
        self.intensityAfter = intensityAfter
        self.contextRaw = context
        self.sessionID = sessionID
    }

    var exerciseID: ExerciseID? { ExerciseID(rawValue: exerciseIDRaw) }
    var rating: HelpRating { HelpRating(rawValue: ratingRaw) ?? .neutral }

    var snapshot: FeedbackSnapshot? {
        guard let id = exerciseID else { return nil }
        return FeedbackSnapshot(exerciseID: id, rating: rating, ratedAt: ratedAt,
                                intensityBefore: intensityBefore, intensityAfter: intensityAfter)
    }
}
