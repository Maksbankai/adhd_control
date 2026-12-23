import Foundation

/// How long a letter waits in "Poczekalnia".
enum WaitChoice: String, CaseIterable, Identifiable {
    case tenMinutes, hour, morning

    var id: String { rawValue }

    func date(from now: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .tenMinutes: return now.addingTimeInterval(10 * 60)
        case .hour: return now.addingTimeInterval(3600)
        case .morning: return ReminderPlanner.nextMorning(after: now, calendar: calendar)
        }
    }
}
