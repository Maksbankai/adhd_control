import Foundation
import SwiftData

/// What the app remembers about one mini activity. No counters: nothing here is a score.
@Model
final class MiniState {
    var gameIDRaw: String = ""
    var isFavourite: Bool = false
    var sortIndex: Int = 0
    var lastPlayedAt: Date?

    init(gameID: MiniGameID) {
        self.gameIDRaw = gameID.rawValue
    }

    var gameID: MiniGameID? { MiniGameID(rawValue: gameIDRaw) }
}

/// Something the person put aside to come back to: a letter, a worry, a task with a "when".
/// Deleted as soon as they decide what to do with it.
@Model
final class ReturnItem {
    var id: UUID = UUID()
    var gameIDRaw: String = ""
    /// The person's own words. Never leaves the protected store: not in notifications, not in widgets.
    var text: String = ""
    var createdAt: Date = Date()
    var dueAt: Date = Date()
    /// The app picked the hour, not the person, so quiet hours apply.
    var isFlexible: Bool = false
    var wantsReminder: Bool = false
    /// When the person last chose to keep an old item.
    var keptAt: Date?

    init(gameID: MiniGameID, text: String, dueAt: Date, isFlexible: Bool = false, now: Date = Date()) {
        self.id = UUID()
        self.gameIDRaw = gameID.rawValue
        self.text = text
        self.createdAt = now
        self.dueAt = dueAt
        self.isFlexible = isFlexible
    }

    var gameID: MiniGameID? { MiniGameID(rawValue: gameIDRaw) }

    static let staleAfter: TimeInterval = 14 * 86_400

    func isDue(_ now: Date = Date()) -> Bool { dueAt <= now }

    /// Untouched for two weeks after its time: worth asking whether to throw it away.
    func isStale(_ now: Date = Date()) -> Bool {
        now.timeIntervalSince(max(dueAt, keptAt ?? .distantPast)) > Self.staleAfter
    }
}

@MainActor
enum MiniStore {
    static func states(_ context: ModelContext) -> [MiniState] {
        (try? context.fetch(FetchDescriptor<MiniState>())) ?? []
    }

    private static func state(_ id: MiniGameID, _ context: ModelContext) -> MiniState {
        if let existing = states(context).first(where: { $0.gameIDRaw == id.rawValue }) { return existing }
        let state = MiniState(gameID: id)
        context.insert(state)
        return state
    }

    // MARK: Favourites

    static func favourites(_ context: ModelContext) -> [MiniGameID] { favourites(in: states(context)) }

    static func favourites(in states: [MiniState]) -> [MiniGameID] {
        states.filter(\.isFavourite).sorted { $0.sortIndex < $1.sortIndex }.compactMap(\.gameID)
    }

    static func toggleFavourite(_ id: MiniGameID, _ context: ModelContext) {
        let last = states(context).filter(\.isFavourite).map(\.sortIndex).max() ?? -1
        let item = state(id, context)
        item.isFavourite.toggle()
        if item.isFavourite { item.sortIndex = last + 1 }
        try? context.save()
    }

    static func reorderFavourites(_ order: [MiniGameID], _ context: ModelContext) {
        for (index, id) in order.enumerated() { state(id, context).sortIndex = index }
        try? context.save()
    }

    /// Puts `moved` where `target` is; the others keep their order.
    static func moved(_ moved: MiniGameID, to target: MiniGameID, in order: [MiniGameID]) -> [MiniGameID] {
        guard moved != target, let from = order.firstIndex(of: moved), let to = order.firstIndex(of: target) else {
            return order
        }
        var result = order
        result.remove(at: from)
        result.insert(moved, at: to)
        return result
    }

    // MARK: Played

    static func markPlayed(_ id: MiniGameID, _ context: ModelContext, now: Date = Date()) {
        guard ProfileStore.current(context).storeHistory else { return }
        state(id, context).lastPlayedAt = now
        try? context.save()
    }

    /// Newest first.
    static func recent(_ context: ModelContext) -> [MiniGameID] {
        states(context).filter { $0.lastPlayedAt != nil }
            .sorted { $0.lastPlayedAt! > $1.lastPlayedAt! }
            .compactMap(\.gameID)
    }

    // MARK: Waiting

    static func waiting(_ context: ModelContext) -> [ReturnItem] {
        (try? context.fetch(FetchDescriptor<ReturnItem>(sortBy: [SortDescriptor(\.dueAt)]))) ?? []
    }

    static func item(_ id: UUID, _ context: ModelContext) -> ReturnItem? {
        waiting(context).first { $0.id == id }
    }

    /// Puts something aside, or gives the same thing a new time. Returns its id.
    static func putAside(_ id: UUID?, _ game: MiniGameID, text: String, dueAt: Date, now: Date = Date(),
                         _ context: ModelContext) -> UUID {
        let item: ReturnItem
        if let id, let existing = self.item(id, context) {
            item = existing
            item.dueAt = dueAt
            item.createdAt = now
        } else {
            item = ReturnItem(gameID: game, text: text, dueAt: dueAt, now: now)
            context.insert(item)
        }
        try? context.save()
        return item.id
    }

    static func forget(_ id: UUID?, _ context: ModelContext) {
        if let id, let item = item(id, context) { remove(item, context) }
    }

    static func remove(_ item: ReturnItem, _ context: ModelContext) {
        context.delete(item)
        try? context.save()
    }

    // MARK: Picking

    /// The latest rating from the last two hours, from Emergency Mode or the journal.
    static func recentIntensity(_ context: ModelContext, now: Date = Date()) -> Int? {
        let since = now.addingTimeInterval(-MiniPicker.ratingLifetime)
        var ratings: [(date: Date, value: Int)] = []
        let sessions = (try? context.fetch(FetchDescriptor<EmergencySession>(
            predicate: #Predicate { $0.startedAt > since }))) ?? []
        for session in sessions {
            if let value = session.finalIntensity ?? session.initialIntensity {
                ratings.append((session.endedAt ?? session.startedAt, value))
            }
        }
        let entries = (try? context.fetch(FetchDescriptor<JournalEntry>(
            predicate: #Predicate { $0.createdAt > since }))) ?? []
        for entry in entries {
            if let value = entry.intensityAfter ?? entry.intensity { ratings.append((entry.createdAt, value)) }
        }
        return ratings.max { $0.date < $1.date }?.value
    }

    /// An empty album on a bad day would say "nobody" out loud, so the pearl leaves it out.
    static func unavailable(_ context: ModelContext) -> Set<MiniGameID> {
        let photos = (try? context.fetchCount(FetchDescriptor<Keepsake>(predicate: #Predicate { !$0.isHidden }))) ?? 0
        return photos == 0 ? [.myPeople] : []
    }

    static func pickerContext(_ context: ModelContext, strongOnly: Bool = false, now: Date = Date()) -> MiniPicker.Context {
        MiniPicker.Context(intensity: recentIntensity(context, now: now),
                           hour: Calendar.current.component(.hour, from: now),
                           recent: recent(context),
                           favourites: Set(favourites(context)),
                           unavailable: unavailable(context),
                           strongOnly: strongOnly)
    }
}
