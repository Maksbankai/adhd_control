import CoreGraphics
import Foundation

/// The thread as pure geometry. It is described by its direction angle, so its length never changes
/// and it is smooth at every tangle value: 0 is a straight line, 1 is a tight knot.
struct ThreadCurve: Equatable, Sendable {
    static let segments = 260
    /// Straight tails run this far past each end, so the thread always leaves the screen.
    static let tail: CGFloat = 900

    var tangle: Double
    var length: CGFloat
    /// Seconds; makes the knot sway a little.
    var phase: Double = 0
    var pull: CGSize = .zero

    /// Points around the origin; the knot's own bounding box is centred on (0, 0).
    func points() -> [CGPoint] {
        let n = Self.segments
        let k = min(max(tangle, 0), 1)
        let h = Double(length) / Double(n)
        let weave = 2.5 * pow(k, 0.75), curl = 1.6 * k * k
        let sway = 0.1 * sin(phase * 0.5) * k
        var x = 0.0, y = 0.0
        var raw: [(Double, Double)] = [(0, 0)]
        raw.reserveCapacity(n + 1)
        for i in 0..<n {
            let s = (Double(i) + 0.5) / Double(n) * 2 - 1
            let ends = Self.smoothstep((1 - abs(s)) / 0.3)
            let angle = weave * ends * sin(3 * .pi * s + sway) + curl * ends * sin(.pi / 2 * s)
            x += h * cos(angle)
            y += h * sin(angle)
            raw.append((x, y))
        }
        let core = raw[(n / 5)..<(n * 4 / 5)]
        var minX = Double.infinity, maxX = -Double.infinity, minY = Double.infinity, maxY = -Double.infinity
        for p in core {
            minX = min(minX, p.0); maxX = max(maxX, p.0)
            minY = min(minY, p.1); maxY = max(maxY, p.1)
        }
        let midX = (minX + maxX) / 2, midY = (minY + maxY) / 2
        var out: [CGPoint] = []
        out.reserveCapacity(n + 3)
        for (i, p) in raw.enumerated() {
            let grip = pow(sin(.pi * Double(i) / Double(n)), 2)
            out.append(CGPoint(x: p.0 - midX + Double(pull.width) * grip,
                               y: p.1 - midY + Double(pull.height) * grip))
        }
        out.insert(CGPoint(x: out[0].x - Self.tail, y: out[0].y), at: 0)
        out.append(CGPoint(x: out[out.count - 1].x + Self.tail, y: out[out.count - 1].y))
        return out
    }

    static func smoothstep(_ v: Double) -> Double {
        let x = min(max(v, 0), 1)
        return x * x * (3 - 2 * x)
    }

    /// A place where the thread passes over itself.
    struct Crossing: Equatable, Sendable {
        /// Index of the segment drawn on top.
        var top: Int
        /// How many points of the top strand to redraw on each side.
        var reach: Int
    }

    /// Crossings alternate over / under along the thread, like a real knot.
    static func crossings(_ p: [CGPoint], width: CGFloat, gap: CGFloat) -> [Crossing] {
        struct Hit { var i: Int; var j: Int; var sine: CGFloat; var length: CGFloat }
        var hits: [Hit] = []
        let last = p.count - 2
        guard last > 8 else { return [] }
        for i in 1..<last {
            let a = p[i], b = p[i + 1]
            let rx = b.x - a.x, ry = b.y - a.y
            let len = hypot(rx, ry)
            guard len > 0.001 else { continue }
            var j = i + 6
            while j < last {
                let c = p[j]
                // Points are evenly spaced, so far-away strands can be skipped in one jump.
                let away = hypot(c.x - a.x, c.y - a.y) / len
                if away > 4 {
                    j += max(1, Int(away * 0.6) - 1)
                    continue
                }
                let d = p[j + 1]
                let sx = d.x - c.x, sy = d.y - c.y
                let z = rx * sy - ry * sx
                if abs(z) > 1e-9 {
                    let u = ((c.x - a.x) * sy - (c.y - a.y) * sx) / z
                    let v = ((c.x - a.x) * ry - (c.y - a.y) * rx) / z
                    if u >= 0, u < 1, v >= 0, v < 1 {
                        hits.append(Hit(i: i, j: j, sine: abs(z) / (len * max(hypot(sx, sy), 0.001)), length: len))
                    }
                }
                j += 1
            }
        }
        let visits = hits.enumerated()
            .flatMap { [(at: $0.element.i, hit: $0.offset), (at: $0.element.j, hit: $0.offset)] }
            .sorted { $0.at < $1.at }
        var top = [Int?](repeating: nil, count: hits.count)
        for (rank, visit) in visits.enumerated() where top[visit.hit] == nil {
            let hit = hits[visit.hit]
            top[visit.hit] = rank % 2 == 1 ? (hit.i == visit.at ? hit.j : hit.i) : visit.at
        }
        return hits.enumerated().map { index, hit in
            let reach = ((width * 0.85 + gap) / max(0.45, hit.sine) / hit.length).rounded(.up)
            return Crossing(top: top[index] ?? hit.i, reach: Int(reach))
        }
    }
}
