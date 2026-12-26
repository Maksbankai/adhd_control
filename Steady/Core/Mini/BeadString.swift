import CoreGraphics
import Foundation

/// 38. Nić. Where the beads, the thread and the needle are: loose at first, straight when the thread is pulled.
struct BeadString {
    static let size = CGSize(width: 360, height: 330)
    static let prompts = 4

    /// Grows by one with every bead; between two whole numbers the needle is on its way.
    var beads: CGFloat
    /// How many there are in the end: only this many stand in the middle.
    var count: Int
    /// 0 loose, 1 tight.
    var pull: CGFloat

    /// How far a bead is already on the thread, 0–1.
    func presence(_ index: Int) -> CGFloat { min(1, max(0, beads - CGFloat(index))) }

    func bead(_ index: Int) -> CGPoint {
        let i = CGFloat(index)
        let loose = CGPoint(x: 44 + i * 80, y: 176 + ((index.isMultiple(of: 2) ? 200 : 126) - 176) * presence(index))
        let step = count > 1 ? min(92, 268 / CGFloat(count - 1)) : 0
        let tight = CGPoint(x: 180 + (i - CGFloat(count - 1) / 2) * step, y: 165)
        return Self.mix(loose, tight, pull)
    }

    var needle: CGPoint {
        Self.mix(CGPoint(x: min(338, 60 + beads * 80), y: 176), CGPoint(x: 640, y: 165), pull)
    }

    /// From beyond the left edge through every bead to the needle.
    var points: [CGPoint] {
        let on = Int(beads.rounded(.up))
        return [CGPoint(x: -260, y: 170)] + (0..<max(0, on)).map(bead) + [needle]
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}
