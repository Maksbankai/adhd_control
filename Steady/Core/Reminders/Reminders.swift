import Foundation
import Observation
import SwiftData
import UserNotifications

enum ReminderPermission: Equatable {
    case unknown, allowed, denied
}

/// The system side of reminders, replaced by a fake in tests.
@MainActor
protocol ReminderCenter: AnyObject {
    func permission() async -> ReminderPermission
    func ask() async -> Bool
    /// Replaces everything that is pending.
    func schedule(_ reminders: [PlannedReminder], showsName: Bool)
    func clearDelivered()
}

/// Local reminders about things the person asked to come back to. Nothing is ever sent on the app's own
/// initiative. The store is the source of truth: `sync` rebuilds the pending notifications from it.
@MainActor
@Observable
final class Reminders {
    private(set) var permission: ReminderPermission = .unknown
    @ObservationIgnored private let center: any ReminderCenter

    init(center: any ReminderCenter) {
        self.center = center
    }

    func refreshPermission() async {
        permission = await center.permission()
    }

    /// Shows the system question. Called only after the person picked a time.
    func ask() async {
        let allowed = await center.ask()
        permission = allowed ? .allowed : .denied
    }

    /// "Let me know": the first time the system asks for permission. False when notifications are off.
    func remind(about ids: [UUID], _ context: ModelContext) async -> Bool {
        if permission == .unknown { await ask() }
        guard permission == .allowed else { return false }
        for item in MiniStore.waiting(context) where ids.contains(item.id) { item.wantsReminder = true }
        try? context.save()
        sync(context)
        return true
    }

    func sync(_ context: ModelContext, now: Date = Date()) {
        let entries = MiniStore.waiting(context).filter(\.wantsReminder).compactMap { item in
            item.gameID.map { ReminderPlanner.Entry(id: item.id, gameID: $0, dueAt: item.dueAt, isFlexible: item.isFlexible) }
        }
        center.schedule(ReminderPlanner.plan(entries, now: now),
                        showsName: ProfileStore.current(context).reminderShowsName)
    }

    /// "Za godzinę" on the notification.
    func snooze(_ ids: [UUID], context: ModelContext, now: Date = Date()) {
        for item in MiniStore.waiting(context) where ids.contains(item.id) {
            item.dueAt = now.addingTimeInterval(3600)
            item.isFlexible = false
        }
        try? context.save()
        sync(context, now: now)
    }

    func clearDelivered() { center.clearDelivered() }

    func removeAll() {
        center.schedule([], showsName: false)
        center.clearDelivered()
    }
}

final class SystemReminderCenter: NSObject, ReminderCenter, UNUserNotificationCenterDelegate {
    private static let category = "return"
    private static let snoozeAction = "snooze"

    private let center = UNUserNotificationCenter.current()
    /// Items the notification was about.
    var onOpen: (([UUID]) -> Void)?
    var onSnooze: (([UUID]) -> Void)?
    /// The item on screen right now needs no banner.
    var isShowing: (([UUID]) -> Bool)?

    override init() {
        super.init()
        center.delegate = self
    }

    func permission() async -> ReminderPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: return .unknown
        case .denied: return .denied
        default: return .allowed
        }
    }

    func ask() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func schedule(_ reminders: [PlannedReminder], showsName: Bool) {
        // Needs an unlocked phone: the store cannot be read before that.
        let snooze = UNNotificationAction(identifier: Self.snoozeAction, title: L10n.tr("reminder.snooze"),
                                          options: [.authenticationRequired])
        let open = UNNotificationAction(identifier: "open", title: L10n.tr("reminder.open"), options: [.foreground])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.category, actions: [open, snooze], intentIdentifiers: []),
        ])
        center.removeAllPendingNotificationRequests()
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = "Steady"
            content.body = Self.body(for: reminder, showsName: showsName)
            content.sound = .default
            content.categoryIdentifier = Self.category
            content.userInfo = ["items": reminder.itemIDs.map(\.uuidString)]
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, reminder.fireAt.timeIntervalSinceNow),
                                                            repeats: false)
            center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }

    func clearDelivered() { center.removeAllDeliveredNotifications() }

    /// Neutral unless the person turned names on in Settings, and even then only the activity's name.
    static func body(for reminder: PlannedReminder, showsName: Bool, _ language: AppLanguage? = nil) -> String {
        let names = Set(reminder.gameIDs)
        if showsName, names.count == 1, let id = names.first {
            return L10n.tr("mini.\(id.rawValue).name", language)
        }
        return L10n.tr("reminder.body", language)
    }

    private nonisolated static func items(_ notification: UNNotification) -> [UUID] {
        (notification.request.content.userInfo["items"] as? [String] ?? []).compactMap(UUID.init(uuidString:))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        let ids = Self.items(notification)
        DispatchQueue.main.async {
            MainActor.assumeIsolated { done(self.isShowing?(ids) == true ? [] : [.banner, .list]) }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler done: @escaping () -> Void) {
        let ids = Self.items(response.notification)
        let action = response.actionIdentifier
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                switch action {
                case Self.snoozeAction: self.onSnooze?(ids)
                case UNNotificationDismissActionIdentifier: break
                default: self.onOpen?(ids)
                }
                done()
            }
        }
    }
}

/// For UI and unit tests: the system question is always answered with yes.
@MainActor
final class FakeReminderCenter: ReminderCenter {
    var current: ReminderPermission = .unknown
    var answer = true
    private(set) var pending: [PlannedReminder] = []

    func permission() async -> ReminderPermission { current }

    func ask() async -> Bool {
        current = answer ? .allowed : .denied
        return answer
    }

    func schedule(_ reminders: [PlannedReminder], showsName: Bool) { pending = reminders }
    func clearDelivered() {}
}
