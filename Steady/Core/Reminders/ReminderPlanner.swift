import Foundation

/// One notification to schedule. Carries ids only: never the person's words.
struct PlannedReminder: Equatable, Sendable {
    let id: String
    let fireAt: Date
    let itemIDs: [UUID]
    let gameIDs: [MiniGameID]
}

/// Turns things that wait into as few notifications as possible. Pure logic.
enum ReminderPlanner {
    struct Entry: Equatable {
        var id = UUID()
        var gameID: MiniGameID
        var dueAt: Date
        var isFlexible = false
    }

    static let quietStart = 22
    static let morningHour = 8
    /// Things due this close together come as one notification.
    static let mergeWindow: TimeInterval = 5 * 60
    /// iOS keeps a limited number of pending notifications per app; the rest are planned on the next launch.
    static let cap = 20

    static func plan(_ entries: [Entry], now: Date, calendar: Calendar = .current) -> [PlannedReminder] {
        let timed = entries
            .map { (entry: $0, at: $0.isFlexible ? outOfQuietHours($0.dueAt, calendar: calendar) : $0.dueAt) }
            .filter { $0.at > now }
            .sorted { ($0.at, $0.entry.id.uuidString) < ($1.at, $1.entry.id.uuidString) }
        var groups: [[(entry: Entry, at: Date)]] = []
        for item in timed {
            if let first = groups.last?.first, item.at.timeIntervalSince(first.at) <= mergeWindow {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
        return groups.prefix(cap).map { group in
            // Fires with the last of the group, so everything it speaks of is really ready.
            PlannedReminder(id: "return.\(group[0].entry.id.uuidString)", fireAt: group.last!.at,
                            itemIDs: group.map(\.entry.id), gameIDs: group.map(\.entry.gameID))
        }
    }

    /// 22:00–8:00 moves to the next 8:00.
    static func outOfQuietHours(_ date: Date, calendar: Calendar = .current) -> Date {
        let hour = calendar.component(.hour, from: date)
        guard hour >= quietStart || hour < morningHour else { return date }
        return nextMorning(after: date, calendar: calendar)
    }

    /// The next 8:00. At 3:00 that is the same day.
    static func nextMorning(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: morningHour, minute: 0, second: 0),
                          matchingPolicy: .nextTime) ?? date.addingTimeInterval(12 * 3600)
    }
}
