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

    var title: String { L10n.tr("stage.\(rawValue)") }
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

    var title: String { L10n.tr("kind.\(rawValue)") }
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

    var title: String { L10n.tr("band.\(rawValue)") }
}

enum EvidenceGrade: String, Sendable {
    case strong, moderate, preliminary, clinical, theoretical

    var letter: String { L10n.tr("evidence.\(rawValue).letter") }

    var title: String { L10n.tr("evidence.\(rawValue)") }

    var explanation: String { L10n.tr("evidence.\(rawValue).explanation") }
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
    /// English source text (kept in code for readability and as the last fallback).
    var sourceText: String
    /// Number of taps that completes this step ("Tap for each one"). nil = plain step.
    var count: Int? = nil
    /// Suggested length in seconds, used for gentle auto-advance.
    var seconds: Double? = nil
    /// String Catalog key, set by the catalogue builder ("exercise.<id>.step.<n>").
    var key: String? = nil

    init(text: String, count: Int? = nil, seconds: Double? = nil, key: String? = nil) {
        self.sourceText = text
        self.count = count
        self.seconds = seconds
        self.key = key
    }

    /// Text in the app language.
    var text: String { text(nil) }

    func text(_ lang: AppLanguage?) -> String {
        guard let key else { return sourceText }
        return L10n.tr(key, lang, default: sourceText)
    }
}

struct Exercise: Identifiable, Sendable, Hashable {
    let id: ExerciseID
    let code: String
    /// English source copy. Shown text comes from the String Catalog via the computed
    /// properties below ("exercise.<id>.name" etc.).
    let sourceName: String
    let sourcePurpose: String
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
    let sourceEvidenceNote: String
    let healthySamplesOnly: Bool
    let sourceWarnings: [String]
    let steps: [ExerciseStep]
    let player: PlayerStyle

    var usesBreath: Bool { traits.contains(.usesBreath) }

    // MARK: Localised copy

    var key: String { "exercise.\(id.rawValue)" }

    var name: String { name(nil) }
    var purpose: String { purpose(nil) }
    var evidenceNote: String { evidenceNote(nil) }
    var warnings: [String] { warnings(nil) }

    func name(_ lang: AppLanguage?) -> String { L10n.tr("\(key).name", lang, default: sourceName) }
    func purpose(_ lang: AppLanguage?) -> String { L10n.tr("\(key).purpose", lang, default: sourcePurpose) }
    func evidenceNote(_ lang: AppLanguage?) -> String { L10n.tr("\(key).note", lang, default: sourceEvidenceNote) }
    func warnings(_ lang: AppLanguage?) -> [String] {
        sourceWarnings.indices.map { L10n.tr("\(key).warning.\($0)", lang, default: sourceWarnings[$0]) }
    }

    /// Every user-facing line of this exercise in one language (for copy checks).
    func allCopy(_ lang: AppLanguage?) -> [String] {
        [name(lang), purpose(lang), evidenceNote(lang)] + warnings(lang) + steps.map { $0.text(lang) }
    }

    func suits(_ band: IntensityBand) -> Bool {
        bestIntensity.overlaps(band.range)
    }

    static func == (a: Exercise, b: Exercise) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
