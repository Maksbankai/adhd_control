import Foundation

// Deterministic ranking of exercises for a stage. It uses only what the user told
// the app: profile choices, the intensity they tapped, the duration they picked,
// their own past ratings and favourites. It does not detect emotions or predict risk.

struct ProfileFlags: Sendable, Equatable {
    var selfDescribed: Set<FitTag> = []
    var breathingComfort: BreathingComfort = .neutral
    var dissociationProne = false
    var sensorySensitive = false
    var coldCautionAccepted = false
}

struct ExerciseStats: Sendable, Equatable {
    var ratedUses = 0
    var helped = 0
    var neutral = 0
    var worse = 0
    var worseLast30d = 0
    var worseLast90d = 0
    var lastRatingWasWorse = false
    /// mean(before - after) over uses with both ratings.
    var meanIntensityDrop: Double?

    static let empty = ExerciseStats()
}

struct RecommendationInput: Sendable {
    var stage: ExerciseStage
    var profile: ProfileFlags
    /// Effective intensity (unknown is treated as 7).
    var intensity: Int
    var tag: EmotionTag?
    var variant: DurationVariant
    var stats: [ExerciseID: ExerciseStats] = [:]
    var favourites: Set<ExerciseID> = []
    var sessionExcluded: Set<ExerciseID> = []
    var breathingDeclinedThisSession = false
}

enum ReasonCode: String, Sendable {
    case youRatedHelpful, favourite, quickFit
}

struct Recommendation: Sendable, Equatable {
    /// nil = provide nothing ("Breathe normally" + options).
    var primary: ExerciseID?
    /// Up to 3 alternatives, shown behind "Try something else".
    var alternatives: [ExerciseID]
    var reasons: [ExerciseID: [ReasonCode]]
}

struct RecommendationEngine: Sendable {
    var catalog: [Exercise] = ExerciseCatalog.all
    var highIntensity = 7

    func recommend(_ input: RecommendationInput) -> Recommendation {
        let ranked = rankedExercises(input)
        let primary = ranked.first(where: { canAutoPick($0, input) })?.id
        let alternatives = Array(ranked.map(\.id).filter { $0 != primary }.prefix(3))
        var reasons: [ExerciseID: [ReasonCode]] = [:]
        for ex in ranked {
            var r: [ReasonCode] = []
            let s = input.stats[ex.id] ?? .empty
            if s.helped > 0 && s.helped >= s.worse { r.append(.youRatedHelpful) }
            if input.favourites.contains(ex.id) { r.append(.favourite) }
            if input.variant == .quick && ex.typicalSeconds * 2 <= input.variant.maxSeconds(for: ex.stage) {
                r.append(.quickFit)
            }
            if !r.isEmpty { reasons[ex.id] = r }
        }
        return Recommendation(primary: primary, alternatives: alternatives, reasons: reasons)
    }

    /// Eligible exercises, best first. Deterministic and total ordering.
    /// Length is not a tie-break: the anger meta-analysis found no dose-response
    /// (addendum 2026-12-10), so shorter is not ranked as better. Catalogue order is
    /// only the last, arbitrary tie-break between otherwise equal options.
    func rankedExercises(_ input: RecommendationInput) -> [Exercise] {
        let scored = catalog
            .filter { isEligible($0, input) }
            .map { ex -> (ex: Exercise, score: Int, worse: Int) in
                (ex, score(ex, input), (input.stats[ex.id] ?? .empty).worseLast90d)
            }
        let sorted = scored.sorted { a, b in
            if a.score != b.score { return a.score > b.score }
            if a.worse != b.worse { return a.worse < b.worse }
            if a.ex.cognitiveLoad != b.ex.cognitiveLoad { return a.ex.cognitiveLoad < b.ex.cognitiveLoad }
            return a.ex.catalogIndex < b.ex.catalogIndex
        }
        return sorted.map { $0.ex }
    }

    /// Cold exposure / exercise are never auto-picked; two "made worse" in 30 days removes from primary.
    func canAutoPick(_ ex: Exercise, _ input: RecommendationInput) -> Bool {
        !ex.neverAutoPromote && (input.stats[ex.id] ?? .empty).worseLast30d < 2
    }

    func isEligible(_ ex: Exercise, _ input: RecommendationInput) -> Bool {
        // "Later, when calm" items (play-style movement) are never part of a route.
        if ex.libraryOnly { return false }
        if ex.stage != input.stage { return false }
        if input.sessionExcluded.contains(ex.id) { return false }
        if let tag = input.tag, ex.hiddenForTags.contains(tag) { return false }
        let avoidBreath = input.profile.breathingComfort == .avoid || input.breathingDeclinedThisSession
        if avoidBreath && ex.traits.contains(.usesBreath) { return false }
        if ex.traits.contains(.requiresHealthCaution) && !input.profile.coldCautionAccepted { return false }
        // Arousal-raising activity (jogging-type exercise, venting) is never recommended.
        if ex.traits.contains(.raisesArousal) { return false }
        if input.intensity >= highIntensity && ex.cognitiveLoad == .high { return false }
        if input.profile.dissociationProne && ex.traits.contains(.inwardBodyFocus) { return false }
        if ex.typicalSeconds > input.variant.maxSeconds(for: input.stage) { return false }
        return true
    }

    func score(_ ex: Exercise, _ input: RecommendationInput) -> Int {
        let s = input.stats[ex.id] ?? .empty
        let prior = ex.priorPoints
        let n = min(s.ratedUses, 5)
        var personal = prior
        if s.ratedUses > 0 {
            let helpRate = Double(2 * s.helped + s.neutral) / Double(2 * s.ratedUses)
            let drop = min(max(s.meanIntensityDrop ?? 0, 0), 5) / 5
            personal = Int((500 * helpRate + 500 * drop).rounded())
        }
        var blended = (prior * (5 - n) + personal * n) / 5
        if ex.neverAutoPromote { blended = min(blended, prior) }

        var total = blended
        total -= min(400 * s.worseLast90d, 1200)
        if s.lastRatingWasWorse { total -= 300 }
        if input.favourites.contains(ex.id) { total += 150 }
        if !ex.fits.isDisjoint(with: input.profile.selfDescribed) { total += 100 }
        if ex.bestIntensity.contains(input.intensity) { total += 100 }
        if (input.profile.dissociationProne || input.profile.sensorySensitive)
            && ex.traits.contains(.externalAnchor) {
            total += 100
        }
        if input.profile.breathingComfort == .likes && ex.traits.contains(.usesBreath) { total += 50 }
        // No bonus for shorter items in Quick: no evidence that shorter works better, and
        // Quick shortens every exercise anyway (fewer cycles). Eligibility still respects the budget.
        return total
    }
}

// MARK: - History

struct FeedbackSnapshot: Sendable, Equatable {
    var exerciseID: ExerciseID
    var rating: HelpRating
    var ratedAt: Date
    var intensityBefore: Int?
    var intensityAfter: Int?
}

enum HistorySummarizer {
    /// Pure: turns rating snapshots into per-exercise stats relative to `now`.
    static func summarize(_ feedback: [FeedbackSnapshot], now: Date) -> [ExerciseID: ExerciseStats] {
        var result: [ExerciseID: ExerciseStats] = [:]
        let day: TimeInterval = 86_400
        let grouped = Dictionary(grouping: feedback, by: { $0.exerciseID })
        for (id, items) in grouped {
            var s = ExerciseStats()
            let ordered = items.sorted { $0.ratedAt < $1.ratedAt }
            var drops: [Double] = []
            for f in ordered {
                s.ratedUses += 1
                switch f.rating {
                case .helped: s.helped += 1
                case .neutral: s.neutral += 1
                case .worse:
                    s.worse += 1
                    let age = now.timeIntervalSince(f.ratedAt)
                    if age <= 30 * day { s.worseLast30d += 1 }
                    if age <= 90 * day { s.worseLast90d += 1 }
                }
                if let before = f.intensityBefore, let after = f.intensityAfter {
                    drops.append(Double(before - after))
                }
            }
            s.lastRatingWasWorse = ordered.last?.rating == .worse
            if !drops.isEmpty { s.meanIntensityDrop = drops.reduce(0, +) / Double(drops.count) }
            result[id] = s
        }
        return result
    }
}
