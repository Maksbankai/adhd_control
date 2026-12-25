import Foundation

/// 23. Tylko jedno. When a thing comes back from the drawer. The hours are picked by the app: never at night.
enum DrawerTime: String, CaseIterable, Identifiable {
    case today, tomorrow, week, never

    var id: String { rawValue }

    /// "Later today" disappears when there is not much left of the day.
    static func options(_ now: Date = Date(), calendar: Calendar = .current) -> [DrawerTime] {
        let hasToday = (4..<19).contains(calendar.component(.hour, from: now))
        return allCases.filter { $0 != .today || hasToday }
    }

    /// nil: it does not come back at all.
    func date(from now: Date = Date(), calendar: Calendar = .current) -> Date? {
        // Ten in the morning, not right after waking up. From four on "tomorrow" is the next day.
        let next = ReminderPlanner.nextMorning(after: now.addingTimeInterval(4 * 3600), calendar: calendar).addingTimeInterval(2 * 3600)
        switch self {
        case .today: return now.addingTimeInterval(3 * 3600)
        case .tomorrow: return next
        case .week: return calendar.date(byAdding: .day, value: 3, to: next) ?? next.addingTimeInterval(3 * 86_400)
        case .never: return nil
        }
    }
}
