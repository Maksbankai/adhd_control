import Foundation

// Pure value types shared by the engine, the state machine and persistence.
// Core/Engine must never import SwiftUI or UIKit.

enum DangerAnswer: String, Codable, Sendable, CaseIterable {
    case yes, no, notSure
}

enum EmotionTag: String, Codable, Sendable, CaseIterable {
    case anger, fear, hurt, shame, numb, other

    var title: String { L10n.tr("emotion.\(rawValue)") }
}

enum DurationVariant: String, Codable, Sendable, CaseIterable {
    case quick, standard, deep

    var title: String { L10n.tr("duration.\(rawValue)") }

    var subtitle: String { L10n.tr("duration.\(rawValue).subtitle") }

    /// Longest typical exercise length (seconds) allowed for a stage in this variant.
    func maxSeconds(for stage: ExerciseStage) -> Int {
        switch (self, stage) {
        case (.quick, .regulate): return 90
        case (.quick, .refocus): return 60
        case (.standard, .regulate): return 180
        case (.standard, .refocus): return 120
        case (.deep, .regulate): return 600
        case (.deep, .refocus): return 180
        case (_, .understand), (_, .choose), (_, .later): return 600
        }
    }

    var breathingCycles: Int {
        switch self {
        case .quick: return 4
        case .standard: return 9
        case .deep: return 30
        }
    }

    var pulseSeconds: Int {
        switch self {
        case .quick: return 30
        case .standard: return 60
        case .deep: return 180
        }
    }
}

enum HelpRating: String, Codable, Sendable, CaseIterable {
    case helped, neutral, worse

    var title: String { L10n.tr("rating.\(rawValue)") }
}

/// Optional behavioural check on the feedback screen: "Did you avoid doing the thing
/// you felt the urge to do?" Self-rated intensity alone is not proof of benefit
/// (addendum 2026-12-10, B3). nil = not answered.
enum UrgeOutcome: String, Codable, Sendable, CaseIterable {
    case yes, partly, no

    var title: String { L10n.tr("urge.\(rawValue)") }
}

enum SessionOutcome: String, Codable, Sendable {
    case completed, exited, crisis, abandoned
}

enum StageCompletion: String, Codable, Sendable {
    case completed, skipped, stopped, madeWorse, declinedBreathing, physicalSymptom, switched, steppedAway
}

enum BreathingComfort: String, Codable, Sendable, CaseIterable {
    case likes, neutral, avoid
}

/// Optional self-description. Never required, never shown back as a label.
enum ProfileKind: String, Codable, Sendable, CaseIterable {
    case notSpecified = "none"
    case adhd, bpd, both, preferNotToSay

    var title: String { L10n.tr("profile.\(rawValue)") }

    var fitTags: Set<FitTag> {
        switch self {
        case .adhd: return [.adhd]
        case .bpd: return [.bpd]
        case .both: return [.adhd, .bpd]
        case .notSpecified, .preferNotToSay: return []
        }
    }
}

enum BreathingPace: String, Codable, Sendable, CaseIterable {
    case short = "3-5", medium = "4-6", long = "5-7"

    var inhale: Double {
        switch self {
        case .short: return 3
        case .medium: return 4
        case .long: return 5
        }
    }

    var exhale: Double { inhale + 2 }

    var title: String {
        switch self {
        case .short: return L10n.tr("pace.short")
        case .medium: return L10n.tr("pace.medium")
        case .long: return L10n.tr("pace.long")
        }
    }
}

/// Options offered on the Choose stage.
enum ChoiceOption: Hashable, Sendable {
    case ifThenPlan(UUID)
    case timeOut
    case pauseBeforeReplying
    case textSupport
    case stopSkill
    case prosCons
    case oppositeAction
    case okForNow

    /// Cognitive options only open at low intensity (research rule; threshold is [CR]).
    var needsLowIntensity: Bool {
        switch self {
        case .prosCons, .oppositeAction: return true
        default: return false
        }
    }

    func isAllowed(atIntensity intensity: Int, config: FlowConfig) -> Bool {
        !needsLowIntensity || intensity <= config.lowThreshold
    }

    var storageKey: String {
        switch self {
        case .ifThenPlan: return "ifThenPlan"
        case .timeOut: return "timeOut"
        case .pauseBeforeReplying: return "pauseBeforeReplying"
        case .textSupport: return "textSupport"
        case .stopSkill: return "stopSkill"
        case .prosCons: return "prosCons"
        case .oppositeAction: return "oppositeAction"
        case .okForNow: return "okForNow"
        }
    }
}
