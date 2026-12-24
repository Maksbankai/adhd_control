import Foundation
import SwiftData

/// 24 and 30. What the person expected and how it turned out: minutes, or how pleasant it was from 0 to 10.
/// Kept for 90 days, only to show the person their own usual difference. Never a score.
@Model
final class Guess {
    /// The same id as the waiting item, while it is still going on.
    var id: UUID = UUID()
    var gameIDRaw: String = ""
    var what: String = ""
    var expected: Double = 0
    var actual: Double?
    var startedAt: Date = Date()

    init(id: UUID, gameID: MiniGameID, what: String, expected: Double, now: Date = Date()) {
        self.id = id
        self.gameIDRaw = gameID.rawValue
        self.what = what
        self.expected = expected
        self.startedAt = now
    }
}

/// 29. Zostań przy dobrym. One good moment as answers to four questions; the picture is drawn from them.
/// Stays until the person deletes it.
@Model
final class GoodMoment {
    var id: UUID = UUID()
    var answers: String = ""
    var createdAt: Date = Date()

    init(_ picture: MomentPicture, now: Date = Date()) {
        self.id = UUID()
        self.answers = picture.stored
        self.createdAt = now
    }

    var picture: MomentPicture { MomentPicture(stored: answers) }
}

@MainActor
enum GuessStore {
    static let lifetime: TimeInterval = 90 * 86_400

    private static func all(_ context: ModelContext) -> [Guess] {
        (try? context.fetch(FetchDescriptor<Guess>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))) ?? []
    }

    static func find(_ id: UUID, _ context: ModelContext) -> Guess? { all(context).first { $0.id == id } }

    /// Remembers the guess and puts the thing under "waiting for you" until it is done.
    static func start(_ game: MiniGameID, what: String = "", expected: Double, dueAt: Date, now: Date = Date(),
                      _ context: ModelContext) -> UUID {
        let id = MiniStore.putAside(nil, game, text: what, dueAt: dueAt, now: now, context)
        context.insert(Guess(id: id, gameID: game, what: what, expected: expected, now: now))
        try? context.save()
        return id
    }

    static func finish(_ id: UUID, actual: Double, _ context: ModelContext) {
        MiniStore.forget(id, context)
        guard let guess = find(id, context) else { return }
        if ProfileStore.current(context).storeHistory { guess.actual = actual } else { context.delete(guess) }
        try? context.save()
    }

    static func cancel(_ id: UUID, _ context: ModelContext) {
        MiniStore.forget(id, context)
        if let guess = find(id, context) { context.delete(guess) }
        try? context.save()
    }

    /// Newest first.
    static func finished(_ game: MiniGameID, _ context: ModelContext, now: Date = Date()) -> [Guess] {
        all(context).filter {
            $0.gameIDRaw == game.rawValue && $0.actual != nil && now.timeIntervalSince($0.startedAt) <= lifetime
        }
    }

    static func removeOld(_ context: ModelContext, now: Date = Date()) {
        let old = all(context).filter { now.timeIntervalSince($0.startedAt) > lifetime }
        guard !old.isEmpty else { return }
        for guess in old { context.delete(guess) }
        try? context.save()
    }
}
