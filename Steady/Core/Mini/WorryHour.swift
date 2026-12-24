import Foundation

/// 19. Pudełko na 18:00. Early evening only: late enough to get on with the day, not right before sleep.
enum WorryHour {
    static let hours = [17, 18, 19]
    /// An hour that starts in a moment would not put anything off.
    static let ahead: TimeInterval = 30 * 60

    static func options(_ now: Date = Date(), calendar: Calendar = .current) -> [Date] {
        hours.compactMap {
            calendar.nextDate(after: now.addingTimeInterval(ahead), matching: DateComponents(hour: $0, minute: 0, second: 0),
                              matchingPolicy: .nextTime)
        }
        .sorted()
    }

    /// The same hour, the day after `now`.
    static func tomorrow(like date: Date, now: Date = Date(), calendar: Calendar = .current) -> Date {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86_400))
        return calendar.date(bySettingHour: time.hour ?? 18, minute: time.minute ?? 0, second: 0, of: midnight)
            ?? now.addingTimeInterval(86_400)
    }
}
