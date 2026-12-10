import Testing
@testable import Steady

@Suite("Emergency flow")
struct EmergencyFlowTests {

    @Test("Danger yes / not sure goes straight to crisis", arguments: [DangerAnswer.yes, DangerAnswer.notSure])
    func dangerGoesStraightToCrisis(_ answer: DangerAnswer) {
        var flow = EmergencyFlow.make()
        let effects = flow.send(.answeredDanger(answer))
        #expect(flow.state.stage == .crisis)
        #expect(effects.contains(.markCrisisShown))
        #expect(flow.state.currentExercise == nil)
        // Ordinary flow stops: stage events are ignored while in crisis.
        _ = flow.send(.finished)
        _ = flow.send(.rated(5, tag: nil))
        #expect(flow.state.stage == .crisis)
    }

    @Test func leavingCrisisReturnsToIntensity() {
        var flow = EmergencyFlow.make()
        _ = flow.send(.answeredDanger(.yes))
        _ = flow.send(.leaveCrisis)
        #expect(flow.state.stage == .intensity(.initial))
    }

    @Test func dangerNoGoesToIntensity() {
        var flow = EmergencyFlow.make()
        _ = flow.send(.answeredDanger(.no))
        #expect(flow.state.stage == .intensity(.initial))
    }

    @Test("Routing after regulate", arguments: zip([9, 5, 2],
                                                    [EmergencyStage.refocus, .refocus, .understand(.labelAndReframe)]))
    func routingAfterRegulate(intensity: Int, expected: EmergencyStage) {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(9, tag: .anger), .finished, .finished, .rated(intensity, tag: nil)])
        #expect(flow.state.stage == expected)
    }

    @Test func mediumAfterRefocusGoesToLabelOnly() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(6, tag: .hurt), .finished, .finished,
                  .rated(5, tag: nil), .finished, .rated(5, tag: nil)])
        #expect(flow.state.stage == .understand(.labelOnly))
    }

    @Test func quickVariantSkipsInterruptAndRefocus() {
        var flow = EmergencyFlow.make(.quick)
        flow.run([.answeredDanger(.no), .rated(7, tag: nil)])
        #expect(flow.state.stage == .regulate)
        flow.run([.finished, .rated(3, tag: nil)])
        // Calm enough: no "keep going" offer, straight to Choose.
        #expect(flow.state.stage == .choose)
    }

    @Test func quickThenKeepGoingContinuesIntoLongerRegulate() {
        var flow = EmergencyFlow.make(.quick)
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .rated(6, tag: nil)])
        #expect(flow.state.stage == .keepGoingOffer)
        let effects = flow.send(.keepGoing)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.variant == FlowConfig.keepGoingVariant)
        #expect(flow.state.extendedFromQuick)
        #expect(flow.state.currentExercise != nil)
        #expect(effects.contains(.recordStage(.keepGoingOffer, nil, .completed)))
        #expect(effects.contains { if case .startExercise = $0 { return true } else { return false } })
        // Now a full sequence: re-rate, then normal routing (not Quick's shortcut to Choose).
        flow.run([.finished, .rated(2, tag: nil)])
        #expect(flow.state.stage == .understand(.labelAndReframe))
    }

    @Test func quickKeepGoingNotNowGoesToChoose() {
        var flow = EmergencyFlow.make(.quick)
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .rated(5, tag: nil)])
        #expect(flow.state.stage == .keepGoingOffer)
        let effects = flow.send(.skip)
        #expect(flow.state.stage == .choose)
        #expect(!flow.state.extendedFromQuick)
        #expect(flow.state.variant == .quick)
        #expect(effects.contains(.recordStage(.keepGoingOffer, nil, .skipped)))
        // Crisis is still one tap away from the offer.
        var offer = EmergencyFlow.make(.quick)
        offer.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .skip])
        #expect(offer.state.stage == .keepGoingOffer)
        _ = offer.send(.openCrisis)
        #expect(offer.state.stage == .crisis)
        _ = offer.send(.leaveCrisis)
        #expect(offer.state.stage == .keepGoingOffer)
    }

    @Test func keepGoingIsIgnoredOutsideTheOffer() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished])
        #expect(flow.send(.keepGoing).isEmpty)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.variant == .standard)
    }

    @Test func provokedAndHighSurfacesDistanceOption() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .setProvoked(true), .rated(8, tag: .anger)])
        #expect(flow.state.provoked == true)
        #expect(flow.state.stage == .interrupt)
        #expect(flow.showsDistanceOption)
        _ = flow.send(.finished)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.currentExercise != nil)   // breathing still offered alongside
        #expect(flow.showsDistanceOption)
        let current = flow.state.currentExercise
        let effects = flow.send(.getDistance)
        #expect(flow.state.stage == .feedback)
        #expect(flow.state.choice == .timeOut)
        #expect(effects.contains(.recordChoice(.timeOut)))
        #expect(effects.contains(.recordStage(.regulate, current, .steppedAway)))
        #expect(effects.contains(.stopCues))
    }

    @Test func provokedQuickHighShowsDistanceOnRegulate() {
        var flow = EmergencyFlow.make(.quick)
        flow.run([.answeredDanger(.no), .setProvoked(true), .rated(9, tag: nil)])
        #expect(flow.state.stage == .regulate)
        #expect(flow.showsDistanceOption)
    }

    @Test("No distance option unless provoked and 7+",
          arguments: [(Bool?.none, 9), (Bool?.some(false), 9), (Bool?.some(true), 6)])
    func noDistanceOptionOtherwise(provoked: Bool?, intensity: Int) {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .setProvoked(provoked), .rated(intensity, tag: nil)])
        #expect(flow.state.stage == .interrupt)
        #expect(!flow.showsDistanceOption)
        #expect(flow.send(.getDistance).isEmpty)
        #expect(flow.state.stage == .interrupt)
        _ = flow.send(.finished)
        #expect(!flow.showsDistanceOption)
    }

    @Test func distanceOptionNotShownOnRefocusOrLaterStages() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .setProvoked(true), .rated(9, tag: nil), .finished, .finished,
                  .rated(9, tag: nil)])
        #expect(flow.state.stage == .refocus)
        #expect(!flow.showsDistanceOption)
    }

    @Test func urgeOutcomeIsStoredOnFeedback() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished,
                  .rated(2, tag: nil), .skip, .chose(.okForNow)])
        #expect(flow.state.stage == .feedback)
        _ = flow.send(.setUrgeOutcome(.partly))
        #expect(flow.state.urgeOutcome == .partly)
        _ = flow.send(.setUrgeOutcome(nil))
        #expect(flow.state.urgeOutcome == nil)
        _ = flow.send(.setUrgeOutcome(.yes))
        let effects = flow.send(.rateSession(.helped, finalIntensity: 2))
        #expect(effects.contains(.finish(.completed)))
        #expect(flow.state.urgeOutcome == .yes)
        // Ignored outside the feedback screen.
        var early = EmergencyFlow.make()
        early.run([.answeredDanger(.no), .setUrgeOutcome(.no)])
        #expect(early.state.urgeOutcome == nil)
    }

    @Test func skippedRatingIsTreatedAsHigh() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .skip, .skip, .skip, .skip])
        // Unknown intensity = 7, so the recheck routes to refocus, never to understand.
        #expect(flow.state.stage == .refocus)
        #expect(flow.effectiveIntensity == 7)
    }

    @Test func skipAdvancesEveryStage() {
        var flow = EmergencyFlow.make()
        flow.run([.skip])
        #expect(flow.state.stage == .intensity(.initial))
        flow.run([.rated(2, tag: nil), .skip])
        #expect(flow.state.stage == .regulate)
        flow.run([.skip])
        #expect(flow.state.stage == .intensity(.recheck))
        flow.run([.rated(2, tag: nil), .skip])
        #expect(flow.state.stage == .choose)
        flow.run([.skip])
        #expect(flow.state.stage == .feedback)
        let effects = flow.send(.skip)
        #expect(flow.state.stage == .done)
        #expect(effects.contains(.finish(.completed)))
    }

    @Test func exitFromAnyStageFinishesAsExited() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished])
        #expect(flow.state.stage == .regulate)
        let effects = flow.send(.exit)
        #expect(flow.state.stage == .done)
        #expect(effects.contains(.finish(.exited)))
        #expect(effects.contains(.stopCues))
        // Nothing happens after done.
        #expect(flow.send(.openCrisis).isEmpty)
        #expect(flow.send(.exit).isEmpty)
    }

    @Test func madeWorseOffersDifferentExerciseAndRecordsRating() {
        var flow = EmergencyFlow.make(.quick)
        flow.run([.answeredDanger(.no), .rated(8, tag: nil)])
        #expect(flow.state.currentExercise == .breathSlowExhale)
        let effects = flow.send(.madeWorse)
        #expect(effects.contains(.rate(.breathSlowExhale, .worse)))
        #expect(effects.contains(.startExercise(.tenseRelease)))
        #expect(flow.state.currentExercise == .tenseRelease)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.excluded.contains(.breathSlowExhale))
    }

    @Test func secondMadeWorseSuggestsSafetyPlan() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .madeWorse, .madeWorse])
        #expect(flow.state.suggestSafetyPlan)
        #expect(flow.state.currentExercise == .pulseCounting)
    }

    @Test func feedbackMadeWorseOffersAlternativeImmediately() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished,
                  .rated(2, tag: nil), .skip, .chose(.okForNow)])
        #expect(flow.state.stage == .feedback)
        #expect(flow.state.lastExercise == .breathSlowExhale)
        let effects = flow.send(.rateSession(.worse, finalIntensity: 6))
        #expect(effects.contains(.rate(.breathSlowExhale, .worse)))
        #expect(!effects.contains(.finish(.completed)))
        #expect(flow.state.stage == .alternative)
        #expect(!flow.state.alternatives.isEmpty)
        // Breath was used, so alternatives are non-breath.
        #expect(flow.state.alternatives.allSatisfy { !ExerciseCatalog.exercise($0).usesBreath })

        let pick = flow.state.alternatives[0]
        _ = flow.send(.switchExercise(pick))
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.currentExercise == pick)
        _ = flow.send(.finished)
        #expect(flow.state.stage == .feedback)
        let done = flow.send(.rateSession(.helped, finalIntensity: 3))
        #expect(done.contains(.rate(pick, .helped)))
        #expect(flow.state.stage == .done)
    }

    @Test func alternativeStopForNowFinishes() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished,
                  .rated(2, tag: nil), .skip, .skip, .rateSession(.worse, finalIntensity: nil)])
        #expect(flow.state.stage == .alternative)
        let effects = flow.send(.stopForNow)
        #expect(effects.contains(.finish(.completed)))
        #expect(flow.state.stage == .done)
    }

    @Test func declinedBreathingNeverReturnsABreathExercise() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished])
        #expect(flow.state.currentExercise == .breathSlowExhale)
        _ = flow.send(.declinedBreathing)
        #expect(flow.state.currentExercise.map { !ExerciseCatalog.exercise($0).usesBreath } == true)
        #expect(flow.state.breathingDeclined)
        // Switching to a breath exercise is refused for the rest of the session.
        let before = flow.state.currentExercise
        _ = flow.send(.switchExercise(.breathSlowExhale))
        #expect(flow.state.currentExercise == before)
    }

    @Test func physicalSymptomShowsBreatheNormally() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .physicalSymptom])
        #expect(flow.state.showBreatheNormally)
        #expect(flow.state.currentExercise == .tenseRelease)
    }

    @Test func comorbidProfileSuggestsSafetyPlanAfterOneLoop() {
        var flow = EmergencyFlow.make(config: FlowConfig.forProfile(.both))
        flow.run([.answeredDanger(.no), .rated(9, tag: nil), .finished, .finished,
                  .rated(9, tag: nil), .finished, .rated(9, tag: nil)])
        #expect(flow.state.stage == .choose)
        #expect(flow.state.suggestSafetyPlan)
        #expect(flow.state.refocusLoops == 1)
    }

    @Test func defaultProfileLoopsTwiceBeforeSafetyPlan() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(9, tag: nil), .finished, .finished,
                  .rated(9, tag: nil), .finished, .rated(9, tag: nil)])
        #expect(flow.state.stage == .refocus)
        flow.run([.finished, .rated(9, tag: nil)])
        #expect(flow.state.stage == .choose)
        #expect(flow.state.suggestSafetyPlan)
    }

    @Test func pauseIgnoresStageEvents() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished])
        _ = flow.send(.pause)
        #expect(flow.state.isPaused)
        _ = flow.send(.finished)
        _ = flow.send(.skip)
        _ = flow.send(.madeWorse)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.currentExercise == .breathSlowExhale)
        let effects = flow.send(.resume)
        #expect(!flow.state.isPaused)
        #expect(effects.contains(.startExercise(.breathSlowExhale)))
    }

    @Test func crisisReachableWhilePaused() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .pause])
        _ = flow.send(.openCrisis)
        #expect(flow.state.stage == .crisis)
        #expect(!flow.state.isPaused)
    }

    @Test func backKeepsLearnedExclusions() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(8, tag: nil), .finished, .madeWorse, .finished])
        #expect(flow.state.stage == .intensity(.recheck))
        _ = flow.send(.back)
        #expect(flow.state.stage == .regulate)
        #expect(flow.state.excluded.contains(.breathSlowExhale))
        #expect(flow.state.currentExercise != .breathSlowExhale)
    }

    @Test func prosConsNotAllowedWhileHigh() {
        var flow = EmergencyFlow.make()
        flow.run([.answeredDanger(.no), .rated(9, tag: nil), .finished, .finished,
                  .rated(9, tag: nil), .finished, .rated(9, tag: nil), .finished, .rated(9, tag: nil)])
        #expect(flow.state.stage == .choose)
        _ = flow.send(.chose(.prosCons))
        #expect(flow.state.stage == .choose)
        _ = flow.send(.chose(.timeOut))
        #expect(flow.state.stage == .feedback)
    }

    @Test func crisisReachableFromEveryStage() {
        let paths: [[EmergencyEvent]] = [
            [],
            [.answeredDanger(.no)],
            [.answeredDanger(.no), .rated(8, tag: nil)],
            [.answeredDanger(.no), .rated(8, tag: nil), .finished],
            [.answeredDanger(.no), .rated(8, tag: nil), .finished, .finished],
            [.answeredDanger(.no), .rated(8, tag: nil), .finished, .finished, .rated(8, tag: nil)],
            [.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished, .rated(2, tag: nil)],
            [.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished, .rated(2, tag: nil), .skip],
            [.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished, .rated(2, tag: nil), .skip, .skip],
            [.answeredDanger(.no), .rated(5, tag: nil), .finished, .finished, .rated(2, tag: nil), .skip, .skip,
             .rateSession(.worse, finalIntensity: nil)]
        ]
        for path in paths {
            var flow = EmergencyFlow.make()
            flow.run(path)
            let from = flow.state.stage
            let effects = flow.send(.openCrisis)
            #expect(flow.state.stage == .crisis, "from \(from.key)")
            #expect(effects.contains(.markCrisisShown))
            _ = flow.send(.leaveCrisis)
            #expect(flow.state.stage == from, "returns to \(from.key)")
        }
    }

    @Test func fuzzInvariantsHold() {
        var rng = SplitMix64(seed: 42)
        let events: [EmergencyEvent] = [
            .answeredDanger(.no), .answeredDanger(.yes), .answeredDanger(.notSure),
            .rated(0, tag: nil), .rated(3, tag: .hurt), .rated(5, tag: nil), .rated(8, tag: .anger),
            .rated(10, tag: nil), .rated(nil, tag: nil), .finished, .skip, .back, .pause, .resume,
            .madeWorse, .declinedBreathing, .physicalSymptom, .labelled("Hurt"),
            .chose(.okForNow), .chose(.prosCons), .chose(.timeOut),
            .rateSession(.helped, finalIntensity: 2), .rateSession(.worse, finalIntensity: 8),
            .switchExercise(.pressPalms), .switchExercise(.breathSlowExhale), .stopForNow,
            .openCrisis, .leaveCrisis, .setVariant(.quick),
            .setProvoked(true), .keepGoing, .getDistance, .setUrgeOutcome(.partly)
        ]
        for _ in 0..<300 {
            var flow = EmergencyFlow.make()
            var wasPaused = false
            for _ in 0..<40 {
                let event = events[Int(rng.next() % UInt64(events.count))]
                let stageBefore = flow.state.stage
                _ = flow.send(event)
                let s = flow.state
                // 1. No cognitive stage while intensity is high.
                if s.stage.isCognitive {
                    #expect(flow.effectiveIntensity < 7)
                }
                // 2. "Get some distance" only with provoked + high, on Interrupt / Regulate.
                if flow.showsDistanceOption {
                    #expect(s.provoked == true && flow.effectiveIntensity >= 7)
                }
                // 3. Excluded exercises are never current.
                if let current = s.currentExercise, s.stage == .regulate || s.stage == .refocus {
                    #expect(!s.excluded.contains(current))
                    // 4. No breath exercise after declining breathing.
                    if s.breathingDeclined { #expect(!ExerciseCatalog.exercise(current).usesBreath) }
                }
                // 5. Paused ignores stage events.
                if wasPaused {
                    switch event {
                    case .resume, .exit, .openCrisis, .back, .pause: break
                    default: #expect(s.stage == stageBefore)
                    }
                }
                wasPaused = s.isPaused
                if s.stage == .done { break }
            }
        }
    }
}
