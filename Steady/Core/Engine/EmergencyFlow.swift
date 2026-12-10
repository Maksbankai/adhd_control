import Foundation

// Pure, deterministic Emergency Mode state machine.
// The reducer never reads the clock or the database; exercise choice goes through
// the injected ExerciseRecommending. Illegal events are ignored, never crash.

enum IntensityPurpose: String, Sendable, Hashable {
    case initial, recheck
}

enum UnderstandMode: String, Sendable, Hashable {
    case labelOnly, labelAndReframe
}

enum EmergencyStage: Equatable, Hashable, Sendable {
    case dangerCheck
    case intensity(IntensityPurpose)
    case interrupt
    case regulate
    case refocus
    case understand(UnderstandMode)
    case choose
    /// After a Quick regulate: "That was a first step. Keep going (about 5 min)?"
    case keepGoingOffer
    case feedback
    /// Shown right after "Made it worse" on the feedback screen.
    case alternative
    case crisis
    case done

    var key: String {
        switch self {
        case .dangerCheck: return "dangerCheck"
        case .intensity(let p): return "intensity.\(p.rawValue)"
        case .interrupt: return "interrupt"
        case .regulate: return "regulate"
        case .refocus: return "refocus"
        case .understand(let m): return "understand.\(m.rawValue)"
        case .choose: return "choose"
        case .keepGoingOffer: return "keepGoingOffer"
        case .feedback: return "feedback"
        case .alternative: return "alternative"
        case .crisis: return "crisis"
        case .done: return "done"
        }
    }

    /// Stages that ask the user to think (not allowed while intensity is high).
    var isCognitive: Bool {
        if case .understand = self { return true }
        return false
    }
}

enum EmergencyEvent: Equatable, Sendable {
    case answeredDanger(DangerAnswer)
    case setVariant(DurationVariant)
    /// Optional "Did someone provoke this / is it about a person?" on the first rating. nil = unanswered.
    case setProvoked(Bool?)
    case rated(Int?, tag: EmotionTag?)
    case finished
    case skip, back, pause, resume, exit
    case madeWorse, declinedBreathing, physicalSymptom
    case switchExercise(ExerciseID)
    case labelled(String?)
    case chose(ChoiceOption)
    case rateSession(HelpRating?, finalIntensity: Int?)
    /// Optional behavioural outcome on the feedback screen. nil = skipped.
    case setUrgeOutcome(UrgeOutcome?)
    /// Quick was a first step: continue into a longer (about 5 min) regulate sequence.
    case keepGoing
    /// "Get some distance": step away / leave the room (offered when provoked and high).
    case getDistance
    case stopForNow
    case openCrisis, leaveCrisis
}

enum EmergencyEffect: Equatable, Sendable {
    case stopCues
    case startExercise(ExerciseID)
    case recordStage(EmergencyStage, ExerciseID?, StageCompletion)
    case rate(ExerciseID, HelpRating)
    case recordChoice(ChoiceOption)
    case recordDanger(DangerAnswer)
    case markCrisisShown
    case finish(SessionOutcome)
}

struct FlowConfig: Sendable, Equatable {
    var highThreshold = 7          // [CR]
    var lowThreshold = 3           // [CR]
    var maxRefocusLoops = 2        // 1 for self-described ADHD + BPD [CR]
    var unknownIntensity = 7
    var maxAlternatives = 2
    /// After Quick, offer "Keep going" when the re-rating is at or above this (addendum C2) [CR].
    var keepGoingThreshold = 4

    init(highThreshold: Int = 7, lowThreshold: Int = 3, maxRefocusLoops: Int = 2,
         unknownIntensity: Int = 7, maxAlternatives: Int = 2, keepGoingThreshold: Int = 4) {
        self.highThreshold = highThreshold
        self.lowThreshold = lowThreshold
        self.maxRefocusLoops = maxRefocusLoops
        self.unknownIntensity = unknownIntensity
        self.maxAlternatives = maxAlternatives
        self.keepGoingThreshold = keepGoingThreshold
    }

    /// Variant used when the user keeps going after Quick: about 5 min of Regulate.
    static let keepGoingVariant: DurationVariant = .deep

    static func forProfile(_ kind: ProfileKind) -> FlowConfig {
        FlowConfig(maxRefocusLoops: kind == .both ? 1 : 2)
    }
}

struct EmergencyState: Equatable, Sendable {
    var stage: EmergencyStage = .dangerCheck
    var variant: DurationVariant
    var dangerAnswer: DangerAnswer?
    var initialIntensity: Int?
    var latestIntensity: Int?
    var tag: EmotionTag?
    /// "Someone provoked this / it's about a person". nil = not answered.
    var provoked: Bool?
    /// Answer to "Did you avoid doing the thing you felt the urge to do?". nil = skipped.
    var urgeOutcome: UrgeOutcome?
    /// The user started with Quick and chose "Keep going".
    var extendedFromQuick = false
    var refocusLoops = 0
    var recheckAfter: EmergencyStage = .regulate
    var currentExercise: ExerciseID?
    var lastExercise: ExerciseID?
    /// Exercises rated "made it worse" in this session: never offered again in this session.
    var excluded: Set<ExerciseID> = []
    var breathingDeclined = false
    var showBreatheNormally = false
    var madeWorseCount = 0
    var suggestSafetyPlan = false
    var isPaused = false
    var resumeStage: EmergencyStage?
    var alternatives: [ExerciseID] = []
    /// After an alternative picked on the feedback screen, finishing goes back to feedback.
    var returnToFeedback = false
    var label: String?
    var choice: ChoiceOption?
    var history: [EmergencyState] = []

    init(variant: DurationVariant = .standard) {
        self.variant = variant
    }
}

protocol ExerciseRecommending: Sendable {
    func primary(for stage: ExerciseStage, state: EmergencyState) -> ExerciseID?
    func alternatives(for stage: ExerciseStage, state: EmergencyState) -> [ExerciseID]
}

struct EmergencyFlow: Sendable {
    private(set) var state: EmergencyState
    let config: FlowConfig
    let recommender: any ExerciseRecommending

    init(state: EmergencyState, config: FlowConfig = FlowConfig(), recommender: any ExerciseRecommending) {
        self.state = state
        self.config = config
        self.recommender = recommender
    }

    var effectiveIntensity: Int { state.latestIntensity ?? config.unknownIntensity }

    /// "Get some distance" is shown next to breathing on Interrupt and Regulate when the
    /// user said someone provoked this and intensity is high: calming alone was not
    /// significant in provoked participants (addendum 2026-12-10, B4) [CR].
    var showsDistanceOption: Bool {
        guard state.provoked == true else { return false }
        guard state.stage == .interrupt || state.stage == .regulate else { return false }
        return effectiveIntensity >= config.highThreshold
    }

    /// Alternatives for "Try something else" in the current exercise stage.
    var switchOptions: [ExerciseID] {
        guard let stage = exerciseStage(for: state.stage) else { return [] }
        return recommender.alternatives(for: stage, state: state)
            .filter { $0 != state.currentExercise && !state.excluded.contains($0) }
    }

    mutating func send(_ event: EmergencyEvent) -> [EmergencyEffect] {
        // Global events first.
        switch event {
        case .openCrisis:
            guard state.stage != .crisis, state.stage != .done else { return [] }
            push()
            state.resumeStage = state.stage
            state.stage = .crisis
            state.isPaused = false
            return [.stopCues, .markCrisisShown]
        case .exit:
            guard state.stage != .done else { return [] }
            state.stage = .done
            state.isPaused = false
            return [.stopCues, .finish(.exited)]
        case .pause:
            guard state.stage != .done, !state.isPaused else { return [] }
            state.isPaused = true
            return [.stopCues]
        case .resume:
            guard state.isPaused else { return [] }
            state.isPaused = false
            if let id = state.currentExercise { return [.startExercise(id)] }
            return []
        case .back:
            return goBack()
        default:
            break
        }
        guard !state.isPaused else { return [] }

        switch (state.stage, event) {
        // Danger check: imminent danger stops the ordinary flow.
        case (.dangerCheck, .answeredDanger(let answer)):
            state.dangerAnswer = answer
            if answer == .no {
                return [.recordDanger(answer)] + advance(to: .intensity(.initial))
            }
            push()
            state.resumeStage = .intensity(.initial)
            state.stage = .crisis
            return [.recordDanger(answer), .markCrisisShown]
        case (.dangerCheck, .skip):
            return advance(to: .intensity(.initial))

        // Initial rating.
        case (.intensity(.initial), .setVariant(let v)):
            state.variant = v
            return []
        case (.intensity(.initial), .setProvoked(let value)):
            state.provoked = value
            return []
        case (.intensity(.initial), .rated(let n, let tag)):
            state.initialIntensity = n
            state.latestIntensity = n
            state.tag = tag
            let record = EmergencyEffect.recordStage(state.stage, nil, n == nil ? .skipped : .completed)
            if state.variant == .quick {
                return [record] + enterExercise(.regulate)
            }
            return [record] + advance(to: .interrupt)
        case (.intensity(.initial), .skip):
            return send(.rated(nil, tag: nil))

        // Interrupt.
        case (.interrupt, .finished), (.interrupt, .skip):
            return enterExercise(.regulate)

        // Get some distance (provoked + high), from Interrupt or Regulate.
        case (.interrupt, .getDistance), (.regulate, .getDistance):
            guard showsDistanceOption else { return [] }
            let record = EmergencyEffect.recordStage(state.stage, state.currentExercise, .steppedAway)
            push()
            state.lastExercise = state.currentExercise ?? state.lastExercise
            state.currentExercise = nil
            state.showBreatheNormally = false
            state.returnToFeedback = false
            state.choice = .timeOut
            state.stage = .feedback
            return [.stopCues, record, .recordChoice(.timeOut)]

        // Keep going after Quick.
        case (.keepGoingOffer, .keepGoing):
            state.variant = FlowConfig.keepGoingVariant
            state.extendedFromQuick = true
            return [.recordStage(.keepGoingOffer, nil, .completed)] + enterExercise(.regulate)
        case (.keepGoingOffer, .skip):
            return [.recordStage(.keepGoingOffer, nil, .skipped)] + advance(to: .choose)

        // Regulate / Refocus.
        case (.regulate, .finished), (.regulate, .skip), (.refocus, .finished), (.refocus, .skip):
            let completion: StageCompletion = (event == .skip) ? .skipped : .completed
            let record = EmergencyEffect.recordStage(state.stage, state.currentExercise, completion)
            push()                                   // snapshot keeps the exercise for Back
            state.lastExercise = state.currentExercise ?? state.lastExercise
            state.currentExercise = nil
            state.showBreatheNormally = false
            if state.returnToFeedback {
                state.returnToFeedback = false
                state.stage = .feedback
                return [.stopCues, record]
            }
            state.recheckAfter = state.stage
            state.stage = .intensity(.recheck)
            return [.stopCues, record]

        case (.regulate, .madeWorse), (.refocus, .madeWorse):
            guard let id = state.currentExercise else { return [] }
            state.excluded.insert(id)
            state.lastExercise = id
            state.madeWorseCount += 1
            if state.madeWorseCount >= 2 { state.suggestSafetyPlan = true }
            return [.stopCues, .rate(id, .worse), .recordStage(state.stage, id, .madeWorse)]
                + replaceExercise()

        case (.regulate, .declinedBreathing), (.regulate, .physicalSymptom):
            state.breathingDeclined = true
            let why: StageCompletion
            if event == .physicalSymptom {
                state.showBreatheNormally = true
                why = .physicalSymptom
            } else {
                why = .declinedBreathing
            }
            let record = EmergencyEffect.recordStage(.regulate, state.currentExercise, why)
            if let current = state.currentExercise,
               !ExerciseCatalog.exercise(current).usesBreath,
               event == .physicalSymptom {
                // Already a non-breath exercise: keep it, just show "breathe normally".
                return [.stopCues, record, .startExercise(current)]
            }
            return [.stopCues, record] + replaceExercise()

        case (.regulate, .switchExercise(let id)), (.refocus, .switchExercise(let id)):
            guard !state.excluded.contains(id), id != state.currentExercise else { return [] }
            guard let stage = exerciseStage(for: state.stage), ExerciseCatalog.exercise(id).stage == stage else {
                return []
            }
            if state.breathingDeclined && ExerciseCatalog.exercise(id).usesBreath { return [] }
            let record = EmergencyEffect.recordStage(state.stage, state.currentExercise, .switched)
            state.currentExercise = id
            return [.stopCues, record, .startExercise(id)]

        // Re-rating.
        case (.intensity(.recheck), .rated(let n, _)):
            if let n { state.latestIntensity = n }
            return routeAfterRecheck()
        case (.intensity(.recheck), .skip):
            return routeAfterRecheck()

        // Understand.
        case (.understand, .labelled(let label)):
            state.label = label
            return [.recordStage(state.stage, nil, .completed)] + advance(to: .choose)
        case (.understand, .skip):
            return [.recordStage(state.stage, nil, .skipped)] + advance(to: .choose)

        // Choose.
        case (.choose, .chose(let option)):
            guard option.isAllowed(atIntensity: effectiveIntensity, config: config) else { return [] }
            state.choice = option
            return [.recordChoice(option)] + advance(to: .feedback)
        case (.choose, .skip):
            return advance(to: .feedback)

        // Feedback.
        case (.feedback, .setUrgeOutcome(let value)):
            state.urgeOutcome = value
            return []
        case (.feedback, .rateSession(let rating, let finalValue)):
            if let finalValue { state.latestIntensity = finalValue }
            var effects: [EmergencyEffect] = []
            if let rating, let id = state.lastExercise { effects.append(.rate(id, rating)) }
            if rating == .worse {
                if let id = state.lastExercise { state.excluded.insert(id) }
                state.madeWorseCount += 1
                if state.madeWorseCount >= 2 || effectiveIntensity >= config.highThreshold {
                    state.suggestSafetyPlan = true
                }
                state.alternatives = alternativesAfterWorse()
                return effects + advance(to: .alternative)
            }
            state.stage = .done
            return effects + [.finish(.completed)]
        case (.feedback, .skip):
            state.stage = .done
            return [.finish(.completed)]

        // Alternative after "Made it worse".
        case (.alternative, .switchExercise(let id)):
            guard state.alternatives.contains(id), !state.excluded.contains(id) else { return [] }
            if state.breathingDeclined && ExerciseCatalog.exercise(id).usesBreath { return [] }
            push()
            state.stage = .regulate
            state.currentExercise = id
            state.returnToFeedback = true
            return [.startExercise(id)]
        case (.alternative, .stopForNow), (.alternative, .skip):
            state.stage = .done
            return [.finish(.completed)]

        // Crisis.
        case (.crisis, .leaveCrisis):
            let target = state.resumeStage ?? .done
            state.resumeStage = nil
            state.stage = target
            if target == .done { return [.finish(.crisis)] }
            if let id = state.currentExercise, target == .regulate || target == .refocus {
                return [.startExercise(id)]
            }
            return []

        default:
            return []
        }
    }

    // MARK: - Helpers

    private func exerciseStage(for stage: EmergencyStage) -> ExerciseStage? {
        switch stage {
        case .regulate: return .regulate
        case .refocus: return .refocus
        default: return nil
        }
    }

    private func alternativesAfterWorse() -> [ExerciseID] {
        var options = recommender.alternatives(for: .regulate, state: state)
        if let primary = recommender.primary(for: .regulate, state: state), !options.contains(primary) {
            options.insert(primary, at: 0)
        }
        if let last = state.lastExercise, ExerciseCatalog.exercise(last).usesBreath {
            options = options.filter { !ExerciseCatalog.exercise($0).usesBreath }
        }
        options = options.filter { !state.excluded.contains($0) }
        return Array(options.prefix(config.maxAlternatives))
    }

    private mutating func routeAfterRecheck() -> [EmergencyEffect] {
        let i = effectiveIntensity
        if state.variant == .quick {
            // Quick is a first step: offer to continue while intensity stays up.
            return advance(to: i >= config.keepGoingThreshold ? .keepGoingOffer : .choose)
        }
        if i >= config.highThreshold {
            if state.refocusLoops < config.maxRefocusLoops { return enterExercise(.refocus) }
            state.suggestSafetyPlan = true
            return advance(to: .choose)
        }
        if i > config.lowThreshold {
            if state.recheckAfter == .regulate { return enterExercise(.refocus) }
            return advance(to: .understand(.labelOnly))
        }
        return advance(to: .understand(.labelAndReframe))
    }

    private mutating func enterExercise(_ stage: ExerciseStage) -> [EmergencyEffect] {
        push()
        if stage == .refocus { state.refocusLoops += 1 }
        state.stage = stage == .refocus ? .refocus : .regulate
        state.currentExercise = recommender.primary(for: stage, state: state)
        guard let id = state.currentExercise else {
            // Provide nothing: go straight to the re-rating.
            state.recheckAfter = state.stage
            state.stage = .intensity(.recheck)
            return []
        }
        return [.startExercise(id)]
    }

    private mutating func replaceExercise() -> [EmergencyEffect] {
        let stage: ExerciseStage = state.stage == .refocus ? .refocus : .regulate
        state.currentExercise = recommender.primary(for: stage, state: state)
        if state.currentExercise == nil {
            state.currentExercise = recommender.alternatives(for: stage, state: state)
                .first { !state.excluded.contains($0) }
        }
        guard let id = state.currentExercise else {
            state.recheckAfter = state.stage
            state.stage = .intensity(.recheck)
            return []
        }
        return [.startExercise(id)]
    }

    private mutating func advance(to stage: EmergencyStage) -> [EmergencyEffect] {
        push()
        state.stage = stage
        return []
    }

    private mutating func push() {
        var snapshot = state
        snapshot.history = []
        state.history.append(snapshot)
        if state.history.count > 30 { state.history.removeFirst() }
    }

    private mutating func goBack() -> [EmergencyEffect] {
        guard state.stage != .done, var previous = state.history.popLast() else { return [] }
        // Keep what was learned in this session; only navigation is undone.
        previous.history = state.history
        previous.excluded = state.excluded
        previous.breathingDeclined = state.breathingDeclined
        previous.madeWorseCount = state.madeWorseCount
        previous.suggestSafetyPlan = state.suggestSafetyPlan
        previous.isPaused = false
        let declined = state.breathingDeclined
        let excluded = state.excluded
        func allowed(_ id: ExerciseID) -> Bool {
            !excluded.contains(id) && !(declined && ExerciseCatalog.exercise(id).usesBreath)
        }
        previous.alternatives = previous.alternatives.filter(allowed)
        if let current = previous.currentExercise, !allowed(current) {
            previous.currentExercise = nil
        }
        if previous.stage == .regulate || previous.stage == .refocus, previous.currentExercise == nil {
            let stage: ExerciseStage = previous.stage == .refocus ? .refocus : .regulate
            previous.currentExercise = recommender.primary(for: stage, state: previous)
                ?? recommender.alternatives(for: stage, state: previous).first(where: allowed)
            if previous.currentExercise == nil {
                previous.recheckAfter = previous.stage
                previous.stage = .intensity(.recheck)
            }
        }
        state = previous
        var effects: [EmergencyEffect] = [.stopCues]
        if let id = state.currentExercise, state.stage == .regulate || state.stage == .refocus {
            effects.append(.startExercise(id))
        }
        return effects
    }
}
