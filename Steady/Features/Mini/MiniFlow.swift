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

    /// Three ways to offer something else after "the same".
    enum OtherLook: Int, CaseIterable, Hashable {
        /// Two things to pick up.
        case things
        /// A sack: reach in and see what comes out.
        case sack
        /// One small thing to do away from the phone.
        case away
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
    /// Two activities that need no thinking, after "the same" or "worse".
    private(set) var offers: [MiniGameID] = []
    /// How "the same" looks this time. Never twice in a row the same way.
    private(set) var otherLook: OtherLook = .things
    private(set) var otherTitle = "mini.same.things.1"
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
            shownOffers = []
            offers = [nextOffer(), nextOffer()]
            let turn = UserDefaults.standard.integer(forKey: Self.turnKey)
            UserDefaults.standard.set(turn + 1, forKey: Self.turnKey)
            // At "worse" nothing is hidden in a sack: it looks the same way every time.
            otherLook = rating == .worse ? .things : Self.look(turn)
            otherTitle = Self.title(turn, worse: rating == .worse)
            phase = .other(worse: rating == .worse)
        }
    }

    private static let turnKey = "miniOtherTurn"

    static func look(_ turn: Int) -> OtherLook { OtherLook.allCases[abs(turn) % OtherLook.allCases.count] }

    static func title(_ turn: Int, worse: Bool) -> String {
        if worse { return "mini.worse.title.\(abs(turn) % 2 + 1)" }
        let look = look(turn), round = abs(turn) / OtherLook.allCases.count
        if look == .away { return "mini.away.\(AwayThing.allCases[round % AwayThing.allCases.count])" }
        return "mini.same.\(look).\(round % 2 + 1)"
    }

    /// From the thing away from the phone back to something here.
    func showThings() {
        otherLook = .things
        otherTitle = "mini.same.things.1"
    }

    /// The small thing away from the phone is done.
    func doneAway() { phase = .ending }

    func showPeopleAndPlan() { phase = .hard }

    @ObservationIgnored private var shownOffers: [MiniGameID] = []

    /// An activity for a very strong moment: it needs no thinking. All of them come up before one comes back.
    func nextOffer() -> MiniGameID {
        var rng = SystemRandomNumberGenerator()
        let games = MiniCatalog.all.filter { $0.id != last }
        let game = MiniPicker.pick(MiniStore.pickerContext(context, strongOnly: true), shown: shownOffers,
                                   games: games, using: &rng) ?? .slowerRhythm
        shownOffers.append(game)
        return game
    }
}
