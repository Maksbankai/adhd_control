import Foundation

/// 29. Zostań przy dobrym. Four questions about the senses and the chosen answers. The feeling is deliberately
/// not asked for: naming it would dampen a good one too.
struct MomentPicture: Equatable {
    static let questions = ["light", "sound", "touch", "who"]
    static let answers = 3

    /// One per question; nil: not asked yet.
    var chosen: [Int?] = Array(repeating: nil, count: questions.count)

    init(_ chosen: [Int?] = []) {
        for (index, answer) in chosen.prefix(Self.questions.count).enumerated() { self.chosen[index] = answer }
    }

    /// The way it is kept: "0,,2,1".
    var stored: String { chosen.map { $0.map(String.init) ?? "" }.joined(separator: ",") }

    init(stored: String) {
        self.init(stored.components(separatedBy: ",").map { part in
            Int(part).flatMap { (0..<Self.answers).contains($0) ? $0 : nil }
        })
    }

    var count: Int { chosen.compactMap { $0 }.count }
    var isComplete: Bool { count == Self.questions.count }
    var next: Int? { chosen.firstIndex { $0 == nil } }

    static func answerKey(_ question: Int, _ answer: Int) -> String { "mini.good.\(questions[question]).\(answer)" }

    /// "Golden light, laughter, a warm mug."
    var summary: String {
        let parts = chosen.enumerated().compactMap { question, answer in
            answer.map { question == 0 ? L10n.f("mini.good.light.summary", L10n.tr(Self.answerKey(0, $0)))
                : L10n.tr(Self.answerKey(question, $0)) }
        }
        return parts.isEmpty ? "" : parts.joined(separator: ", ").capitalizedFirst + "."
    }
}
