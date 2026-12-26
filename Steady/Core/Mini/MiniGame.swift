import Foundation

/// The six moments a mini activity is for. The list in Zestaw is grouped by them, not by type of exercise.
enum MiniMoment: String, CaseIterable, Sendable {
    case burst, urge, hurt, loop, stuck, calm

    var title: String { L10n.tr("mini.moment.\(rawValue)") }
}

/// Raw values are stored and used in links: never rename them.
enum MiniGameID: String, CaseIterable, Codable, Sendable, Identifiable {
    case slowerRhythm, puzzle, humming, quietRoom, colderWarmer
    case waitingRoom, weekAhead, extraWeight
    case noReply, camera, twoTruths, myPeople, oneSentence, repair
    case voiceNote, byName, makesSense, worryBox, justSound, tomorrow
    case cutting, onlyOne, howLong, bookmark
    case rehearsal, exactWord, stayGood, niceGuess
    case spotlight, secondHalf, sieve, hanger, knock, doorChain, thread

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
    /// One at a time: starting it again shows the one that is still going on.
    var isSingle = false

    var name: String { L10n.tr("mini.\(id.rawValue).name") }
    /// How the moment feels, in the person's own words. The pearl shows it to ask "is it about me?".
    var situation: String { L10n.tr("mini.\(id.rawValue).situation") }
    var duration: String { L10n.tr("mini.\(id.rawValue).duration") }

    static func == (a: MiniGame, b: MiniGame) -> Bool { a.id == b.id }
}

enum MiniCatalog {
    static let all: [MiniGame] = [
        MiniGame(id: .slowerRhythm, moment: .burst, range: 6...10, icon: "pulse", colours: (0xFFB27A, 0xFFD9A0)),
        MiniGame(id: .puzzle, moment: .burst, range: 6...10, icon: "puzzle", colours: (0xF1E7D6, 0xF8F1E4)),
        MiniGame(id: .humming, moment: .burst, range: 5...10, icon: "soundwave", colours: (0xAFE0D4, 0xE4F5EE)),
        MiniGame(id: .quietRoom, moment: .burst, range: 5...10, icon: "lamp", colours: (0xFFB98A, 0xFFDDB8)),
        MiniGame(id: .colderWarmer, moment: .burst, range: 4...10, icon: "temperature", colours: (0xA9D8F4, 0xFFC69A)),
        MiniGame(id: .waitingRoom, moment: .urge, range: 3...6, icon: "letter", colours: (0xF7D6CF, 0xFBEAE2)),
        MiniGame(id: .weekAhead, moment: .urge, range: 0...3, icon: "calendar-date", colours: (0xFFDF9C, 0xFFF2D6)),
        MiniGame(id: .extraWeight, moment: .urge, range: 2...6, icon: "justice-scale", colours: (0xCFE6C2, 0xEAF4E0)),
        MiniGame(id: .doorChain, moment: .urge, range: 0...5, icon: "link-minimalistic-2", colours: (0xC9E6DF, 0xE8F5F1)),
        MiniGame(id: .noReply, moment: .hurt, range: 1...3, icon: "chat-round-dots", colours: (0xD9D5F2, 0xEEECFA)),
        MiniGame(id: .camera, moment: .hurt, range: 1...3, icon: "videocamera-record", colours: (0xCFCBE2, 0xE9E6F3)),
        MiniGame(id: .twoTruths, moment: .hurt, range: 1...5, icon: "infinity", colours: (0xFFE6D6, 0xE6F0FB)),
        MiniGame(id: .myPeople, moment: .hurt, range: 3...6, icon: "gallery-favourite", colours: (0xF0DFC4, 0xF9F0E1)),
        MiniGame(id: .oneSentence, moment: .hurt, range: 0...6, icon: "chat-round-quote", colours: (0xC4D8FB, 0xE4EDFD)),
        MiniGame(id: .repair, moment: .hurt, range: 0...4, icon: "tea-cup", colours: (0xBFE0DB, 0xE4F3F0)),
        MiniGame(id: .spotlight, moment: .hurt, range: 1...5, icon: "floor-lamp-minimalistic", colours: (0xDCD3F5, 0xF0ECFB)),
        MiniGame(id: .sieve, moment: .hurt, range: 1...4, icon: "filter", colours: (0xDDEBCB, 0xF0F6E6)),
        MiniGame(id: .voiceNote, moment: .loop, range: 1...5, icon: "microphone-3", colours: (0xFFD3C2, 0xFFE9D4)),
        MiniGame(id: .byName, moment: .loop, range: 1...3, icon: "map-point-wave", colours: (0xBFE3C0, 0xE6F4E1)),
        MiniGame(id: .makesSense, moment: .loop, range: 2...6, icon: "sticker-smile-circle", colours: (0xFBE08A, 0xFFF0BF)),
        MiniGame(id: .worryBox, moment: .loop, range: 1...6, icon: "box", colours: (0xD6CBF2, 0xEDE7FA)),
        MiniGame(id: .justSound, moment: .loop, range: 1...3, icon: "text-bold", colours: (0xFFB08A, 0xFFDCC6)),
        MiniGame(id: .tomorrow, moment: .loop, range: 0...5, icon: "moon-sleep", colours: (0xFFE3A8, 0xFFF4DC),
                 eveningOnly: true),
        MiniGame(id: .thread, moment: .loop, range: 0...5, icon: "dna", colours: (0xDDD5F6, 0xF0ECFB)),
        MiniGame(id: .cutting, moment: .stuck, range: 0...5, icon: "scissors", colours: (0xFCE7C4, 0xFFF4DF)),
        MiniGame(id: .onlyOne, moment: .stuck, range: 1...5, icon: "pin", colours: (0xC7DAC3, 0xE8F1E4)),
        MiniGame(id: .howLong, moment: .stuck, range: 0...5, icon: "stopwatch", colours: (0xBFE3E8, 0xE6F5F6),
                 isSingle: true),
        MiniGame(id: .bookmark, moment: .stuck, range: 0...5, icon: "book-bookmark", colours: (0xF3D9BC, 0xFAEEE0)),
        MiniGame(id: .secondHalf, moment: .stuck, range: 0...5, icon: "calendar-minimalistic", colours: (0xCFE6F6, 0xF6ECDC)),
        MiniGame(id: .knock, moment: .stuck, range: 0...4, icon: "door-closed", colours: (0xFBD9BF, 0xFFF0E3)),
        MiniGame(id: .rehearsal, moment: .calm, range: 0...3, icon: "masks", colours: (0xCFC6F0, 0xECE7FA)),
        MiniGame(id: .exactWord, moment: .calm, range: 0...6, icon: "compass", colours: (0xF3E4E8, 0xFAF1EE)),
        MiniGame(id: .hanger, moment: .calm, range: 0...6, icon: "hanger-2", colours: (0xF6D3DC, 0xFCEBEF)),
        MiniGame(id: .stayGood, moment: .calm, range: 0...3, icon: "sunrise", colours: (0xFBDDB0, 0xFEF3E1)),
        MiniGame(id: .niceGuess, moment: .calm, range: 0...5, icon: "cup-paper", colours: (0xFFCBB0, 0xFFE8DA),
                 isSingle: true),
    ]

    static func game(_ id: MiniGameID) -> MiniGame {
        all.first { $0.id == id }!
    }
}
