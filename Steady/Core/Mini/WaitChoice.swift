import Foundation

/// How long something waits before it comes back.
enum WaitChoice: String, CaseIterable, Identifiable {
    case tenMinutes, quarterHour, halfHour, hour, evening, morning

    static let eveningHour = 20
    /// A letter in "Poczekalnia".
    static let letter: [WaitChoice] = [.tenMinutes, .hour, .morning]
    /// How long a book with a bookmark stays shut.
    static let bookmark: [WaitChoice] = [.quarterHour, .halfHour, .hour]
    /// When to look at the phone again.
    static func phone(_ now: Date = Date(), calendar: Calendar = .current) -> [WaitChoice] {
        [.halfHour, .hour, hasEvening(now, calendar) ? .evening : .morning]
    }
    /// When to be reminded of a promise.
    static func promise(_ now: Date = Date(), calendar: Calendar = .current) -> [WaitChoice] {
        hasEvening(now, calendar) ? [.hour, .evening, .morning] : [.hour, .morning]
    }

    /// From seven on, "this evening" would be the same as "in an hour".
    private static func hasEvening(_ now: Date, _ calendar: Calendar) -> Bool {
        (4..<eveningHour - 1).contains(calendar.component(.hour, from: now))
    }

    var id: String { rawValue }

    func date(from now: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .tenMinutes: return now.addingTimeInterval(10 * 60)
        case .quarterHour: return now.addingTimeInterval(15 * 60)
        case .halfHour: return now.addingTimeInterval(30 * 60)
        case .hour: return now.addingTimeInterval(3600)
        case .evening:
            return calendar.nextDate(after: now, matching: DateComponents(hour: Self.eveningHour, minute: 0, second: 0),
                                     matchingPolicy: .nextTime) ?? now.addingTimeInterval(3600)
        // At seven in the morning it means the next day, not in an hour.
        case .morning: return ReminderPlanner.nextMorning(after: now.addingTimeInterval(2 * 3600), calendar: calendar)
        }
    }
}
