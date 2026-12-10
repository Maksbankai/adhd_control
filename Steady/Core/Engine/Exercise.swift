import Foundation

enum ExerciseID: String, Codable, Sendable, CaseIterable {
    // Regulate (arousal-lowering)
    case breathSlowExhale, breathEasy, tenseRelease, letGo, pulseCounting, pressPalms
    case coldCheeks, breathSigh, slowStretch
    // Refocus (external attention)
    case countBackThrees, sortIt, colourHunt, grounding54321, grounding321, oneMinuteAnchor
    // Understand
    case nameFeeling, anotherWay, twoLineNote
    // Choose (action plans)
    case stopSkill, takeBreak, pauseBeforeReplying, reachOut, prosCons, oppositeAction, sootheSenses
    // Later, when calm (library only, never part of Emergency Mode)
    case playLater
}

enum ExerciseStage: String, Codable, Sendable, CaseIterable {
    case regulate, refocus, understand, choose
    /// Library-only items for calm moments. Emergency Mode never offers them.
    case later

    var title: String {
        switch self {
        case .regulate: return "Calm the body"
        case .refocus: return "Refocus"
        case .understand: return "Understand"
        case .choose: return "Choose a next step"
        case .later: return "Later, when calm"
        }
    }
}

enum CognitiveLoad: Int, Sendable, Comparable {
    case low = 0, medium, high
    static func < (a: CognitiveLoad, b: CognitiveLoad) -> Bool { a.rawValue < b.rawValue }
}

enum ExerciseTrait: String, Sendable {
    case usesBreath, externalAnchor, bodyActive, inwardBodyFocus, gameLike,
         externallyPaced, raisesArousal, requiresHealthCaution,
         /// Attention is guided (counting, a pacer, "notice your hands") rather than silent holding.
         /// Activities with this kind of cognitive component did better in the anger meta-analysis
         /// (addendum 2026-12-10, A4).
         guidedAttention
}

enum FitTag: String, Sendable, CaseIterable {
    case adhd, bpd
}

/// Library "type" filter.
enum ExerciseKind: String, Sendable, CaseIterable {
    case breathing, body, attention, grounding, thinking, actionPlan

    var title: String {
        switch self {
        case .breathing: return "Breathing"
        case .body: return "Body"
        case .attention: return "Attention"
        case .grounding: return "Grounding"
        case .thinking: return "Thinking"
        case .actionPlan: return "Action plan"
        }
    }
}

enum IntensityBand: String, Sendable, CaseIterable {
    case high, medium, low

    var range: ClosedRange<Int> {
        switch self {
        case .high: return 7...10
        case .medium: return 4...6
        case .low: return 0...3
        }
    }

    var title: String {
        switch self {
        case .high: return "High 7-10"
        case .medium: return "Medium 4-6"
        case .low: return "Low 0-3"
        }
    }
}

enum EvidenceGrade: String, Sendable {
    case strong, moderate, preliminary, clinical, theoretical

    var letter: String {
        switch self {
        case .strong: return "S"
        case .moderate: return "M"
        case .preliminary: return "P"
        case .clinical: return "C"
        case .theoretical: return "T"
        }
    }

    var title: String {
        switch self {
        case .strong: return "Strong"
        case .moderate: return "Moderate"
        case .preliminary: return "Preliminary"
        case .clinical: return "Clinical practice"
        case .theoretical: return "Theoretical"
        }
    }

    var explanation: String {
        switch self {
        case .strong: return "Several good-quality trials support this."
        case .moderate: return "Some controlled studies support this."
        case .preliminary: return "Early or small studies only."
        case .clinical: return "Used in clinical practice. No direct trials."
        case .theoretical: return "Based on theory. Not directly tested."
        }
    }
}

/// How an exercise is played on screen.
enum PlayerStyle: Sendable, Equatable {
    /// Paced breathing with a visual pacer. `easy` = no counting, natural breath.
    case breathing(easy: Bool)
    /// One instruction per screen; a step may ask for a number of taps or suggest a time.
    case steps
    /// Steady haptic/visual pulse, about one per second.
    case pulse
}

struct ExerciseStep: Sendable, Equatable {
    var text: String
    /// Number of taps that completes this step ("Tap for each one"). nil = plain step.
    var count: Int? = nil
    /// Suggested length in seconds, used for gentle auto-advance.
    var seconds: Double? = nil
}

struct Exercise: Identifiable, Sendable, Hashable {
    let id: ExerciseID
    let code: String
    let name: String
    let purpose: String
    let stage: ExerciseStage
    let kind: ExerciseKind
    let catalogIndex: Int
    /// 0...1000 evidence-based default rank.
    let priorPoints: Int
    let typicalSeconds: Int
    let cognitiveLoad: CognitiveLoad
    let traits: Set<ExerciseTrait>
    let fits: Set<FitTag>
    let bestIntensity: ClosedRange<Int>
    let durations: Set<DurationVariant>
    /// Cold exposure and physical exercise are never promoted automatically (research rule).
    let neverAutoPromote: Bool
    /// Library only: never eligible in Emergency Mode or as an alternative (addendum A1/A2).
    let libraryOnly: Bool
    let hiddenForTags: Set<EmotionTag>
    let evidence: EvidenceGrade
    let evidenceNote: String
    let healthySamplesOnly: Bool
    let warnings: [String]
    let steps: [ExerciseStep]
    let player: PlayerStyle

    var usesBreath: Bool { traits.contains(.usesBreath) }

    func suits(_ band: IntensityBand) -> Bool {
        bestIntensity.overlaps(band.range)
    }

    static func == (a: Exercise, b: Exercise) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
