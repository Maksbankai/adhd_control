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
        // Equal priors: the next option is the next equal-scored item in catalogue order.
        #expect(rec.primary == .breathEasy)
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

    // MARK: - Research update 2026-12-10

    @Test func calmingTechniquesStartWithEqualPriors() {
        // Addendum B1: no technique is ranked above another by evidence category.
        let calming = ExerciseCatalog.regulate.filter { !$0.traits.contains(.requiresHealthCaution) }
        #expect(calming.count >= 7)
        #expect(calming.allSatisfy { $0.priorPoints == ExerciseCatalog.calmingPrior })
        // Equal inputs give equal scores across breathing, relaxation, counting and grounding.
        let ids: [ExerciseID] = [.breathSlowExhale, .breathEasy, .tenseRelease, .pulseCounting, .pressPalms]
        let scores = Set(ids.map { engine.score(ExerciseCatalog.exercise($0), input(intensity: 8)) })
        #expect(scores.count == 1)
    }

    @Test func quickHasNoBuiltInPreferenceForShorterItems() {
        // No dose-response evidence: Quick does not boost short items over equal ones.
        let quick = engine.score(ExerciseCatalog.exercise(.pressPalms), input(variant: .quick))
        let standard = engine.score(ExerciseCatalog.exercise(.pressPalms), input(variant: .standard))
        #expect(quick == standard)
        #expect(engine.recommend(input(variant: .quick)).primary == .breathSlowExhale)
    }

    @Test func autoPickableRegulateItemsGuideAttention() {
        // Addendum A4: count, pacer, "notice ..." rather than silent holding.
        let items = ExerciseCatalog.regulate.filter { !$0.neverAutoPromote }
        #expect(!items.isEmpty)
        for ex in items {
            #expect(ex.traits.contains(.guidedAttention), "\(ex.id.rawValue) has no guided attention")
        }
    }

    @Test func joggingAndVentingAreNeverRecommended() {
        // Nothing in a route mentions jogging, running, venting or hitting, in either language.
        let banned: [AppLanguage: [String]] = [
            .en: ["jog", "running", "vent", "punch", "hit "],
            .pl: ["bieg", "jogging", "wyżyj", "wyładuj", "uderz", "walnij", "bij "]
        ]
        for ex in ExerciseCatalog.all where !ex.libraryOnly {
            for (lang, words) in banned {
                let copy = ([ex.name(lang), ex.purpose(lang)] + ex.steps.map { $0.text(lang) })
                    .joined(separator: " ").lowercased()
                for word in words {
                    #expect(!copy.contains(word), "\(ex.id.rawValue) [\(lang.rawValue)] mentions \(word)")
                }
            }
        }
        // Play-style movement is a library-only "later, when calm" item.
        let play = ExerciseCatalog.exercise(.playLater)
        #expect(play.libraryOnly)
        #expect(play.neverAutoPromote)
        #expect(play.traits.contains(.raisesArousal))
        #expect(play.stage == .later)

        var profiles: [ProfileFlags] = [ProfileFlags()]
        var cold = ProfileFlags()
        cold.coldCautionAccepted = true
        cold.selfDescribed = [.adhd, .bpd]
        profiles.append(cold)
        let loved: [ExerciseID: ExerciseStats] = [
            .playLater: ExerciseStats(ratedUses: 10, helped: 10, neutral: 0, worse: 0, worseLast30d: 0,
                                      worseLast90d: 0, lastRatingWasWorse: false, meanIntensityDrop: 5)
        ]
        for stage in ExerciseStage.allCases {
            for intensity in [0, 3, 5, 7, 10] {
                for variant in DurationVariant.allCases {
                    for profile in profiles {
                        let i = input(stage, intensity: intensity, profile: profile, tag: .anger, variant: variant,
                                      stats: loved, favourites: [.playLater])
                        let rec = engine.recommend(i)
                        let ranked = engine.rankedExercises(i)
                        #expect(ranked.allSatisfy { !$0.libraryOnly && !$0.traits.contains(.raisesArousal) })
                        #expect(rec.primary != .playLater)
                        #expect(!rec.alternatives.contains(.playLater))
                    }
                }
            }
        }
    }

    @Test func userFacingCopyIsPlainAndMakesNoMindfulnessClaims() {
        // Addendum D2 and D5: no therapy jargon, no claim that mindfulness helps emotions in ADHD.
        let jargon = ["DBT", "STOP", "Opposite action", "PMR", "TIPP", "dialectical", "dialektyczn"]
        for ex in ExerciseCatalog.all {
            for lang in AppLanguage.allCases {
                let copy = ex.allCopy(lang).joined(separator: " ")
                for word in jargon {
                    #expect(!copy.contains(word), "\(ex.id.rawValue) [\(lang.rawValue)] uses \(word)")
                }
                #expect(!copy.lowercased().contains("mindful"), "\(ex.id.rawValue) mentions mindfulness")
                #expect(!copy.lowercased().contains("uważnoś"), "\(ex.id.rawValue) mentions mindfulness (pl)")
            }
        }
        #expect(ExerciseCatalog.exercise(.tenseRelease).name(.en).lowercased().contains("relaxation"))
        #expect(ExerciseCatalog.exercise(.letGo).name(.en).lowercased().contains("relaxation"))
        #expect(ExerciseCatalog.exercise(.tenseRelease).name(.pl).lowercased().contains("relaksacja"))
        #expect(ExerciseCatalog.exercise(.letGo).name(.pl).lowercased().contains("relaksacja"))
        #expect(Disclaimer.text(.en).contains("practice aid"))
        #expect(Disclaimer.text(.en).contains("alongside care"))
        #expect(Disclaimer.text(.en).contains("not treatment"))
        #expect(Disclaimer.text(.pl).contains("nie leczenie"))
        #expect(Disclaimer.text(.pl).contains("numer alarmowy"))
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
