import Foundation
import SwiftData
import Testing
@testable import Steady

@MainActor
@Suite("Persistence", .serialized)
struct PersistenceTests {

    @Test func sessionRoundTripAndCascadeDelete() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext

        let session = EmergencySession(startedAt: Date(), variant: .quick)
        session.initialIntensity = 8
        session.finalIntensity = 4
        session.outcome = .completed
        context.insert(session)
        let stage = StageResult(orderIndex: 0, stageKey: EmergencyStage.regulate.key,
                                exerciseID: .breathSlowExhale, completion: .completed)
        context.insert(stage)
        stage.session = session
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<EmergencySession>())
        #expect(fetched.count == 1)
        #expect(fetched.first?.outcome == .completed)
        #expect(fetched.first?.variant == .quick)
        #expect(fetched.first?.stages.count == 1)
        #expect(fetched.first?.stages.first?.exerciseID == .breathSlowExhale)
        #expect(try context.fetchCount(FetchDescriptor<StageResult>()) == 1)

        context.delete(session)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<EmergencySession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<StageResult>()) == 0)
    }

    @Test func profileIsASingleton() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let a = ProfileStore.current(context)
        a.profileKind = .both
        let b = ProfileStore.current(context)
        #expect(a === b)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)
        #expect(b.flags.selfDescribed == [.adhd, .bpd])
    }

    @Test func recorderMapsEffectsToRows() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let recorder = SessionRecorder(context: context, enabled: true, variant: .standard)
        var state = EmergencyState(variant: .standard)
        state.initialIntensity = 9
        state.latestIntensity = 5
        state.provoked = true
        state.urgeOutcome = .partly
        state.extendedFromQuick = true
        recorder.recordDanger(.no)
        recorder.recordStage(.regulate, exercise: .tenseRelease, completion: .completed, intensity: 9)
        recorder.rate(.tenseRelease, .helped, before: 9, after: 5)
        recorder.recordChoice(.okForNow)
        recorder.finish(.completed, state: state, rating: .helped)

        let session = try #require(try context.fetch(FetchDescriptor<EmergencySession>()).first)
        #expect(session.dangerAnswer == .no)
        #expect(session.outcome == .completed)
        #expect(session.initialIntensity == 9)
        #expect(session.finalIntensity == 5)
        #expect(session.choiceRaw == "okForNow")
        #expect(session.provoked == true)
        #expect(session.urgeOutcome == .partly)
        #expect(session.extendedFromQuick)
        #expect(session.stages.count == 1)
        let feedback = try context.fetch(FetchDescriptor<ExerciseFeedback>())
        #expect(feedback.count == 1)
        #expect(feedback.first?.rating == .helped)
        #expect(feedback.first?.sessionID == session.id)
    }

    @Test func recorderWritesNothingWithoutConsent() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let recorder = SessionRecorder(context: context, enabled: false, variant: .standard)
        recorder.rate(.tenseRelease, .worse, before: 8, after: nil)
        recorder.finish(.exited, state: EmergencyState(), rating: nil)
        #expect(try context.fetchCount(FetchDescriptor<EmergencySession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseFeedback>()) == 0)
    }

    @Test func feedbackFeedsTheEngine() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(ExerciseFeedback(exerciseID: .breathSlowExhale, rating: .worse))
        context.insert(ExerciseFeedback(exerciseID: .breathSlowExhale, rating: .worse))
        try context.save()
        let stats = ProfileStore.feedbackStats(context)
        #expect(stats[.breathSlowExhale]?.worseLast30d == 2)
        let recommender = EngineRecommender(profile: ProfileFlags(), stats: stats, favourites: [])
        var state = EmergencyState()
        state.latestIntensity = 8
        #expect(recommender.primary(for: .regulate, state: state) != .breathSlowExhale)
    }

    @Test func favouritesToggle() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        ProfileStore.toggleFavourite(.pressPalms, context: context)
        #expect(ProfileStore.favourites(context) == [.pressPalms])
        ProfileStore.toggleFavourite(.pressPalms, context: context)
        #expect(ProfileStore.favourites(context).isEmpty)
    }

    @Test func journalAndContactsRoundTrip() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let entry = JournalEntry(intensity: 6)
        entry.triggerNames = ["Work email", "Noise"]
        entry.note = "Walked away"
        context.insert(entry)
        context.insert(TrustedContact(name: "Sam", phone: "07700 900123"))
        let plan = ProfileStore.crisisPlan(context)
        plan.warningSigns = "Racing thoughts"
        try context.save()

        let entries = try context.fetch(FetchDescriptor<JournalEntry>())
        #expect(entries.first?.triggerNames == ["Work email", "Noise"])
        #expect(entries.first?.note == "Walked away")
        #expect(try context.fetch(FetchDescriptor<TrustedContact>()).first?.name == "Sam")
        #expect(ProfileStore.crisisPlan(context).warningSigns == "Racing thoughts")
    }

    @Test func deleteAllDataEmptiesTheStore() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let profile = ProfileStore.current(context)
        profile.onboardingCompleted = true
        profile.profileKind = .bpd
        context.insert(EmergencySession())
        context.insert(JournalEntry(intensity: 3))
        context.insert(TrustedContact(name: "Sam", phone: "123456"))
        context.insert(ExerciseFeedback(exerciseID: .tenseRelease, rating: .helped))
        try context.save()

        try DataEraser.deleteAll(in: context)

        #expect(try context.fetchCount(FetchDescriptor<EmergencySession>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<JournalEntry>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<TrustedContact>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseFeedback>()) == 0)
        let fresh = ProfileStore.current(context)
        #expect(fresh.onboardingCompleted == false)
        #expect(fresh.profileKind == .notSpecified)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)
    }

    @Test func statsSummaryCountsWithoutJudgement() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let now = Date()
        let done = EmergencySession(startedAt: now)
        done.outcome = .completed
        done.initialIntensity = 8
        done.finalIntensity = 4
        done.urgeOutcome = .yes
        let stopped = EmergencySession(startedAt: now)
        stopped.outcome = .exited
        stopped.urgeOutcome = .no
        context.insert(done)
        context.insert(stopped)
        var feedback: [ExerciseFeedback] = []
        for _ in 0..<3 {
            let f = ExerciseFeedback(exerciseID: .tenseRelease, rating: .helped, intensityBefore: 8, intensityAfter: 5)
            context.insert(f)
            feedback.append(f)
        }
        try context.save()
        let summary = StatsSummary.make(sessions: [done, stopped], feedback: feedback, journal: [],
                                        range: .all, now: now)
        #expect(summary.sessions == 2)
        #expect(summary.completed == 1)
        #expect(summary.stoppedEarly == 1)
        #expect(summary.averageBefore == 8)
        #expect(summary.averageAfter == 4)
        #expect(summary.urgeAvoided == 1)
        #expect(summary.urgePartly == 0)
        #expect(summary.urgeActedOn == 1)
        #expect(summary.urgeAnswered == 2)
        #expect(summary.tools.first?.id == .tenseRelease)
        #expect(summary.tools.first?.helped == 3)
    }
}
