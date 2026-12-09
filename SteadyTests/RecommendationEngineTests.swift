import Foundation
import Testing
@testable import Steady

@Suite("Recommendation engine")
struct RecommendationEngineTests {
    let engine = RecommendationEngine()

    func input(_ stage: ExerciseStage = .regulate, intensity: Int = 8,
               profile: ProfileFlags = ProfileFlags(), tag: EmotionTag? = nil,
               variant: DurationVariant = .standard,
               stats: [ExerciseID: ExerciseStats] = [:], favourites: Set<ExerciseID> = [],
               excluded: Set<ExerciseID> = [], declined: Bool = false) -> RecommendationInput {
        RecommendationInput(stage: stage, profile: profile, intensity: intensity, tag: tag, variant: variant,
                            stats: stats, favourites: favourites, sessionExcluded: excluded,
                            breathingDeclinedThisSession: declined)
    }

    @Test func everyExerciseIDHasACatalogueEntry() {
        for id in ExerciseID.allCases {
            #expect(ExerciseCatalog.all.contains { $0.id == id }, "missing \(id.rawValue)")
        }
        #expect(Set(ExerciseCatalog.all.map(\.catalogIndex)).count == ExerciseCatalog.all.count)
        #expect(ExerciseCatalog.all.allSatisfy { !$0.steps.isEmpty && !$0.purpose.isEmpty })
    }

    @Test func defaultsWithEmptyHistoryPreferSlowOutBreath() {
        let rec = engine.recommend(input())
        #expect(rec.primary == .breathSlowExhale)
        #expect(!rec.alternatives.contains(.breathSlowExhale))
        #expect(rec.alternatives.count <= 3)
    }

    @Test func oneWorseRatingDownRanks() {
        let stats: [ExerciseID: ExerciseStats] = [
            .breathSlowExhale: ExerciseStats(ratedUses: 1, helped: 0, neutral: 0, worse: 1,
                                             worseLast30d: 1, worseLast90d: 1, lastRatingWasWorse: true,
                                             meanIntensityDrop: nil)
        ]
        let withWorse = engine.score(ExerciseCatalog.exercise(.breathSlowExhale), input(stats: stats))
        let untouched = engine.score(ExerciseCatalog.exercise(.pulseCounting), input(stats: stats))
        #expect(withWorse < untouched)
        let rec = engine.recommend(input(stats: stats))
        #expect(rec.primary != .breathSlowExhale)
        #expect(rec.primary == .tenseRelease)
    }

    @Test func twoWorseRatingsIn30DaysRemoveFromPrimaryButKeepAsAlternative() {
        let stats: [ExerciseID: ExerciseStats] = [
            .breathSlowExhale: ExerciseStats(ratedUses: 2, helped: 0, neutral: 0, worse: 2,
                                             worseLast30d: 2, worseLast90d: 2, lastRatingWasWorse: true,
                                             meanIntensityDrop: nil)
        ]
        let rec = engine.recommend(input(stats: stats))
        #expect(rec.primary != .breathSlowExhale)
        let ranked = engine.rankedExercises(input(stats: stats)).map(\.id)
        #expect(ranked.contains(.breathSlowExhale))
    }

    @Test func breathingUncomfortableExcludesBreathing() {
        var profile = ProfileFlags()
        profile.breathingComfort = .avoid
        for intensity in [2, 5, 9] {
            let ranked = engine.rankedExercises(input(intensity: intensity, profile: profile))
            #expect(!ranked.isEmpty)
            #expect(ranked.allSatisfy { !$0.usesBreath })
        }
        let declined = engine.rankedExercises(input(declined: true))
        #expect(declined.allSatisfy { !$0.usesBreath })
    }

    @Test func dissociationPrefersGroundingAndAvoidsInwardFocus() {
        var plain = ProfileFlags()
        plain.breathingComfort = .avoid
        var dissociation = plain
        dissociation.dissociationProne = true

        let without = engine.recommend(input(profile: plain)).primary
        let with = engine.recommend(input(profile: dissociation)).primary
        #expect(without == .tenseRelease)
        #expect(with.map { ExerciseCatalog.exercise($0).traits.contains(.externalAnchor) } == true)

        let ranked = engine.rankedExercises(input(intensity: 5, profile: dissociation))
        #expect(!ranked.contains { $0.traits.contains(.inwardBodyFocus) })

        let refocus = engine.recommend(input(.refocus, profile: dissociation)).primary
        #expect(refocus.map { ExerciseCatalog.exercise($0).traits.contains(.externalAnchor) } == true)
    }

    @Test func favouritesAreBoosted() {
        var profile = ProfileFlags()
        profile.breathingComfort = .avoid
        #expect(engine.recommend(input(profile: profile)).primary == .tenseRelease)
        let rec = engine.recommend(input(profile: profile, favourites: [.pressPalms]))
        #expect(rec.primary == .pressPalms)
        #expect(rec.reasons[.pressPalms]?.contains(.favourite) == true)
    }

    @Test func coldAndExerciseAreNeverAutoPicked() {
        var profile = ProfileFlags()
        profile.coldCautionAccepted = true
        var stats: [ExerciseID: ExerciseStats] = [:]
        for id in [ExerciseID.coldCheeks, .slowStretch] {
            stats[id] = ExerciseStats(ratedUses: 10, helped: 10, neutral: 0, worse: 0,
                                      worseLast30d: 0, worseLast90d: 0, lastRatingWasWorse: false,
                                      meanIntensityDrop: 5)
        }
        for intensity in 0...10 {
            for variant in DurationVariant.allCases {
                let rec = engine.recommend(input(intensity: intensity, profile: profile, variant: variant,
                                                 stats: stats, favourites: [.coldCheeks, .slowStretch]))
                #expect(rec.primary != .coldCheeks)
                #expect(rec.primary != .slowStretch)
            }
        }
        // Ratings can never lift them above their evidence default.
        let cold = ExerciseCatalog.exercise(.coldCheeks)
        let base = engine.score(cold, input(intensity: 8, profile: profile))
        let rated = engine.score(cold, input(intensity: 8, profile: profile, stats: stats))
        #expect(rated <= base)
    }

    @Test func coldNeedsHealthCaution() {
        let ranked = engine.rankedExercises(input(intensity: 9)).map(\.id)
        #expect(!ranked.contains(.coldCheeks))
        var profile = ProfileFlags()
        profile.coldCautionAccepted = true
        let withGate = engine.rankedExercises(input(intensity: 9, profile: profile)).map(\.id)
        #expect(withGate.contains(.coldCheeks))
    }

    @Test func highIntensityExcludesHighLoad() {
        let ranked = engine.rankedExercises(input(.understand, intensity: 8))
        #expect(ranked.allSatisfy { $0.cognitiveLoad != .high })
        let low = engine.rankedExercises(input(.understand, intensity: 2)).map(\.id)
        #expect(low.contains(.anotherWay))
    }

    @Test func sessionExclusionIsRespected() {
        let ranked = engine.rankedExercises(input(excluded: [.breathSlowExhale, .tenseRelease])).map(\.id)
        #expect(!ranked.contains(.breathSlowExhale))
        #expect(!ranked.contains(.tenseRelease))
    }

    @Test func helpfulRatingsRaiseScore() {
        let id = ExerciseID.pulseCounting
        let helped: [ExerciseID: ExerciseStats] = [
            id: ExerciseStats(ratedUses: 5, helped: 5, neutral: 0, worse: 0, worseLast30d: 0, worseLast90d: 0,
                              lastRatingWasWorse: false, meanIntensityDrop: 4)
        ]
        let before = engine.score(ExerciseCatalog.exercise(id), input())
        let after = engine.score(ExerciseCatalog.exercise(id), input(stats: helped))
        #expect(after > before)
        #expect(engine.recommend(input(stats: helped)).primary == id)
    }

    @Test func identicalInputGivesIdenticalOutput() {
        let first = engine.recommend(input(.refocus, intensity: 6, tag: .hurt))
        for _ in 0..<100 {
            #expect(engine.recommend(input(.refocus, intensity: 6, tag: .hurt)) == first)
        }
    }

    @Test func quickVariantRespectsTimeBudget() {
        let ranked = engine.rankedExercises(input(.refocus, variant: .quick))
        #expect(ranked.allSatisfy { $0.typicalSeconds <= DurationVariant.quick.maxSeconds(for: .refocus) })
    }

    @Test func historySummarizerWindows() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let day: TimeInterval = 86_400
        let feedback = [
            FeedbackSnapshot(exerciseID: .tenseRelease, rating: .worse, ratedAt: now.addingTimeInterval(-10 * day),
                             intensityBefore: 8, intensityAfter: 9),
            FeedbackSnapshot(exerciseID: .tenseRelease, rating: .worse, ratedAt: now.addingTimeInterval(-60 * day),
                             intensityBefore: nil, intensityAfter: nil),
            FeedbackSnapshot(exerciseID: .tenseRelease, rating: .helped, ratedAt: now.addingTimeInterval(-200 * day),
                             intensityBefore: 8, intensityAfter: 4)
        ]
        let stats = HistorySummarizer.summarize(feedback, now: now)[.tenseRelease]
        #expect(stats?.ratedUses == 3)
        #expect(stats?.worseLast30d == 1)
        #expect(stats?.worseLast90d == 2)
        #expect(stats?.lastRatingWasWorse == true)
        #expect(stats?.meanIntensityDrop == 1.5)   // (−1 + 4) / 2, missing ratings ignored
    }

    @Test func engineRecommenderUsesSessionState() {
        let rec = EngineRecommender(profile: ProfileFlags(), stats: [:], favourites: [])
        var state = EmergencyState(variant: .standard)
        state.latestIntensity = 8
        #expect(rec.primary(for: .regulate, state: state) == .breathSlowExhale)
        state.breathingDeclined = true
        let next = rec.primary(for: .regulate, state: state)
        #expect(next.map { !ExerciseCatalog.exercise($0).usesBreath } == true)
        #expect(!rec.alternatives(for: .regulate, state: state).contains(.breathSlowExhale))
    }
}
