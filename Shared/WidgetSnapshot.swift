import Foundation

/// Links into the app. The Lab build has its own scheme so it never opens the stable Steady.
enum AppLink {
    static let scheme = "steadylab"
}

/// The only data the widget extension can see. Written by the app into the App Group
/// container; never contains journal text, triggers, intensity, plans or contacts, nor the words
/// of anything that waits: only its time.
enum WidgetShared {
    /// The group in the entitlements we ship. Sideloaders (AltStore, SideStore) re-sign with a free
    /// Apple ID and rename it, typically by appending the team ID, so never use this alone.
    static let appGroup = "group.com.maksbankai.steady.lab"
    static let fileName = "widget-snapshot.json"
    static let maxShortcuts = 3

    /// The App Group this install can really open, or nil (unsigned build, unit tests, failed re-signing).
    static let resolvedAppGroup: String? = {
        let candidates = [appGroup] + sideloadedGroups(in: .main) + sideloadedGroups(in: containingApp)
            + provisionedGroups(in: .main) + provisionedGroups(in: containingApp)
        var seen = Set<String>()
        for group in candidates where seen.insert(group).inserted {
            if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil {
                return group
            }
        }
        return nil
    }()

    static var fileURL: URL? {
        guard let group = resolvedAppGroup else { return nil }
        return FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent(fileName)
    }

    /// For an extension (Steady.app/PlugIns/X.appex) the app bundle two levels up; nil in the app itself.
    private static var containingApp: Bundle? {
        let url = Bundle.main.bundleURL
        guard url.pathExtension == "appex" else { return nil }
        return Bundle(url: url.deletingLastPathComponent().deletingLastPathComponent())
    }

    /// AltStore and SideStore write the renamed groups into Info.plist under ALTAppGroups.
    private static func sideloadedGroups(in bundle: Bundle?) -> [String] {
        let groups = bundle?.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        return groups.sorted { a, b in a.hasPrefix(appGroup) && !b.hasPrefix(appGroup) }
    }

    /// Last resort: the application-groups entitlement in embedded.mobileprovision.
    static func provisionedGroups(in bundle: Bundle?) -> [String] {
        guard let url = bundle?.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return [] }
        return groups(inProvisioningProfile: data)
    }

    /// A provisioning profile is a signed blob with a plain XML plist inside.
    static func groups(inProvisioningProfile data: Data) -> [String] {
        guard let text = String(data: data, encoding: .isoLatin1),
              let start = text.range(of: "<?xml"),
              let end = text.range(of: "</plist>", range: start.lowerBound..<text.endIndex),
              let xml = String(text[start.lowerBound..<end.upperBound]).data(using: .isoLatin1),
              let plist = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any] else { return [] }
        return entitlements["com.apple.security.application-groups"] as? [String] ?? []
    }
}

struct WidgetSnapshot: Codable, Equatable, Sendable {
    static let currentVersion = 2

    struct Shortcut: Codable, Equatable, Sendable, Identifiable {
        /// ExerciseID raw value; the widget opens steadylab://exercise/<id>.
        var id: String
        var title: String
        var symbol: String
    }

    /// A favourite mini activity; the widget opens steadylab://mini/<id>.
    struct Mini: Codable, Equatable, Sendable, Identifiable {
        var id: String
        var title: String
        /// Solar icon base name; the drawing is in the widget's own assets.
        var icon: String
        var colour: UInt32
    }

    /// Display strings in the language chosen inside the app.
    struct Strings: Codable, Equatable, Sendable {
        var calmTitle: String
        var calmSubtitle: String
        var toolkitTitle: String
        var openToolkit: String
        var noFavourites: String
        var pearlTitle: String
        var miniTitle: String
        var noMini: String
        var waitingTitle: String
        var waitingReady: String
        var waitingNone: String
        /// With %@ for the time, and %1$@, %2$@ for a day and the time.
        var today: String
        var tomorrow: String
        var otherDay: String
    }

    var version: Int = WidgetSnapshot.currentVersion
    var languageCode: String
    var strings: Strings
    var shortcuts: [Shortcut]
    var minis: [Mini] = []
    /// When the things put aside come back, soonest first. No names and no words.
    var waiting: [Date] = []

    /// Used before the app has written anything (never opened, or App Group missing).
    static func fallback(languageCode: String) -> WidgetSnapshot {
        let strings: Strings
        if languageCode == "en" {
            strings = Strings(calmTitle: "I need to calm down", calmSubtitle: "Steps to calm down",
                              toolkitTitle: "Your toolkit", openToolkit: "Open toolkit",
                              noFavourites: "Star an exercise in Steady to see it here.",
                              pearlTitle: "Something small for now", miniTitle: "Mini",
                              noMini: "Tap the heart in an activity to see it here.",
                              waitingTitle: "Waiting for you", waitingReady: "Ready", waitingNone: "Nothing is waiting",
                              today: "today at %@", tomorrow: "tomorrow at %@", otherDay: "%1$@ at %2$@")
        } else {
            strings = Strings(calmTitle: "Muszę się uspokoić", calmSubtitle: "Kroki wyciszenia",
                              toolkitTitle: "Twój zestaw", openToolkit: "Otwórz zestaw",
                              noFavourites: "Oznacz ćwiczenie gwiazdką w Steady, a pojawi się tutaj.",
                              pearlTitle: "Coś małego na teraz", miniTitle: "Mini",
                              noMini: "Dotknij serduszka w aktywności, a pojawi się tutaj.",
                              waitingTitle: "Czeka na ciebie", waitingReady: "Już można", waitingNone: "Nic nie czeka",
                              today: "dziś o %@", tomorrow: "jutro o %@", otherDay: "%1$@ o %2$@")
        }
        return WidgetSnapshot(languageCode: languageCode == "en" ? "en" : "pl", strings: strings, shortcuts: [])
    }

    /// What the waiting widget says at `now`. nil: nothing waits.
    func waitingText(at now: Date, calendar: Calendar = .current) -> String? {
        guard let next = waiting.min() else { return nil }
        if next <= now { return strings.waitingReady }
        let locale = Locale(identifier: languageCode)
        let time = next.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale,
                                                   calendar: calendar, timeZone: calendar.timeZone))
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: next)).day ?? 0
        switch days {
        case 0: return String(format: strings.today, time)
        case 1: return String(format: strings.tomorrow, time)
        default:
            let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .day().month(.abbreviated)
            return String(format: strings.otherDay, next.formatted(style), time)
        }
    }

    /// The moments when `waitingText` changes: now, the time itself and the midnights before it.
    func waitingChanges(from now: Date, calendar: Calendar = .current) -> [Date] {
        guard let next = waiting.min(), next > now else { return [now] }
        let midnights = [calendar.startOfDay(for: next), calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: next))]
        return [now] + midnights.compactMap { $0 }.filter { $0 > now }.sorted() + [next]
    }

    static func decode(_ data: Data) -> WidgetSnapshot? {
        guard let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data),
              snapshot.version == currentVersion else { return nil }
        return snapshot
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    /// Reads the snapshot written by the app; nil if missing, unreadable or from another version.
    static func load(from url: URL? = WidgetShared.fileURL) -> WidgetSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return decode(data)
    }

    /// Readable after the first unlock, so Lock Screen widgets can render it.
    func save(to url: URL? = WidgetShared.fileURL) throws {
        guard let url else { return }
        try encoded().write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
