import Foundation

/// 34. Sitko. Splits hard words into pieces and tells what is about the thing from what is about the person.
/// Only a first guess: every piece can be turned over by hand.
enum CriticismSieve {
    struct Piece: Identifiable, Hashable {
        let id: Int
        /// As it was said.
        let words: String
        /// The same without "always", "never" and "again".
        let grain: String
        var isDust: Bool
    }

    static let limit = 5
    static let longest = 160

    /// Words that make one time into every time.
    private static let always = pattern(#"\b(zawsze|nigdy|wiecznie|znowu|znów|jak zwykle|w ogóle|kompletnie|totalnie|ciągle|always|never|again|as usual|constantly|completely|totally)\b"#)
    /// About the person, not about the thing. "You are late" stays a grain.
    private static let person = pattern([
        #"z tobą|przez ciebie|nic nie|wszystko|wszyscy|beznadziej|do niczego|zawiod|żenad|żałos|głup|leni|idiot|debil|dziecinn"#,
        #"jesteś\s+(?!spóźni|po czasie)"#,
        #"with you|because of you|nothing|everything|everyone|hopeless|useless|worthless|pathetic|stupid|lazy|idiot|childish"#,
        #"\byou(?:'re|’re| are)\s+(?!late)"#,
    ].joined(separator: "|"))

    static func split(_ text: String) -> [Piece] {
        String(text.prefix(longest))
            .components(separatedBy: CharacterSet(charactersIn: ".,;!?\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.contains(where: \.isLetter) }
            .prefix(limit)
            .enumerated()
            .map { index, words in
                let grain = clean(words)
                return Piece(id: index, words: words, grain: grain.prefix(1).uppercased() + grain.dropFirst(),
                             isDust: matches(person, words) || grain.filter(\.isLetter).count < 4)
            }
    }

    private static func clean(_ words: String) -> String {
        always.stringByReplacingMatches(in: words, range: NSRange(words.startIndex..., in: words), withTemplate: "")
            .components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ")
    }

    private static func matches(_ regex: NSRegularExpression, _ words: String) -> Bool {
        regex.firstMatch(in: words, range: NSRange(words.startIndex..., in: words)) != nil
    }

    private static func pattern(_ text: String) -> NSRegularExpression {
        // Written above and covered by a test, so it always compiles.
        try! NSRegularExpression(pattern: text, options: .caseInsensitive)
    }
}
