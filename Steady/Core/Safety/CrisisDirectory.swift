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
    }

    struct Country: Codable, Sendable, Equatable {
        let region: String
        let emergency: [Number]
        let lines: [Line]
        let sources: [String]
        let verifiedOn: String
    }

    struct Fallback: Codable, Sendable, Equatable {
        let emergency: [Number]
        let directoryURL: String
        let note: String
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
        fallback: Fallback(emergency: [Number(label: "Emergency", number: "112", status: .unverified)],
                           directoryURL: "https://findahelpline.com",
                           note: "112 works across the EU and in many other countries. If it does not connect, call your local emergency number."),
        countries: [])

    var regionCodes: [String] { countries.map(\.region) }
}
