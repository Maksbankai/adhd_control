import Foundation

/// The six moments a mini activity is for. The list in Zestaw is grouped by them, not by type of exercise.
enum MiniMoment: String, CaseIterable, Sendable {
    case burst, urge, hurt, loop, stuck, calm

    var title: String { L10n.tr("mini.moment.\(rawValue)") }
}

/// Raw values are stored and used in links: never rename them.
enum MiniGameID: String, CaseIterable, Codable, Sendable, Identifiable {
    case slowerRhythm, waitingRoom, cutting

    var id: String { rawValue }
}

/// One mini activity. Why it works, its sources and limits: docs/experimental/MINI-ACTIVITIES.md.
struct MiniGame: Identifiable, Equatable, Sendable {
    let id: MiniGameID
    let moment: MiniMoment
    /// Intensity it is meant for, 0–10 [CR].
    let range: ClosedRange<Int>
    /// Solar icon base name, drawn Bold Duotone.
    let icon: String
    /// Soft background, top and bottom.
    let colours: (top: UInt32, bottom: UInt32)
    var eveningOnly = false

    var name: String { L10n.tr("mini.\(id.rawValue).name") }
    /// How the moment feels, in the person's own words. The pearl shows it to ask "is it about me?".
    var situation: String { L10n.tr("mini.\(id.rawValue).situation") }
    var duration: String { L10n.tr("mini.\(id.rawValue).duration") }

    static func == (a: MiniGame, b: MiniGame) -> Bool { a.id == b.id }
}

enum MiniCatalog {
    static let all: [MiniGame] = [
        MiniGame(id: .slowerRhythm, moment: .burst, range: 6...10, icon: "pulse", colours: (0xFFB27A, 0xFFD9A0)),
        MiniGame(id: .waitingRoom, moment: .urge, range: 3...6, icon: "letter", colours: (0xF7D6CF, 0xFBEAE2)),
        MiniGame(id: .cutting, moment: .stuck, range: 0...5, icon: "scissors", colours: (0xFCE7C4, 0xFFF4DF)),
    ]

    static func game(_ id: MiniGameID) -> MiniGame {
        all.first { $0.id == id }!
    }
}
