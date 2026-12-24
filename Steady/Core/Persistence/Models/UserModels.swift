import Foundation
import SwiftData

/// Singleton. Self-description is optional, never required, never shown back as a label.
@Model
final class UserProfile {
    var profileKindRaw: String = ProfileKind.notSpecified.rawValue
    var breathingComfortRaw: String = BreathingComfort.neutral.rawValue
    var breathingPaceRaw: String = BreathingPace.medium.rawValue
    /// Sensory overload / dissociation mode: external anchors first, no inward body focus,
    /// fewer haptic pulses, less motion.
    var sensoryMode: Bool = false
    var preferredVariantRaw: String = DurationVariant.standard.rawValue
    var hapticsEnabled: Bool = true
    var hapticStrength: Double = 0.7
    var voiceGuidance: Bool = false
    var autoAdvance: Bool = true
    var regionOverride: String?
    var coldCautionAccepted: Bool = false
    /// Consent: keep check-ins, ratings and notes on this device.
    var storeHistory: Bool = true
    var journalPromptEnabled: Bool = true
    /// Notifications may name the activity. Off: they only say that something waits.
    var reminderShowsName: Bool = false
    /// "Do not ask me about food", chosen inside an activity.
    var skipsFoodQuestions: Bool = false
    /// How the person wants to be called in "Po imieniu". Asked once, only there.
    var calledName: String = ""
    var onboardingCompleted: Bool = false
    var createdAt: Date = Date()

    init() {}

    func resetToDefaults() {
        profileKindRaw = ProfileKind.notSpecified.rawValue
        breathingComfortRaw = BreathingComfort.neutral.rawValue
        breathingPaceRaw = BreathingPace.medium.rawValue
        sensoryMode = false
        preferredVariantRaw = DurationVariant.standard.rawValue
        hapticsEnabled = true
        hapticStrength = 0.7
        voiceGuidance = false
        autoAdvance = true
        regionOverride = nil
        coldCautionAccepted = false
        storeHistory = true
        journalPromptEnabled = true
        reminderShowsName = false
        skipsFoodQuestions = false
        calledName = ""
        onboardingCompleted = false
        createdAt = Date()
    }

    var profileKind: ProfileKind {
        get { ProfileKind(rawValue: profileKindRaw) ?? .notSpecified }
        set { profileKindRaw = newValue.rawValue }
    }

    var breathingComfort: BreathingComfort {
        get { BreathingComfort(rawValue: breathingComfortRaw) ?? .neutral }
        set { breathingComfortRaw = newValue.rawValue }
    }

    var breathingPace: BreathingPace {
        get { BreathingPace(rawValue: breathingPaceRaw) ?? .medium }
        set { breathingPaceRaw = newValue.rawValue }
    }

    var preferredVariant: DurationVariant {
        get { DurationVariant(rawValue: preferredVariantRaw) ?? .standard }
        set { preferredVariantRaw = newValue.rawValue }
    }

    var flags: ProfileFlags {
        ProfileFlags(selfDescribed: profileKind.fitTags,
                     breathingComfort: breathingComfort,
                     dissociationProne: sensoryMode,
                     sensorySensitive: sensoryMode,
                     coldCautionAccepted: coldCautionAccepted)
    }
}

/// Favourites and if-then plans.
@Model
final class ToolkitItem {
    var id: UUID = UUID()
    /// favourite | ifThenPlan
    var kindRaw: String = "favourite"
    var title: String = ""
    var ifCue: String = ""
    var thenAction: String = ""
    var exerciseIDRaw: String?
    var emotionTagRaw: String?
    var isPinned: Bool = false
    var sortIndex: Int = 0
    var useCount: Int = 0
    var createdAt: Date = Date()

    init(kind: String, title: String = "", ifCue: String = "", thenAction: String = "",
         exerciseID: ExerciseID? = nil, emotionTag: EmotionTag? = nil,
         isPinned: Bool = false, sortIndex: Int = 0) {
        self.id = UUID()
        self.kindRaw = kind
        self.title = title
        self.ifCue = ifCue
        self.thenAction = thenAction
        self.exerciseIDRaw = exerciseID?.rawValue
        self.emotionTagRaw = emotionTag?.rawValue
        self.isPinned = isPinned
        self.sortIndex = sortIndex
        self.createdAt = Date()
    }

    static let favouriteKind = "favourite"
    static let planKind = "ifThenPlan"

    var exerciseID: ExerciseID? { exerciseIDRaw.flatMap(ExerciseID.init(rawValue:)) }

    var emotionTag: EmotionTag? {
        get { emotionTagRaw.flatMap(EmotionTag.init(rawValue:)) }
        set { emotionTagRaw = newValue?.rawValue }
    }

    var planText: String { L10n.f("plan.text", ifCue, thenAction) }
}

@Model
final class JournalEntry {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var intensity: Int?
    /// How strong it was afterwards (optional second rating). Linked Emergency sessions supply it otherwise.
    var intensityAfter: Int?
    var emotion: String?
    var triggerNames: [String] = []
    var urge: String = ""
    var response: String = ""
    var helped: String = ""
    var didNotHelp: String = ""
    var note: String = ""
    var sessionID: UUID?

    init(createdAt: Date = Date(), intensity: Int? = nil, sessionID: UUID? = nil) {
        self.id = UUID()
        self.createdAt = createdAt
        self.intensity = intensity
        self.sessionID = sessionID
    }

    var isEmpty: Bool {
        intensity == nil && intensityAfter == nil && (emotion ?? "").isEmpty && triggerNames.isEmpty
            && urge.isEmpty && response.isEmpty && helped.isEmpty && didNotHelp.isEmpty && note.isEmpty
    }
}

/// User-defined triggers only. No presets are selected for the user.
@Model
final class TriggerItem {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date()

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
    }
}

/// Singleton safety plan (Stanley-Brown fields), written while calm.
@Model
final class CrisisPlan {
    var warningSigns: String = ""
    var copingSteps: String = ""
    var distractions: String = ""
    var peopleToAsk: String = ""
    var professionals: String = ""
    var saferSpace: String = ""
    var reasonsToKeepGoing: String = ""
    var updatedAt: Date = Date()

    init() {}

    var isEmpty: Bool {
        [warningSigns, copingSteps, distractions, peopleToAsk, professionals, saferSpace, reasonsToKeepGoing]
            .allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

/// Typed by the user. No Contacts permission is used.
@Model
final class TrustedContact {
    var id: UUID = UUID()
    var name: String = ""
    var phone: String = ""
    var canText: Bool = true
    var sortIndex: Int = 0
    var createdAt: Date = Date()

    init(name: String, phone: String, canText: Bool = true, sortIndex: Int = 0) {
        self.id = UUID()
        self.name = name
        self.phone = phone
        self.canText = canText
        self.sortIndex = sortIndex
        self.createdAt = Date()
    }
}
