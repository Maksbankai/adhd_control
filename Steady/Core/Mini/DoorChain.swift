import CoreGraphics

/// 37. Łańcuszek. How far the door opens on its chain, and what to say in each place.
enum DoorChain: Int, CaseIterable, Hashable {
    case no, notToday, some

    /// Width of the gap, in points of the drawing.
    var gap: CGFloat { CGFloat(rawValue) * 48 }

    static func nearest(_ gap: CGFloat) -> DoorChain {
        allCases.min { abs($0.gap - gap) < abs($1.gap - gap) } ?? .notToday
    }

    /// The door follows the finger until the chain is tight, then only a hair more.
    static func held(_ gap: CGFloat) -> CGFloat {
        let longest = some.gap
        return gap > longest ? longest + (gap - longest) * 0.06 : max(0, gap)
    }

    /// Requests that come with words of their own; "own" fits any other.
    static let requests = ["out", "move", "task"]

    func phrase(_ request: String) -> String { L10n.tr("mini.chain.\(request).\(rawValue)") }
}
