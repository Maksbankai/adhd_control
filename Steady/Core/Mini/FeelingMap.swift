import Foundation

/// A word for a feeling and its place on the map: up is more energy, right is more pleasant.
struct FeelingWord: Identifiable, Equatable, Sendable {
    /// Stored in the journal as "word.<id>": never rename.
    let id: String
    /// 0–1 from the left and from the top.
    let x: Double
    let y: Double

    var isPleasant: Bool { x > 0.5 }
    var word: String { L10n.tr("mini.word.\(id)") }
    /// What the feeling says, so the person can tell it from its neighbours.
    var meaning: String { L10n.tr("mini.word.\(id).means") }
    var stored: String { FeelingMap.prefix + id }
}

/// 28. Dokładniejsze słowo.
enum FeelingMap {
    static let prefix = "word."

    static let words: [FeelingWord] = [
        FeelingWord(id: "rage", x: 0.10, y: 0.08), FeelingWord(id: "panic", x: 0.32, y: 0.05),
        FeelingWord(id: "anger", x: 0.20, y: 0.17), FeelingWord(id: "jealousy", x: 0.38, y: 0.20),
        FeelingWord(id: "irritation", x: 0.14, y: 0.29), FeelingWord(id: "anxiety", x: 0.36, y: 0.33),
        FeelingWord(id: "resentment", x: 0.12, y: 0.40), FeelingWord(id: "tension", x: 0.36, y: 0.43),
        FeelingWord(id: "shame", x: 0.13, y: 0.55), FeelingWord(id: "guilt", x: 0.35, y: 0.57),
        FeelingWord(id: "regret", x: 0.12, y: 0.67), FeelingWord(id: "loneliness", x: 0.37, y: 0.70),
        FeelingWord(id: "helplessness", x: 0.16, y: 0.79), FeelingWord(id: "emptiness", x: 0.35, y: 0.84),
        FeelingWord(id: "tiredness", x: 0.18, y: 0.92),
        FeelingWord(id: "excitement", x: 0.80, y: 0.07), FeelingWord(id: "pride", x: 0.65, y: 0.17),
        FeelingWord(id: "joy", x: 0.86, y: 0.21), FeelingWord(id: "curiosity", x: 0.66, y: 0.31),
        FeelingWord(id: "hope", x: 0.86, y: 0.40), FeelingWord(id: "tenderness", x: 0.66, y: 0.52),
        FeelingWord(id: "relief", x: 0.86, y: 0.62), FeelingWord(id: "gratitude", x: 0.65, y: 0.72),
        FeelingWord(id: "peace", x: 0.85, y: 0.86),
    ]

    /// The word nearest to a point of the map, both 0–1. `aspect` is the height of the map over its width.
    static func nearest(x: Double, y: Double, aspect: Double = 1) -> FeelingWord {
        words.min { a, b in distance(a, x, y, aspect) < distance(b, x, y, aspect) }!
    }

    private static func distance(_ word: FeelingWord, _ x: Double, _ y: Double, _ aspect: Double) -> Double {
        let dx = word.x - x, dy = (word.y - y) * aspect
        return dx * dx + dy * dy
    }

    /// The word behind a journal entry, in the app language; nil when the entry holds something else.
    static func title(stored: String) -> String? {
        guard stored.hasPrefix(prefix) else { return nil }
        return words.first { $0.stored == stored }?.word
    }
}
