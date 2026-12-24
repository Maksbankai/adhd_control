import Foundation

/// Several short notes kept as one waiting thing: worries in a box, tasks for tomorrow. One line each.
enum TextLines {
    static func split(_ stored: String) -> [String] {
        stored.components(separatedBy: "\n").map(\.trimmed).filter { !$0.isEmpty }
    }

    static func join(_ lines: [String]) -> String {
        lines.map { $0.components(separatedBy: .newlines).joined(separator: " ").trimmed }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}
