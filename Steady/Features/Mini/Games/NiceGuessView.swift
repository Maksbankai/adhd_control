import SwiftUI

/// 30. Zgadnij, czy będzie miło. When nothing seems worth doing: guess how pleasant five minutes will be, do them,
/// then pour how it really was. First the deed, then the feeling.
struct NiceGuessView: View {
    nonisolated static let ideas = ["song", "shower", "tea", "walk"]
    /// When to ask how it was.
    static let ask: TimeInterval = 10 * 60

    private enum Step: Hashable {
        case pick, own, guess, go, after, result
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var step: Step
    @State private var what: String
    @State private var draft = ""
    @State private var guess: Int
    @State private var real: Int
    @State private var itemID: UUID?
    /// The last thing that was better than its guess.
    @State private var surprise: String?
    @FocusState private var focused: Bool

    /// With `item`: the glass is waiting.
    init(item: ReturnItem?) {
        let running = item.flatMap { item in item.modelContext.flatMap { GuessStore.find(item.id, $0) } }
        let level = running.map { Int($0.expected) } ?? 2
        _itemID = State(initialValue: running == nil ? nil : item?.id)
        _what = State(initialValue: running?.what ?? "")
        _guess = State(initialValue: level)
        _real = State(initialValue: level)
        _step = State(initialValue: running == nil ? .pick : .go)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .pick: pick
            case .own: own
            case .guess: pour
            case .go: go
            case .after: after
            case .result: result
            }
        }
        .onAppear {
            env.sound.prepare()
            if itemID != nil { env.reminders.clearDelivered() }
            surprise = GuessStore.finished(.niceGuess, context).first { ($0.actual ?? 0) > $0.expected }?.what
        }
    }

    // MARK: Something small

    private var pick: some View {
        MiniScreen(title: L10n.tr("mini.nice.pick"),
                   subtitle: surprise.map { L10n.f("mini.nice.surprise", $0) } ?? L10n.tr("mini.nice.pick.sub")) {
            GlassView(level: 0).frame(height: 170)
        } footer: {
            ForEach(Self.ideas, id: \.self) { idea in
                Button(L10n.tr("mini.nice.idea.\(idea)").capitalizedFirst) { choose(L10n.tr("mini.nice.idea.\(idea)")) }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.nice.idea.\(idea)")
            }
            Button(L10n.tr("mini.cut.own")) { step = .own }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.nice.own")
        }
    }

    private var own: some View {
        MiniScreen(title: L10n.tr("mini.nice.own"), subtitle: L10n.tr("mini.nice.own.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.nice.own.placeholder"), text: $draft, lines: 1...2,
                      identifier: "mini.nice.text", focused: $focused)
        } footer: {
            Button(L10n.tr("common.next")) {
                focused = false
                choose(String(draft.trimmed.prefix(80)))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(draft.trimmed.isEmpty)
            .opacity(draft.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.nice.next")
        }
    }

    private func choose(_ thing: String) {
        what = thing
        step = .guess
    }

    // MARK: The guess

    private var pour: some View {
        MiniScreen(title: L10n.tr("mini.nice.guess"), subtitle: L10n.f("mini.nice.guess.sub", what.capitalizedFirst), fixed: true) {
            PourableGlass(level: $guess)
        } footer: {
            stepper($guess)
            Button(L10n.tr("mini.nice.this"), action: start)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.nice.this")
        }
    }

    private func stepper(_ level: Binding<Int>) -> some View {
        HStack(spacing: Spacing.s) {
            Button(L10n.tr("mini.nice.less")) { level.wrappedValue = max(0, level.wrappedValue - 1) }
                .buttonStyle(ChipStyle())
                .fixedSize()
                .accessibilityIdentifier("mini.nice.less")
            Text(verbatim: "\(level.wrappedValue)")
                .font(TextRole.pally(.bold, 32, .title))
                .foregroundStyle(Color.steady.textPrimary)
                .contentTransition(.numericText(value: Double(level.wrappedValue)))
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("mini.nice.value")
            Button(L10n.tr("mini.nice.more")) { level.wrappedValue = min(10, level.wrappedValue + 1) }
                .buttonStyle(ChipStyle())
                .fixedSize()
                .accessibilityIdentifier("mini.nice.more")
        }
    }

    private func start() {
        itemID = GuessStore.start(.niceGuess, what: what, expected: Double(guess), dueAt: Date().addingTimeInterval(Self.ask), context)
        flow.itemID = itemID
        step = .go
    }

    private var go: some View {
        MiniScreen(title: L10n.tr("mini.nice.go"), subtitle: L10n.f("mini.nice.go.sub", what.capitalizedFirst)) {
            GlassView(level: guess).frame(height: 270)
        } footer: {
            Button(L10n.tr("mini.nice.back")) {
                real = guess
                step = .after
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.nice.back")
            if let itemID, let item = MiniStore.item(itemID, context), !item.isDue() {
                RemindLink(itemID: itemID, title: L10n.tr("mini.nice.remind"))
            }
            Button(L10n.tr("mini.nice.notToday")) {
                if let itemID { GuessStore.cancel(itemID, context) }
                end()
                flow.finish(L10n.tr("mini.nice.notToday.end"), L10n.tr("mini.nice.notToday.end.sub"), asks: false)
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.nice.notToday")
        }
    }

    // MARK: How it was

    private var after: some View {
        MiniScreen(title: L10n.tr("mini.nice.after"), subtitle: L10n.tr("mini.nice.after.sub"), fixed: true) {
            PourableGlass(level: $real, mark: guess)
        } footer: {
            stepper($real)
            Button(L10n.tr("mini.nice.that")) {
                if let itemID { GuessStore.finish(itemID, actual: Double(real), context) }
                end()
                step = .result
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.nice.that")
        }
    }

    private func end() {
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }

    private var result: some View {
        let outcome = JoyOutcome(expected: guess, actual: real)
        return MiniScreen(title: L10n.tr("mini.nice.result.\(outcome.rawValue)")) {
            VStack(spacing: Spacing.m) {
                GlassView(level: real, mark: guess).frame(height: 230)
                NotAGradeNote(text: L10n.tr("mini.nice.result.\(outcome.rawValue).sub"))
            }
        } footer: {
            Button(L10n.tr("common.done")) { env.closeMini() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.done")
        }
        .onAppear { env.sound.play(.good) }
    }
}

/// The glass under a finger.
private struct PourableGlass: View {
    @Binding var level: Int
    var mark: Int?

    var body: some View {
        GlassView(level: level, mark: mark)
            .frame(height: 280)
            .contentShape(Rectangle())
            .overlay {
                GeometryReader { geo in
                    Color.clear.contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                            level = min(max(Int(((geo.size.height - value.location.y) / geo.size.height * 11 - 0.5).rounded()), 0), 10)
                        })
                }
            }
            .sensoryFeedback(.selection, trigger: level)
            .accessibilityElement()
            .accessibilityLabel(L10n.tr("mini.nice.glass"))
            .accessibilityValue(L10n.f("mini.nice.glass.value", String(level)))
            .accessibilityAdjustableAction { level = min(max(level + ($0 == .increment ? 1 : -1), 0), 10) }
            .accessibilityIdentifier("mini.nice.glass")
    }
}

/// A glass filled from 0 to 10. `mark`: a dotted line where the guess was.
struct GlassView: View {
    let level: Int
    var mark: Int?

    var body: some View {
        GlassDrawing(level: CGFloat(level), mark: mark, label: mark == nil ? "" : L10n.tr("mini.long.guessed"))
            .calmAnimation(.spring(response: 0.45, dampingFraction: 0.72), value: level)
            .accessibilityHidden(true)
    }
}

private struct GlassDrawing: View, Animatable {
    var level: CGFloat
    let mark: Int?
    let label: String

    /// `depth`: 0 at the surface, 1 at the bottom.
    private static let bubbles: [(x: CGFloat, depth: CGFloat, radius: CGFloat)] = [
        (-38, 0.25, 6), (12, 0.45, 4), (34, 0.7, 7), (-18, 0.8, 5), (-46, 0.62, 4),
    ]

    var animatableData: CGFloat {
        get { level }
        set { level = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 330, size.height / 300)
            context.translateBy(x: size.width / 2, y: size.height / 2 - 150 * scale)
            context.scaleBy(x: scale, y: scale)
            let top: CGFloat = 8, height: CGFloat = 282, half: CGFloat = 74
            func surface(_ value: CGFloat) -> CGFloat { top + height - value / 10 * height * 0.93 }
            var glass = Path()
            glass.move(to: CGPoint(x: -half, y: top))
            glass.addLine(to: CGPoint(x: half, y: top))
            glass.addLine(to: CGPoint(x: half - 14, y: top + height))
            glass.addLine(to: CGPoint(x: -half + 14, y: top + height))
            glass.closeSubpath()
            context.fill(glass, with: .color(.white.opacity(0.6)))
            if level > 0.05 {
                var inside = context
                inside.clip(to: glass)
                let y = surface(level)
                var juice = Path()
                juice.move(to: CGPoint(x: -half - 6, y: top + height + 4))
                for x in stride(from: -half - 6, through: half + 6, by: 6) {
                    juice.addLine(to: CGPoint(x: x, y: y + 4 * sin(x / 15)))
                }
                juice.addLine(to: CGPoint(x: half + 6, y: top + height + 4))
                juice.closeSubpath()
                inside.fill(juice, with: .linearGradient(Gradient(colors: [MiniPaint.hex(0xFF9C6B), MiniPaint.hex(0xFF7743)]),
                                                         startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: top + height)))
                for bubble in Self.bubbles {
                    let r = bubble.radius, centre = y + (top + height - y) * bubble.depth
                    inside.fill(Path(ellipseIn: CGRect(x: bubble.x - r, y: centre - r, width: 2 * r, height: 2 * r)),
                                with: .color(MiniPaint.hex(0xFFC4A3)))
                }
            }
            var walls = Path()
            walls.move(to: CGPoint(x: -half - 3, y: top - 2))
            walls.addLine(to: CGPoint(x: -half + 12, y: top + height + 4))
            walls.addLine(to: CGPoint(x: half - 12, y: top + height + 4))
            walls.addLine(to: CGPoint(x: half + 3, y: top - 2))
            context.stroke(walls, with: .color(MiniPaint.ink), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
            if let mark {
                let y = surface(CGFloat(mark))
                var line = Path()
                line.move(to: CGPoint(x: -half - 26, y: y))
                line.addLine(to: CGPoint(x: half + 26, y: y))
                context.stroke(line, with: .color(MiniPaint.ink), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [1, 11]))
                context.draw(Text(label).font(.custom("Nunito-Bold", fixedSize: max(16, 14 / scale))).foregroundStyle(MiniPaint.ink),
                             at: CGPoint(x: half + 20, y: y - 13), anchor: .leading)
            }
        }
    }
}
