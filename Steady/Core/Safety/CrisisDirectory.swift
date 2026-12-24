import Foundation

/// Bundled, versioned crisis numbers (Resources/crisis_resources.json).
/// Statuses follow the research report: verified (official page), directory
/// (findahelpline.com only), unverified, paused.
struct CrisisDirectory: Codable, Sendable, Equatable {
    enum Status: String, Codable, Sendable {
        case verified, directory, unverified, paused
    }

    struct Number: Codable, Sendable, Equatable {
        let label: String
        let number: String
        let status: Status
        /// Polish label. Numbers and names stay data; only the words around them are translated.
        var labelPl: String? = nil

        func displayLabel(_ lang: AppLanguage? = nil) -> String {
            (lang ?? AppLanguage.current) == .pl ? (labelPl ?? label) : label
        }
    }

    struct Line: Codable, Sendable, Equatable {
        let name: String
        let call: String?
        let text: String?
        let textBody: String?
        let hours: String?
        let note: String?
        let active: Bool
        let status: Status
        /// Polish description for lines whose "name" is a description, not a proper name.
        var namePl: String? = nil
        var notePl: String? = nil

        func displayName(_ lang: AppLanguage? = nil) -> String {
            (lang ?? AppLanguage.current) == .pl ? (namePl ?? name) : name
        }

        func displayNote(_ lang: AppLanguage? = nil) -> String? {
            (lang ?? AppLanguage.current) == .pl ? (notePl ?? note) : note
        }
    }

    struct Country: Codable, Sendable, Equatable {
        let region: String
        let emergency: [Number]
        let lines: [Line]
        let sources: [String]
        let verifiedOn: String
        /// Lines for people hurt by somebody close. Shown only where a person says so.
        var violence: [Line]? = nil
    }

    struct Fallback: Codable, Sendable, Equatable {
        let emergency: [Number]
        let directoryURL: String
        let note: String
        var notePl: String? = nil
    }

    let schemaVersion: Int
    let dataVersion: String
    let fallback: Fallback
    let countries: [Country]

    static func decode(_ data: Data) throws -> CrisisDirectory {
        try JSONDecoder().decode(CrisisDirectory.self, from: data)
    }

    static func loadBundled(_ bundle: Bundle = .main) throws -> CrisisDirectory {
        guard let url = bundle.url(forResource: "crisis_resources", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try decode(Data(contentsOf: url))
    }

    /// Compiled-in last resort if the JSON is missing or corrupt: 112 + findahelpline.com.
    static let builtInFallback = CrisisDirectory(
        schemaVersion: 1,
        dataVersion: "builtin",
        fallback: Fallback(emergency: [Number(label: "Emergency", number: "112", status: .unverified,
                                              labelPl: "Numer alarmowy")],
                           directoryURL: "https://findahelpline.com",
                           note: "112 works across the EU and in many other countries. If it does not connect, call your local emergency number.",
                           notePl: "112 działa w całej UE i w wielu innych krajach. Jeśli nie można się połączyć, zadzwoń na lokalny numer alarmowy."),
        countries: [])

    var regionCodes: [String] { countries.map(\.region) }
}
