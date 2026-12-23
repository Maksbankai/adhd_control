import Foundation

/// Chooses the activity the pearl offers. Random, but never blind: after a high rating only the
/// activities that need no thinking may come up.
enum MiniPicker {
    struct Context {
        /// Latest rating given in the last two hours, if any.
        var intensity: Int?
        var hour = 12
        /// Played before, newest first.
        var recent: [MiniGameID] = []
        var favourites: Set<MiniGameID> = []
        /// Has nothing to show yet, e.g. an empty album.
        var unavailable: Set<MiniGameID> = []
        /// The person said "it is very strong".
        var strongOnly = false
    }

    /// From this rating on, only `MiniMoment.burst` [CR].
    static let strong = 7
    static let memory = 5
    static let ratingLifetime: TimeInterval = 2 * 3600

    static func candidates(_ context: Context, games: [MiniGame] = MiniCatalog.all) -> [MiniGame] {
        let ready = games.filter { !context.unavailable.contains($0.id) }
        if context.strongOnly || (context.intensity ?? 0) >= strong {
            return ready.filter { $0.moment == .burst }
        }
        let evening = context.hour >= 19 || context.hour < 4
        let open = ready.filter { evening || !$0.eveningOnly }
        guard let intensity = context.intensity else { return open }
        let fitting = open.filter { $0.range.contains(intensity) }
        return fitting.isEmpty ? open : fitting
    }

    /// `shown` are the activities already offered since the pearl was tapped, oldest first.
    static func pick<R: RandomNumberGenerator>(_ context: Context, shown: [MiniGameID] = [],
                                               games: [MiniGame] = MiniCatalog.all, using rng: inout R) -> MiniGameID? {
        let pool = candidates(context, games: games)
        guard !pool.isEmpty else { return nil }
        // "Another one" goes through everything that fits before anything comes back.
        var left = pool.filter { !shown.contains($0.id) }
        if left.isEmpty { left = pool.filter { $0.id != shown.last } }
        if left.isEmpty { left = pool }
        // Skip the last five played; when that leaves nothing, forget the oldest of them first.
        for keep in stride(from: min(memory, context.recent.count), to: 0, by: -1) {
            let blocked = Set(context.recent.prefix(keep))
            let fresh = left.filter { !blocked.contains($0.id) }
            if !fresh.isEmpty {
                left = fresh
                break
            }
        }
        // A favourite has two tickets.
        let tickets = left.flatMap { context.favourites.contains($0.id) ? [$0.id, $0.id] : [$0.id] }
        return tickets.randomElement(using: &rng)
    }
}
