import SwiftData
import SwiftUI

/// 22. Krojenie. The task is a loaf: cut it until the first piece is absurdly small, then do only that piece
/// for two minutes. The goal is the start, not the task.
struct CuttingView: View {
    /// A task people get stuck on and three ever smaller first pieces of it.
    private struct Example: Hashable {
        let key: String
        var name: String { L10n.tr("mini.cut.\(key)") }
        func piece(_ cut: Int) -> String { L10n.tr("mini.cut.\(key).\(cut)") }

        static let all = ["room", "mail", "study", "shower"].map(Example.init)
    }

    private enum Step: Hashable {
        case pick, name, small, cut, ready, timer
    }

    static let minutes = 2.0

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniPaused) private var paused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var step: Step
    @State private var example: Example?
    /// How many times the loaf has been cut, and how many before the last cut.
    @State private var cuts = 0
    @State private var cutsBefore = 0
    /// Follows `cuts` with an animation.
    @State private var slide: CGFloat = 0
    @State private var ownTask = ""
    @State private var ownPiece = ""
    @State private var piece: String
    @State private var knife: CGFloat = 0
    @State private var cutting = false
    @State private var endsAt: Date
    @State private var itemID: UUID?
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }

    /// With `item`: two minutes that are still running, or ended while the app was closed.
    /// With `task`: something that turned out too big in another activity.
    init(item: ReturnItem?, task: String? = nil) {
        _itemID = State(initialValue: item?.id)
        _piece = State(initialValue: item?.text ?? "")
        _endsAt = State(initialValue: item?.dueAt ?? Date())
        _ownTask = State(initialValue: task ?? "")
        _step = State(initialValue: item != nil ? .timer : task != nil ? .small : .pick)
    }

    var body: some View {
        MiniSteps(step: stage) { stage in
            switch stage {
            case .pick: pick
            case .name: name
            case .small: small
            case .timer: timer
            // Cutting and "only this much" share one loaf, so it stays in place.
            case .cut, .ready: board
            }
        }
        .onAppear { if itemID != nil { flow.dropsItemOnClose = true } }
    }

    private var stage: Step { step == .ready ? .cut : step }

    // MARK: What

    private var pick: some View {
        MiniScreen(title: L10n.tr("mini.cut.title")) {
            LoafView().frame(height: 170)
        } footer: {
            ForEach(Example.all, id: \.self) { item in
                Button(item.name) {
                    example = item
                    step = .cut
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.cut.\(item.key)")
            }
            Button(L10n.tr("mini.cut.own")) { step = .name }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.cut.own")
        }
    }

    private var name: some View {
        MiniScreen(title: L10n.tr("mini.cut.own.title")) {
            MiniPaper(placeholder: L10n.tr("mini.cut.own.placeholder"), text: $ownTask, lines: 1...3,
                      identifier: "mini.cut.task", focused: $focused)
        } footer: {
            next("mini.cut.start", enabled: !ownTask.trimmed.isEmpty) { step = .small }
        }
    }

    private var small: some View {
        MiniScreen(title: L10n.tr("mini.cut.small.title"), subtitle: L10n.tr("mini.cut.small.sub")) {
            VStack(spacing: Spacing.m) {
                MiniPaper(placeholder: L10n.tr("mini.cut.small.placeholder"), text: $ownPiece, lines: 1...3,
                          identifier: "mini.cut.piece", focused: $focused)
                // For a moment when even this question is too much.
                VStack(spacing: Spacing.s) {
                    ForEach(1..<4, id: \.self) { i in
                        Button(L10n.tr("mini.cut.hint.\(i)")) {
                            focused = false
                            ownPiece = L10n.tr("mini.cut.hint.\(i)")
                        }
                        .buttonStyle(MiniRowStyle())
                        .accessibilityIdentifier("mini.cut.hint.\(i)")
                    }
                }
            }
        } footer: {
            next("mini.cut.cut", enabled: !ownPiece.trimmed.isEmpty) {
                piece = ownPiece.trimmed
                step = .ready
                Task {
                    // Let the board arrive, then cut the loaf down to the piece they named.
                    try? await Task.sleep(for: .milliseconds(450))
                    chop(to: LoafView.steps.count - 1)
                }
            }
        }
    }

    private func next(_ key: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(L10n.tr(key)) {
            focused = false
            action()
        }
        .buttonStyle(PillButtonStyle(kind: .primary))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
        .accessibilityIdentifier(key)
    }

    // MARK: Cut

    private var board: some View {
        MiniScreen(title: boardTitle, subtitle: boardSubtitle, fixed: true) {
            LoafView(cuts: cuts, cutsBefore: cutsBefore, slide: slide, knife: step == .cut && !cutting ? knife : nil)
                .frame(height: 230)
                .contentShape(Rectangle())
                .gesture(knifeDrag)
                .accessibilityElement()
                .accessibilityLabel(L10n.tr("mini.cut.loaf"))
                .accessibilityIdentifier("mini.cut.loaf")
        } footer: {
            if step == .cut {
                Button(L10n.tr("mini.cut.cut")) { chop(to: cuts + 1) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .disabled(cutting)
                    .accessibilityIdentifier("mini.cut.cut")
                // Keeps its place before the first cut, so the button does not jump.
                Button(L10n.tr("mini.cut.enough")) { step = .ready }
                    .buttonStyle(MiniLinkStyle())
                    .opacity(cuts > 0 ? 1 : 0)
                    .disabled(cuts == 0 || cutting)
                    .accessibilityHidden(cuts == 0)
                    .accessibilityIdentifier("mini.cut.enough")
            } else {
                Button(L10n.tr("mini.cut.go"), action: start)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.cut.go")
                Button(L10n.tr("mini.cut.notToday")) {
                    flow.finish(L10n.tr("mini.cut.rest"), L10n.tr("mini.cut.rest.sub"), asks: false)
                }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.cut.notToday")
            }
        }
    }

    private var boardTitle: String {
        if step == .ready { return piece }
        return cuts == 0 ? (example?.name ?? "") : piece
    }

    private var boardSubtitle: String {
        if step == .ready { return L10n.tr("mini.cut.ready.sub") }
        return L10n.tr(cuts == 0 ? "mini.cut.first.sub" : "mini.cut.again.sub")
    }

    private var knifeDrag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                guard step == .cut, !cutting else { return }
                knife = min(max(value.translation.height / 130, 0), 1)
                if knife >= 1 { chop(to: cuts + 1) }
            }
            .onEnded { _ in
                guard !cutting else { return }
                if knife > 0.7 {
                    chop(to: cuts + 1)
                } else {
                    withAnimation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.7)) { knife = 0 }
                }
            }
    }

    /// The cut-off part slides away and the smaller piece gets its name.
    private func chop(to target: Int) {
        guard !cutting, target > cuts, target < LoafView.steps.count else { return }
        cutting = true
        knife = 0
        cutsBefore = cuts
        cuts = target
        if let example { piece = example.piece(cuts) }
        env.haptics.play(.beat)
        env.sound.play(.cut)
        withAnimation(calm ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.75)) { slide = CGFloat(target) }
        Task {
            try? await Task.sleep(for: .milliseconds(calm ? 200 : 780))
            cutting = false
            if cuts == LoafView.steps.count - 1 { step = .ready }
        }
    }

    // MARK: Two minutes

    private func start() {
        let now = Date()
        endsAt = now.addingTimeInterval(Self.minutes * 60 / env.launch.timeScale)
        // Kept until the end, so the two minutes survive a closed app. A sound at the end only if
        // notifications are already allowed: this is no moment for a system question.
        let item = ReturnItem(gameID: .cutting, text: piece, dueAt: endsAt, now: now)
        item.wantsReminder = env.reminders.permission == .allowed
        context.insert(item)
        try? context.save()
        itemID = item.id
        flow.itemID = item.id
        flow.dropsItemOnClose = true
        env.reminders.sync(context)
        step = .timer
    }

    private var timer: some View {
        MiniScreen(title: piece, subtitle: L10n.tr("mini.cut.timer.sub")) {
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let left = max(0, endsAt.timeIntervalSince(timeline.date))
                let whole = Self.minutes * 60 / env.launch.timeScale
                ZStack {
                    Circle().fill(Color.steady.surfacePrimary)
                    Circle()
                        .trim(from: 0, to: min(1, left / whole))
                        .stroke(MiniPaint.crust, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(22)
                        .animation(calm ? nil : .linear(duration: 1), value: left)
                    Text(Duration.seconds(left.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                        .textRole(.numeral)
                        .foregroundStyle(Color.steady.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .frame(maxWidth: 160)
                }
                .frame(width: 250, height: 250)
                .accessibilityElement(children: .combine)
            }
        } footer: {
            Button(L10n.tr("mini.cut.done"), action: finish)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.cut.done")
        }
        .task(id: paused) {
            guard !paused else { return }
            try? await Task.sleep(for: .seconds(max(0, endsAt.timeIntervalSinceNow)))
            if !Task.isCancelled, step == .timer {
                env.haptics.play(.firm)
                finish()
            }
        }
    }

    private func finish() {
        forget()
        flow.finish(L10n.tr("mini.cut.started"), L10n.tr("mini.cut.started.sub"), asks: false)
    }

    /// Started, so the piece is not kept.
    private func forget() {
        guard let itemID else { return }
        self.itemID = nil
        flow.itemID = nil
        if let item = MiniStore.item(itemID, context) { MiniStore.remove(item, context) }
        env.reminders.sync(context)
    }
}

/// The loaf on its board. The kept piece is on the left; the cut-off part slides away to the right.
struct LoafView: View, Animatable {
    /// How much of the loaf is left after each cut.
    static let steps: [CGFloat] = [1, 0.52, 0.25, 0.1]

    var cuts = 0
    var cutsBefore = 0
    /// Runs from `cutsBefore` to `cuts` while the cut-off part leaves.
    var slide: CGFloat = 0
    /// How far down the knife is, 0–1. nil: no knife.
    var knife: CGFloat?

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(slide, knife ?? 0) }
        set {
            slide = newValue.first
            if knife != nil { knife = newValue.second }
        }
    }

    /// 0: just cut, 1: the rest is gone.
    private var away: CGFloat {
        guard cuts > cutsBefore else { return 1 }
        return min(max((slide - CGFloat(cutsBefore)) / CGFloat(cuts - cutsBefore), 0), 1)
    }

    var body: some View {
        Canvas { context, size in
            let kept = Self.steps[cuts], before = Self.steps[cutsBefore], gone = away
            let length = min(size.width - 24, 330)
            let height: CGFloat = 116
            let top = size.height - height - 34
            // The board.
            context.fill(Path(roundedRect: CGRect(x: 0, y: size.height - 26, width: size.width, height: 18),
                              cornerRadius: 9), with: .color(MiniPaint.board))
            // The piece moves to the middle while the rest leaves.
            let start = size.width / 2 - length * (before + (kept - before) * gone) / 2
            if gone < 1 {
                var rest = context
                rest.translateBy(x: gone * size.width * 1.1, y: 0)
                rest.opacity = 1 - gone * 0.4
                bread(rest, from: kept, to: before, x: start, top: top, length: length, height: height)
            }
            bread(context, from: 0, to: kept, x: start, top: top, length: length, height: height)

            if let knife, cuts + 1 < Self.steps.count {
                let x = start + length * Self.steps[cuts + 1]
                let tip = top - 4 + knife * (height + 8)
                var guide = Path()
                guide.move(to: CGPoint(x: x, y: top - 6))
                guide.addLine(to: CGPoint(x: x, y: top + height))
                context.stroke(guide, with: .color(MiniPaint.rim.opacity(0.55)),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
                let blade = RectangleCornerRadii(topLeading: 3, bottomLeading: 12, bottomTrailing: 3, topTrailing: 3)
                context.fill(Path(roundedRect: CGRect(x: x - 7, y: tip - 58, width: 14, height: 58), cornerRadii: blade),
                             with: .color(MiniPaint.steel))
                context.fill(Path(roundedRect: CGRect(x: x - 10, y: tip - 98, width: 20, height: 44), cornerRadius: 8),
                             with: .color(MiniPaint.rim))
            }
        }
    }

    /// The part of the loaf between two fractions of its length.
    private func bread(_ context: GraphicsContext, from: CGFloat, to: CGFloat, x: CGFloat, top: CGFloat,
                       length: CGFloat, height: CGFloat) {
        let left = x + length * from, right = x + length * to
        var part = context
        part.clip(to: Path(CGRect(x: left, y: top - 10, width: right - left, height: height + 20)))
        let whole = CGRect(x: x, y: top, width: length, height: height)
        part.fill(Path(roundedRect: whole, cornerRadius: 54), with: .color(MiniPaint.crustShade))
        part.fill(Path(roundedRect: whole.offsetBy(dx: 0, dy: -7), cornerRadius: 54), with: .color(MiniPaint.crust))
        for i in 0..<5 {
            var mark = Path()
            let at = x + length * (0.16 + CGFloat(i) * 0.18)
            mark.move(to: CGPoint(x: at, y: top + 10))
            mark.addLine(to: CGPoint(x: at - 20, y: top + 56))
            part.stroke(mark, with: .color(MiniPaint.crustMark), style: StrokeStyle(lineWidth: 11, lineCap: .round))
        }
        // The soft inside where it was cut. It follows the outline, so a small end piece stays round.
        let face = min(9, (right - left) * 0.35)
        for (cut, edge) in [(from > 0.01, left), (to < 0.99, right - face)] where cut {
            var inside = context
            inside.clip(to: Path(CGRect(x: edge, y: top - 10, width: face, height: height + 20)))
            inside.fill(Path(roundedRect: whole.offsetBy(dx: 0, dy: -7).insetBy(dx: 0, dy: 5), cornerRadius: 50),
                        with: .color(MiniPaint.crumb))
        }
    }
}
