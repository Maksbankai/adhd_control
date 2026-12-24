import Foundation

/// 11. Kamera. Cuts the person's own story into sentences to look at one by one.
enum CameraStory {
    /// More would turn a two-minute activity into going over the whole quarrel again.
    static let limit = 6

    static func sentences(from text: String) -> [String] {
        var parts: [String] = []
        for line in text.components(separatedBy: .newlines) {
            var part = ""
            var rest = Substring(line)
            while let sign = rest.first {
                rest.removeFirst()
                part.append(sign)
                // The end of a sentence: a mark followed by a space. "3.5" and "itd.)" stay whole.
                if ".!?…".contains(sign), rest.first.map({ $0 == " " }) ?? true {
                    parts.append(part)
                    part = ""
                }
            }
            parts.append(part)
        }
        return Array(parts.map(\.trimmed).filter { $0.contains(where: \.isLetter) }.prefix(limit))
    }
}
