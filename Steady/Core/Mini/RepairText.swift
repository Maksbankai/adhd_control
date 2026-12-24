import Foundation

/// 15. Naprawa. Small help with the words, nothing that changes their meaning.
enum RepairText {
    /// "But" takes back everything said before it.
    static func hasBut(_ text: String) -> Bool {
        let words = text.lowercased().components(separatedBy: CharacterSet.letters.inverted)
        return words.contains("ale") || words.contains("but")
    }

    /// Ends with a full stop, so three answers read as three sentences.
    static func sentence(_ text: String) -> String {
        let words = text.trimmed
        guard let last = words.last, last.isLetter || last.isNumber else { return words }
        return words + "."
    }
}
