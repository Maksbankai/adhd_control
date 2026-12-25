import Foundation

/// 20. Aż przestanie znaczyć. Some words are not for playing with [CR].
enum WordGuard {
    enum Verdict: Equatable {
        case fine
        /// Death or hurting oneself: help first.
        case danger
        /// The body, food, violence: another word instead.
        case leave
    }

    private struct List {
        /// Whole words.
        let words: Set<String>
        /// Beginnings of words: Polish endings are many.
        let stems: [String]

        func holds(_ word: String) -> Bool { words.contains(word) || stems.contains { word.hasPrefix($0) } }
    }

    /// Without Polish marks: people often type without them.
    private static let danger = List(
        words: ["ciac", "tne", "powies", "die", "died", "dies", "dead", "death", "dying", "cutting", "hang", "hanging"],
        stems: ["umr", "umier", "smierc", "smierte", "zabic", "zabij", "zabil", "zabit", "zaboj", "samob", "samook", "powiesi",
                "pociac", "pocial", "pociel", "pociet", "potn", "kill", "suicid", "selfharm"])
    private static let leave = List(
        words: ["fat", "fatty", "fatso", "thin", "ugly", "food", "eat", "eating", "rape", "raped", "jesc", "zre", "zrec", "waga", "bity", "bita"],
        stems: ["grub", "tlust", "spasi", "spasl", "chud", "zarlo", "jedzen", "kalor", "gwal", "bij", "pobi", "molest", "swini",
                "wielor", "brzyd", "smierdz", "diet", "obes", "skinn", "calor", "weigh", "abus", "beat", "pig", "whale", "rapi"])

    static func check(_ text: String) -> Verdict {
        let plain = text.lowercased().replacingOccurrences(of: "ł", with: "l")
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "pl"))
        var words = plain.components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty }
        // "Hang out" is a plan for the evening.
        words = words.enumerated().filter { !($1.hasPrefix("hang") && $0 + 1 < words.count && words[$0 + 1] == "out") }.map(\.element)
        // "self-harm" and "self harm" are one word here.
        let all = words + [words.joined()]
        if all.contains(where: danger.holds) { return .danger }
        if all.contains(where: leave.holds) { return .leave }
        return .fine
    }
}
