import Foundation
import Observation
import SwiftData
import SwiftUI

/// One visit to the mini activities, from the tap on the pearl to the way back:
/// a situation to recognise, the activity, "how is it now?", and a soft ending.
/// The rating is never stored: it only decides what to offer next.
@MainActor
@Observable
final class MiniFlow: Identifiable {
    enum Start: Equatable {
        case draw
        case game(MiniGameID)
        case item(UUID)
    }

    enum Phase: Hashable {
        /// The pearl shows a situation: is it about me?
        case draw
        case playing(MiniGameID)
        /// The activity is over. `asks`: "how is it now?".
        case result(MiniGameID, title: String, subtitle: String?, asks: Bool)
        /// "The same" or "worse".
        case other(worse: Bool)
        /// Worse, and nothing more for today: people and the safety plan.
        case hard
        case ending
    }

    enum Rating { case lighter, same, worse }

    /// Something that needs no thinking.
    enum Offer: Hashable, Identifiable {
        case game(MiniGameID)
        case exercise(ExerciseID)
        var id: Self { self }
    }

    let id = UUID()
    /// Where it grows from and shrinks back to, in global coordinates.
    let origin: CGPoint
    let originSize: CGFloat

    private(set) var phase: Phase
    /// The activity behind the situation on the pearl.
    private(set) var offered: MiniGameID?
    /// The waiting thing this visit is about.
    var itemID: UUID?
    /// Closing the activity gives that thing up, e.g. a running two-minute timer.
    @ObservationIgnored var dropsItemOnClose = false
    private(set) var offers: [Offer] = []
    /// Changes with every start, so "once more" begins from scratch.
    private(set) var round = 0
    /// Typed text that is not kept anywhere yet: ask before closing.
    var draftAtRisk = false
    /// Another activity that fits what came out of this one. Offered at the end instead of "once more".
    var suggestion: MiniGameID?
    /// Words to carry over into `suggestion`, so they are not typed twice.
    @ObservationIgnored var handover: String?
    /// The things somebody has just put in order from cold to warm, for the last screen.
    @ObservationIgnored var stones: [ColderWarmerView.Stone] = []
    /// What came over from the activity before this one.
    private(set) var task: String?
    /// Help on top of the activity; the activity keeps waiting underneath.
    var help: MiniHelp?
    /// A dark screen for the time right before sleep.
    var isNight = false
    /// 0–1: how far the background has cooled down.
    var cooling = 0.0

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var shown: [MiniGameID] = []
    @ObservationIgnored private var last: MiniGameID?
    @ObservationIgnored private var pool = 0
    @ObservationIgnored private var strongPool = false

    init(_ start: Start, context: ModelContext, origin: CGPoint = .zero, originSize: CGFloat = 60) {
        self.context = context
        self.origin = origin
        self.originSize = originSize
        self.phase = .draw
        switch start {
        case .draw:
            draw()
        case .game(let game):
            play(game)
        case .item(let id):
            if let game = MiniStore.item(id, context)?.gameID {
                itemID = id
                play(game)
            } else {
                draw()
            }
        }
    }

    // MARK: Pearl

    private func draw() {
        let picker = MiniStore.pickerContext(context)
        let candidates = MiniPicker.candidates(picker)
        pool = candidates.count
        strongPool = candidates.allSatisfy { $0.moment == .burst }
        var rng = SystemRandomNumberGenerator()
        offered = MiniPicker.pick(picker, shown: shown, using: &rng)
        if let offered { shown.append(offered) }
        phase = .draw
    }

    var canDrawAnother: Bool { pool > 1 }
    /// Already limited to the activities for a very strong moment.
    var isStrongOnly: Bool { strongPool }

    func drawAnother() { draw() }

    func accept() {
        if let offered { play(offered) }
    }

    /// "It is very strong": straight into an activity that needs no thinking, with no more choices.
    func playStrong() {
        var rng = SystemRandomNumberGenerator()
        let picker = MiniStore.pickerContext(context, strongOnly: true)
        if let game = MiniPicker.pick(picker, using: &rng) { play(game) }
    }

    // MARK: Activity

    var current: MiniGameID? {
        switch phase {
        case .playing(let id), .result(let id, _, _, _): return id
        default: return nil
        }
    }

    func play(_ game: MiniGameID) {
        round += 1
        last = game
        task = handover
        handover = nil
        if itemID == nil, MiniCatalog.game(game).isSingle {
            itemID = MiniStore.waiting(context).first { $0.gameID == game }?.id
        }
        draftAtRisk = false
        suggestion = nil
        help = nil
        isNight = false
        cooling = 0
        phase = .playing(game)
        MiniStore.markPlayed(game, context)
    }

    /// The activity reached its end. `asks` is false when a rating would be beside the point.
    func finish(_ title: String, _ subtitle: String? = nil, asks: Bool = true) {
        guard case .playing(let game) = phase else { return }
        draftAtRisk = false
        itemID = nil
        dropsItemOnClose = false
        phase = .result(game, title: title, subtitle: subtitle, asks: asks)
    }

    func rate(_ rating: Rating) {
        switch rating {
        case .lighter:
            phase = .ending
        case .same, .worse:
            offers = makeOffers()
            phase = .other(worse: rating == .worse)
        }
    }

    func showPeopleAndPlan() { phase = .hard }

    /// Two things that need no thinking: other activities for a very strong moment first, then the exercises
    /// Emergency Mode would choose for this person.
    private func makeOffers() -> [Offer] {
        var result = MiniCatalog.all
            .filter { $0.moment == .burst && $0.id != last }
            .shuffled()
            .map { Offer.game($0.id) }
        if result.count < 2 {
            var state = EmergencyState()
            state.latestIntensity = MiniPicker.strong
            let recommender = EngineRecommender(profile: ProfileStore.current(context).flags,
                                                stats: ProfileStore.feedbackStats(context),
                                                favourites: ProfileStore.favourites(context))
            result += recommender.alternatives(for: .regulate, state: state).map { Offer.exercise($0) }
        }
        return Array(result.prefix(2))
    }
}
