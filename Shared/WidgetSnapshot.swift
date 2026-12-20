import Foundation

/// The only data the widget extension can see. Written by the app into the App Group
/// container; never contains journal text, triggers, intensity, plans or contacts.
enum WidgetShared {
    static let appGroup = "group.com.maksbankai.steady"
    static let fileName = "widget-snapshot.json"
    static let maxShortcuts = 3

    /// nil when the App Group is not available (unsigned build, unit tests, failed re-signing).
    static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent(fileName)
    }
}

struct WidgetSnapshot: Codable, Equatable, Sendable {
    static let currentVersion = 1

    struct Shortcut: Codable, Equatable, Sendable, Identifiable {
        /// ExerciseID raw value; the widget opens steady://exercise/<id>.
        var id: String
        var title: String
        var symbol: String
    }

    /// Display strings in the language chosen inside the app.
    struct Strings: Codable, Equatable, Sendable {
        var calmTitle: String
        var calmSubtitle: String
        var toolkitTitle: String
        var openToolkit: String
        var noFavourites: String
    }

    var version: Int = WidgetSnapshot.currentVersion
    var languageCode: String
    var strings: Strings
    var shortcuts: [Shortcut]

    /// Used before the app has written anything (never opened, or App Group missing).
    static func fallback(languageCode: String) -> WidgetSnapshot {
        let strings: Strings
        if languageCode == "en" {
            strings = Strings(calmTitle: "I need to calm down", calmSubtitle: "Steps to calm down",
                              toolkitTitle: "Your toolkit", openToolkit: "Open toolkit",
                              noFavourites: "Star an exercise in Steady to see it here.")
        } else {
            strings = Strings(calmTitle: "Muszę się uspokoić", calmSubtitle: "Kroki wyciszenia",
                              toolkitTitle: "Twój zestaw", openToolkit: "Otwórz zestaw",
                              noFavourites: "Oznacz ćwiczenie gwiazdką w Steady, a pojawi się tutaj.")
        }
        return WidgetSnapshot(languageCode: languageCode == "en" ? "en" : "pl", strings: strings, shortcuts: [])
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
