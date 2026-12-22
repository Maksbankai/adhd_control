import Foundation
import Observation
import SwiftData
import UIKit

/// Value snapshot of an if-then plan (no @Model objects cross into the flow).
struct PlanSnapshot: Identifiable, Equatable {
    let id: UUID
    let text: String
    let tag: EmotionTag?
    let isPinned: Bool
}

struct ContactSnapshot: Identifiable, Equatable {
    let id: UUID
    let name: String
    let phone: String
    let canText: Bool
}

struct SessionSettings: Equatable {
    var autoAdvance = true
    var timeScale = 1.0
    var pace: BreathingPace = .medium
    var testing = false
    var storeHistory = true
    var journalPrompt = true
}

/// Owns the pure EmergencyFlow, performs its effects (recording, cues) and drives timers.
@MainActor
@Observable
final class EmergencyViewModel: Identifiable {
    let id = UUID()
    private(set) var flow: EmergencyFlow
    private(set) var runner: ExerciseRunner?
    private(set) var finishedOutcome: SessionOutcome?
    var shouldDismiss = false
    var selectedIntensity: Int?
    var selectedTag: EmotionTag?
    var finalIntensity: Int?
    var understand = UnderstandAnswers()
    /// Page inside the current stage (questions that take one tap each).
    private(set) var page = 0
    /// False until the feeling was rated again after the last exercise.
    private var ratedSinceExercise = false
    private(set) var lastRating: HelpRating?

    let settings: SessionSettings
    let plans: [PlanSnapshot]
    let contacts: [ContactSnapshot]

    private let recorder: SessionRecorder
    private let haptics: any HapticsPlaying
    private let voice: any VoiceGuiding
    private let sound: any SoundPlaying
    @ObservationIgnored private var interruptTask: Task<Void, Never>?

    init(flow: EmergencyFlow, settings: SessionSettings, plans: [PlanSnapshot], contacts: [ContactSnapshot],
         recorder: SessionRecorder, haptics: any HapticsPlaying, voice: any VoiceGuiding, sound: any SoundPlaying) {
        self.flow = flow
        self.settings = settings
        self.plans = plans
        self.contacts = contacts
        self.recorder = recorder
        self.haptics = haptics
        self.voice = voice
        self.sound = sound
    }

    /// Builds a session from the current profile, ratings and favourites.
    static func make(context: ModelContext, env: AppEnvironment, includePersonal: Bool = true) -> EmergencyViewModel {
        let profile = ProfileStore.current(context)
        env.applyFeedbackSettings(profile)
        let stats = ProfileStore.feedbackStats(context)
        let favourites = ProfileStore.favourites(context)
        let recommender = EngineRecommender(profile: profile.flags, stats: stats, favourites: favourites)
        let state = EmergencyState(variant: profile.preferredVariant)
        let flow = EmergencyFlow(state: state, config: FlowConfig.forProfile(profile.profileKind),
                                 recommender: recommender)

        var plans: [PlanSnapshot] = []
        var contacts: [ContactSnapshot] = []
        if includePersonal {
            let items = (try? context.fetch(FetchDescriptor<ToolkitItem>())) ?? []
            plans = items
                .filter { $0.kindRaw == ToolkitItem.planKind }
                .sorted { a, b in
                    if a.isPinned != b.isPinned { return a.isPinned }
                    return a.sortIndex < b.sortIndex
                }
                .map { PlanSnapshot(id: $0.id, text: $0.planText, tag: $0.emotionTag, isPinned: $0.isPinned) }
            let people = (try? context.fetch(FetchDescriptor<TrustedContact>())) ?? []
            contacts = people
                .sorted { $0.sortIndex < $1.sortIndex }
                .map { ContactSnapshot(id: $0.id, name: $0.name, phone: $0.phone, canText: $0.canText) }
        }

        let auto = AutoAdvancePolicy.isEnabled(userSetting: profile.autoAdvance && env.launch.autoAdvanceAllowed,
                                               voiceOverRunning: UIAccessibility.isVoiceOverRunning,
                                               switchControlRunning: UIAccessibility.isSwitchControlRunning)
        let settings = SessionSettings(autoAdvance: auto,
                                       timeScale: env.launch.timeScale,
                                       pace: profile.breathingPace,
                                       testing: env.launch.isUITesting,
                                       storeHistory: profile.storeHistory,
                                       journalPrompt: profile.journalPromptEnabled)
        let recorder = SessionRecorder(context: context, enabled: profile.storeHistory, variant: state.variant)
        let vm = EmergencyViewModel(flow: flow, settings: settings, plans: plans, contacts: contacts,
                                    recorder: recorder, haptics: env.haptics, voice: env.voice,
                                    sound: env.sound)
        env.haptics.play(.tap)
        return vm
    }

    // MARK: - Derived

    var state: EmergencyState { flow.state }
    var stage: EmergencyStage { flow.state.stage }
    var effectiveIntensity: Int { flow.effectiveIntensity }
    var switchOptions: [ExerciseID] { Array(flow.switchOptions.prefix(3)) }
    /// Level 0...1 shown by the field colour and the thread.
    var level: Double {
        if let selectedIntensity { return Double(selectedIntensity) / 10 }
        if stage == .feedback || stage == .done, let finalIntensity { return Double(finalIntensity) / 10 }
        if stage == .crisis { return 0 }
        return Double(state.latestIntensity ?? 6) / 10
    }

    /// The person was not asked for a number since the last exercise, so feedback asks once.
    var asksFinalLevel: Bool { !ratedSinceExercise }

    /// Breathing, steps and the stop screen can be paused; questions simply wait.
    var canGoBack: Bool { page > 0 || !flow.state.history.isEmpty }
    var showsDistanceOption: Bool { flow.showsDistanceOption }
    var sessionID: UUID? { recorder.sessionID }

    /// Plans matching the session's emotion tag first, then pinned, max 3.
    var orderedPlans: [PlanSnapshot] {
        let tag = flow.state.tag
        let sorted = plans.enumerated().sorted { a, b in
            let am = tag != nil && a.element.tag == tag
            let bm = tag != nil && b.element.tag == tag
            if am != bm { return am }
            return a.offset < b.offset
        }
        return Array(sorted.map(\.element).prefix(3))
    }

    var textableContact: ContactSnapshot? { contacts.first { $0.canText && !$0.phone.isEmpty } }

    /// 1...9, for the progress thread.
    var progressStep: Int {
        switch stage {
        case .dangerCheck: return 1
        case .intensity(.initial): return 2
        case .interrupt: return 3
        case .regulate: return 4
        case .intensity(.recheck), .keepGoingOffer: return 5
        case .refocus: return 6
        case .understand: return 7
        case .choose: return 8
        case .feedback, .alternative, .crisis, .done: return 9
        }
    }
    static let progressCount = 9

    // MARK: - Pages

    func nextPage() {
        page += 1
        haptics.play(.tap)
    }

    /// One page back inside the stage, otherwise one stage back.
    func goBack() {
        if page > 0 { page -= 1 } else { send(.back) }
    }

    func tick() { haptics.play(.tap) }

    // MARK: - Events

    func send(_ event: EmergencyEvent) {
        let previousStage = flow.state.stage
        if case .rateSession(let rating, _) = event { lastRating = rating }
        if case .rated = event { ratedSinceExercise = true }
        let effects = flow.send(event)
        for effect in effects { perform(effect, event: event) }
        syncRunner()
        if flow.state.stage != previousStage {
            selectedIntensity = nil
            selectedTag = nil
            page = 0
            if flow.state.stage != .crisis && flow.state.stage != .done { haptics.play(.tap) }
            scheduleInterruptIfNeeded()
        }
    }

    func confirmExit() {
        send(.exit)
    }

    func closeAfterDone() {
        shouldDismiss = true
    }

    /// Called when the view disappears (for example the user swiped the app away mid-session).
    func tearDown() {
        interruptTask?.cancel()
        runner?.stop()
        runner = nil
        haptics.stop()
        voice.stop()
        sound.stop()
        if finishedOutcome == nil, stage != .done {
            recorder.finish(.abandoned, state: flow.state, rating: nil)
        }
    }

    // MARK: - Effects

    private func perform(_ effect: EmergencyEffect, event: EmergencyEvent) {
        switch effect {
        case .stopCues:
            haptics.stop()
            voice.stop()
            sound.stop()
        case .startExercise:
            ratedSinceExercise = false // syncRunner() starts the player
        case .recordStage(let stage, let exercise, let completion):
            recorder.recordStage(stage, exercise: exercise, completion: completion,
                                 intensity: flow.state.latestIntensity)
        case .rate(let id, let rating):
            if case .rateSession = event {
                recorder.rate(id, rating, before: flow.state.initialIntensity, after: flow.state.latestIntensity)
            } else {
                recorder.rate(id, rating, before: flow.state.latestIntensity, after: nil)
            }
        case .recordChoice(let option):
            if option == .timeOut, event == .getDistance { ratedSinceExercise = false }
            recorder.recordChoice(option)
        case .recordDanger(let answer):
            recorder.recordDanger(answer)
        case .markCrisisShown:
            recorder.markCrisisShown()
            haptics.play(.firm)
        case .finish(let outcome):
            interruptTask?.cancel()
            recorder.finish(outcome, state: flow.state, rating: lastRating)
            finishedOutcome = outcome
            if outcome != .completed { shouldDismiss = true }
        }
    }

    private func syncRunner() {
        let st = flow.state
        let isExerciseStage = st.stage == .regulate || st.stage == .refocus
        guard isExerciseStage, let id = st.currentExercise else {
            runner?.stop()
            runner = nil
            return
        }
        if runner?.exercise.id != id {
            runner?.stop()
            let newRunner = ExerciseRunner(exercise: ExerciseCatalog.exercise(id), variant: st.variant,
                                           pace: settings.pace, timeScale: settings.timeScale,
                                           autoAdvance: settings.autoAdvance, haptics: haptics, voice: voice, sound: sound)
            newRunner.onComplete = { [weak self] in
                self?.exerciseCompleted()
            }
            runner = newRunner
            newRunner.start()
        }
        if st.isPaused {
            runner?.pause()
        } else {
            runner?.resume()
        }
    }

    private func exerciseCompleted() {
        guard settings.autoAdvance else { return }
        let stageAtCompletion = flow.state.stage
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard let self, self.flow.state.stage == stageAtCompletion, !self.flow.state.isPaused else { return }
            self.send(.finished)
        }
    }

    /// The stop screen no longer moves on by itself (a sheet is open).
    func holdStop() { interruptTask?.cancel() }

    private func scheduleInterruptIfNeeded() {
        interruptTask?.cancel()
        guard stage == .interrupt, settings.autoAdvance else { return }
        let delay = UInt64(max(0.5, 8.0 / settings.timeScale) * 1_000_000_000)
        interruptTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled, let self, self.stage == .interrupt, !self.flow.state.isPaused else { return }
            self.send(.finished)
        }
    }
}
