import SwiftData
import SwiftUI

/// 38. Nić. "Empty, I do not know who I am." Four small things that have been the person's own for years go on
/// one thread. The mood changes, the thread is the same.
struct ThreadView: View {
    private enum Stage: Hashable {
        /// The thread from another day.
        case kept
        case prompt(Int)
        case pull
        case tight
    }

    nonisolated static let ideas = 3

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var stage = Stage.prompt(0)
    @State private var beads: [String] = []
    /// Follows the number of beads, with an animation.
    @State private var strung: CGFloat = 0
    @State private var pull: CGFloat = 0
    @State private var hasOld = false

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            MiniBoard(size: BeadString.size, reserve: isPrompt ? 130 : 0) {
                BeadStringView(words: beads, string: BeadString(beads: strung, count: beads.count, pull: pull))
                if stage == .pull {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0)
                            .onChanged { drag in
                                withAnimation(calm ? nil : .interactiveSpring(response: 0.25, dampingFraction: 0.9)) {
                                    pull = min(1, max(0, drag.translation.width / 130))
                                }
                            }
                            .onEnded { drag in
                                if drag.translation.width / 130 > 0.7 { tighten() } else {
                                    withAnimation(calm ? nil : .spring(response: 0.5, dampingFraction: 0.7)) { pull = 0 }
                                }
                            })
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(beads.isEmpty ? L10n.tr("mini.thread.empty") : L10n.f("mini.thread.with", beads.joined(separator: ", ")))
            .accessibilityIdentifier("mini.thread.string")
        } footer: {
            footer
        }
        .onAppear {
            env.sound.prepare()
            if let old = ThreadStore.current(context), !old.beads.isEmpty {
                hasOld = true
                beads = old.beads
                strung = CGFloat(beads.count)
                pull = 1
                stage = .kept
            }
        }
    }

    private var isPrompt: Bool { if case .prompt = stage { return true } else { return false } }

    private var title: String {
        switch stage {
        case .kept: return L10n.tr("mini.thread.kept")
        case .prompt(let index): return L10n.tr("mini.thread.ask.\(index)")
        case .pull: return L10n.tr("mini.thread.pull")
        case .tight: return L10n.tr("mini.thread.holds")
        }
    }

    private var subtitle: String? {
        switch stage {
        case .kept: return nil
        case .prompt(let index): return index == 0 ? L10n.tr("mini.thread.ask.sub") : nil
        case .pull: return L10n.tr("mini.thread.pull.sub")
        case .tight: return L10n.tr(hasOld ? "mini.thread.holds.instead" : "mini.thread.holds.sub")
        }
    }

    @ViewBuilder private var footer: some View {
        switch stage {
        case .kept:
            Button(L10n.tr("mini.thread.good"), action: finish)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.thread.good")
            Button(L10n.tr("mini.thread.new"), action: startAgain)
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .accessibilityIdentifier("mini.thread.new")
            Button(L10n.tr("mini.thread.delete")) {
                ThreadStore.remove(context)
                hasOld = false
                startAgain()
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.thread.delete")
        case .prompt(let index):
            ChipsOrOwn(options: (0..<Self.ideas).map { L10n.tr("mini.thread.ask.\(index).\($0)") },
                       placeholder: L10n.tr("mini.thread.own"), identifier: "mini.thread", limit: 26) { words in
                string(words)
                next(after: index)
            }
            .id(index)
            Button(L10n.tr("mini.thread.skip")) { next(after: index) }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.thread.skip")
        case .pull:
            Button(L10n.tr("mini.thread.pullIt"), action: tighten)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.thread.pull")
        case .tight:
            Button(L10n.tr("mini.thread.keep")) {
                ThreadStore.keep(beads, context)
                finish()
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.thread.keep")
            Button(L10n.tr("mini.thread.leave"), action: finish)
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.thread.leave")
        }
    }

    private func string(_ words: String) {
        flow.draftAtRisk = true
        env.sound.play(.click)
        beads.append(words)
        withAnimation(calm ? nil : .spring(response: 0.6, dampingFraction: 0.72)) { strung = CGFloat(beads.count) }
    }

    private func next(after index: Int) {
        if index + 1 < BeadString.prompts {
            stage = .prompt(index + 1)
        } else if beads.isEmpty {
            // Nothing comes to mind: that is no proof of anything.
            flow.finish(L10n.tr("mini.thread.none"), L10n.tr("mini.thread.none.sub"), asks: false)
        } else {
            stage = .pull
        }
    }

    private func tighten() {
        guard stage == .pull else { return }
        stage = .tight
        env.haptics.play(.firm)
        env.sound.play(.good)
        withAnimation(calm ? nil : .spring(response: 0.7, dampingFraction: 0.72)) { pull = 1 }
    }

    private func startAgain() {
        withAnimation(calm ? nil : .easeOut(duration: 0.3)) {
            beads = []
            strung = 0
            pull = 0
        }
        stage = .prompt(0)
    }

    private func finish() {
        flow.finish(L10n.tr("mini.thread.end"), L10n.tr("mini.thread.end.sub"))
    }
}

/// Thread, beads and needle. Every bead has its own shape and colour.
struct BeadStringView: View, Animatable {
    let words: [String]
    var string: BeadString

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(string.beads, string.pull) }
        set {
            string.beads = newValue.first
            string.pull = newValue.second
        }
    }

    private static let colours: [(UInt32, UInt32)] = [(0xE8623F, 0xC4482A), (0x3E7BD6, 0x2A5CAB), (0xF0B63F, 0xCB8F1E), (0x12907F, 0x0B6A5D)]
    private static let violet = MiniPaint.hex(0x5B3AAE)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                let thread = Self.thread(string)
                context.stroke(thread.offsetBy(dx: 0, dy: 7), with: .color(Self.violet.opacity(0.18)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                context.stroke(thread, with: .color(Self.violet), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                for index in words.indices { Self.bead(context, index, at: string.bead(index), scale: string.presence(index)) }
                Self.needle(context, at: string.needle, turn: -14 * (1 - string.pull))
            }
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                let at = string.bead(index), isAbove = !index.isMultiple(of: 2)
                Text(word)
                    .font(.custom("Nunito-Bold", fixedSize: 15.5))
                    .foregroundStyle(MiniPaint.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .privacySensitive()
                    .frame(width: 104, height: 64, alignment: isAbove ? .bottom : .top)
                    .position(x: min(316, max(44, at.x)), y: at.y + (isAbove ? -66 : 66))
                    .opacity(Double(string.presence(index)))
            }
        }
        .frame(width: BeadString.size.width, height: BeadString.size.height)
        .accessibilityHidden(true)
    }

    private static func thread(_ string: BeadString) -> Path {
        let points = string.points
        var path = Path()
        path.move(to: points[0])
        for index in 0..<(points.count - 1) {
            let a = points[index], b = points[index + 1], middle = (a.x + b.x) / 2
            let wave = (1 - string.pull) * 24 * (index.isMultiple(of: 2) ? -1 : 1)
            path.addCurve(to: b, control1: CGPoint(x: middle - 6, y: a.y + wave), control2: CGPoint(x: middle + 6, y: b.y + wave))
        }
        return path
    }

    private static func bead(_ context: GraphicsContext, _ index: Int, at place: CGPoint, scale: CGFloat) {
        guard scale > 0.01 else { return }
        var context = context
        context.translateBy(x: place.x, y: place.y)
        context.scaleBy(x: scale, y: scale)
        let (light, dark) = colours[index % colours.count]
        let body: Path, shade: String
        switch index % 4 {
        case 0:
            body = Path(ellipseIn: CGRect(x: -25, y: -25, width: 50, height: 50))
            shade = "M-26 0Q0 16 26 0V26H-26Z"
        case 1:
            body = Path(roundedRect: CGRect(x: -24, y: -24, width: 48, height: 48), cornerRadius: 13)
            shade = "M-26 6H26V26H-26Z"
        case 2:
            body = Path(roundedRect: CGRect(x: -21, y: -21, width: 42, height: 42), cornerRadius: 6).applying(CGAffineTransform(rotationAngle: .pi / 4))
            shade = "M-32 3H32V32H-32Z"
        default:
            body = Path(ellipseIn: CGRect(x: -29, y: -22, width: 58, height: 44))
            shade = "M-30 0Q0 14 30 0V24H-30Z"
        }
        context.fill(body, with: .color(MiniPaint.hex(light)))
        var inside = context
        inside.clip(to: body)
        inside.fill(Path(svg: shade), with: .color(MiniPaint.hex(dark)))
        context.fill(Path(ellipseIn: CGRect(x: -15, y: -15, width: 14, height: 9)), with: .color(.white.opacity(0.55)))
    }

    private static func needle(_ context: GraphicsContext, at place: CGPoint, turn: CGFloat) {
        var context = context
        context.translateBy(x: place.x, y: place.y)
        context.rotate(by: .degrees(Double(turn)))
        context.fill(Path(svg: "M0 -4L64 -1.5Q70 0 64 1.5L0 4Q-7 0 0 -4Z"), with: .color(MiniPaint.hex(0x8C93A8)))
        context.stroke(Path(svg: "M3 0H15"), with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }
}

/// Four beads on a tight thread, without words.
struct ThreadKeepsake: View {
    var body: some View {
        BeadStringView(words: ["", "", "", ""], string: BeadString(beads: 4, count: 4, pull: 1))
            .frame(height: 110)
            .clipped()
            .scaleEffect(0.86)
            .frame(width: 310, height: 100)
    }
}
