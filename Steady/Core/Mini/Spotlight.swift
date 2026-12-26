import CoreGraphics

/// 32. Reflektor. A hall full of people who are busy with themselves, and one lamp.
struct Spotlight: Equatable {
    static let size = CGSize(width: 360, height: 420)
    /// The person on the stage.
    static let me = CGPoint(x: 180, y: 176)
    static let heads = [CGPoint(x: 68, y: 268), CGPoint(x: 180, y: 276), CGPoint(x: 292, y: 268),
                        CGPoint(x: 42, y: 356), CGPoint(x: 134, y: 364), CGPoint(x: 226, y: 364), CGPoint(x: 318, y: 356)]
    /// The button goes through the hall in this order, so the light really travels.
    static let tour = [1, 3, 5, 0, 4, 2, 6]
    /// After this many people it is clear that nobody is watching.
    static let enough = 4

    private(set) var lit: Int?
    private(set) var seen: Set<Int> = []
    private var tourStep = 0

    var isDone: Bool { seen.count >= Self.enough }

    /// Returns true when the light has just found somebody.
    mutating func point(at place: CGPoint) -> Bool {
        let near = Self.heads.indices.min { Self.distance(Self.heads[$0], place) < Self.distance(Self.heads[$1], place) }
        let found = near.flatMap { Self.distance(Self.heads[$0], place) < 52 ? $0 : nil }
        guard found != lit else { return false }
        lit = found
        if let found { seen.insert(found) }
        return found != nil
    }

    mutating func next() -> CGPoint {
        let place = Self.heads[Self.tour[tourStep % Self.tour.count]]
        tourStep += 1
        return place
    }

    /// Where the light may go: over the stage and the hall, never up to the ceiling.
    static func inside(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(350, max(10, point.x)), y: min(390, max(150, point.y)))
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
}
