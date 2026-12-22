import SwiftUI

extension GraphicsContext {
    /// Draws a polyline thread with over / under bridges where it crosses itself.
    func drawThread(_ p: [CGPoint], width: CGFloat, ink: Color, ground: Color, gap: CGFloat = 5) {
        func strand(_ from: Int, _ to: Int, _ color: Color, _ w: CGFloat) {
            let lower = max(0, from), upper = min(p.count - 1, to)
            guard lower < upper else { return }
            var path = Path()
            path.addLines(Array(p[lower...upper]))
            stroke(path, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .butt, lineJoin: .round))
        }
        strand(0, p.count - 1, ink, width)
        for crossing in ThreadCurve.crossings(p, width: width, gap: gap) {
            strand(crossing.top - crossing.reach, crossing.top + 1 + crossing.reach, ground, width + gap * 2)
            strand(crossing.top - crossing.reach - 2, crossing.top + crossing.reach + 3, ink, width)
        }
    }
}

/// The app's one picture: a thread as tangled as the feeling. Animates when `tangle` changes and
/// sways a little unless motion is unwelcome. Decorative by default; screens add their own label.
struct ThreadView: View {
    var tangle: Double
    var ground: Color
    var ink: Color = .lab.ink
    /// Thread length for a 393 pt wide drawing; scales with the view's width.
    var length: CGFloat = 1300
    var width: CGFloat = 12
    var pull: CGSize = .zero
    var sways = true
    @Environment(\.isStill) private var isStill

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: isStill || !sways)) { context in
            ThreadCanvas(tangle: tangle, pullX: pull.width, pullY: pull.height, ground: ground, ink: ink,
                         length: length, width: width,
                         phase: isStill || !sways ? 0 : context.date.timeIntervalSinceReferenceDate)
        }
        .accessibilityHidden(true)
    }
}

private struct ThreadCanvas: View, Animatable {
    var tangle: Double
    var pullX: CGFloat
    var pullY: CGFloat
    let ground: Color
    let ink: Color
    let length: CGFloat
    let width: CGFloat
    let phase: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(tangle, AnimatablePair(pullX, pullY)) }
        set {
            tangle = newValue.first
            pullX = newValue.second.first
            pullY = newValue.second.second
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 393, size.height / 300)
            let curve = ThreadCurve(tangle: tangle, length: length * scale, phase: phase,
                                    pull: CGSize(width: pullX, height: pullY))
            let points = curve.points().map { CGPoint(x: $0.x + size.width / 2, y: $0.y + size.height / 2) }
            // A small knot needs a thinner thread, or its crossings merge into a blot.
            let line = min(width, max(3.5, length * scale / 95))
            context.drawThread(points, width: line, ink: ink, ground: ground, gap: max(2, line * 0.4))
        }
    }
}

/// Small fixed knot for tiles, rows and the week strip.
struct ThreadGlyph: View {
    var tangle: Double
    var ground: Color
    var ink: Color = .lab.ink
    var width: CGFloat = 4

    var body: some View {
        ThreadCanvas(tangle: tangle, pullX: 0, pullY: 0, ground: ground, ink: ink,
                     length: 1250, width: width, phase: 0)
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Progress as a thread: the finished part lies straight, the rest is still wavy.
struct ThreadProgress: View, Animatable {
    /// 0...1
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Canvas { context, size in
            var done = Path(), rest = Path()
            let split = size.width * min(max(value, 0), 1)
            done.move(to: CGPoint(x: 2, y: size.height / 2))
            done.addLine(to: CGPoint(x: max(2, split), y: size.height / 2))
            rest.move(to: CGPoint(x: max(2, split), y: size.height / 2))
            for x in stride(from: max(2, split), through: size.width - 2, by: 1.5) {
                let ease = min(1, (x - split) / 12)
                rest.addLine(to: CGPoint(x: x, y: size.height / 2 + 4 * ease * sin((x - split) / 4.6)))
            }
            let style = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            context.stroke(rest, with: .color(.lab.ink.opacity(0.3)), style: style)
            context.stroke(done, with: .color(.lab.ink), style: style)
        }
        .frame(height: 18)
    }
}
