import SwiftUI

/// 24. Ile to potrwa. A guess on the dial, then the thing itself, then the real time on top of the guess.
/// After a few times the dial says what such a guess usually turns into.
struct HowLongView: View {
    private enum Step: Hashable {
        case guess, running, result, fix
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniPaused) private var paused
    @State private var step: Step
    @State private var guess: Int
    @State private var real = 0
    @State private var corrected = 1
    @State private var startedAt: Date
    @State private var itemID: UUID?
    /// Kept after the end, to correct the time.
    @State private var guessID: UUID?
    @State private var history: [TimeRuler.Pair] = []

    /// With `item`: the clock is still running, also after the app was closed.
    init(item: ReturnItem?) {
        let running = item.flatMap { item in item.modelContext.flatMap { GuessStore.find(item.id, $0) } }
        _itemID = State(initialValue: running == nil ? nil : item?.id)
        _guessID = State(initialValue: running?.id)
        _guess = State(initialValue: running.map { Int($0.expected) } ?? 20)
        _startedAt = State(initialValue: running?.startedAt ?? Date())
        _step = State(initialValue: running == nil ? .guess : .running)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .guess: ask
            case .running: running
            case .result: result
            case .fix: fix
            }
        }
        .onAppear {
            if itemID != nil { env.reminders.clearDelivered() }
            loadHistory()
        }
    }

    private func loadHistory() {
        history = GuessStore.finished(.howLong, context).filter { $0.id != guessID }
            .map { TimeRuler.Pair(expected: $0.expected, actual: $0.actual ?? 0) }
    }

    // MARK: Guess

    private var usual: String {
        TimeRuler.usual(for: guess, history: history).map { L10n.f("mini.long.usual", TimeRuler.text($0)) }
            ?? L10n.tr("mini.long.ask.sub")
    }

    private var ask: some View {
        MiniScreen(title: L10n.tr("mini.long.ask"), subtitle: usual, fixed: true) {
            dial($guess)
        } footer: {
            stepper($guess)
            Button(L10n.tr("mini.long.start"), action: start)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.long.start")
        }
    }

    private func dial(_ minutes: Binding<Int>) -> some View {
        ClockDial(guess: minutes.wrappedValue, hasHand: true)
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 320)
            .overlay {
                GeometryReader { geo in
                    Color.clear.contentShape(Circle())
                        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                            let x = value.location.x - geo.size.width / 2, y = value.location.y - geo.size.height / 2
                            // In the very middle the direction jumps around.
                            guard hypot(x, y) > 24 else { return }
                            var angle = atan2(y, x) + .pi / 2
                            if angle < 0 { angle += 2 * .pi }
                            minutes.wrappedValue = TimeRuler.turned(minutes.wrappedValue,
                                                                    toMinuteOnDial: Int((angle / (2 * .pi) * 60).rounded()))
                        })
                }
            }
            .sensoryFeedback(.selection, trigger: minutes.wrappedValue / 5)
            .accessibilityElement()
            .accessibilityLabel(L10n.tr("mini.long.dial"))
            .accessibilityValue(TimeRuler.text(minutes.wrappedValue))
            .accessibilityAdjustableAction { change(minutes, by: $0 == .increment ? 5 : -5) }
            .accessibilityIdentifier("mini.long.dial")
    }

    private func stepper(_ minutes: Binding<Int>) -> some View {
        HStack(spacing: Spacing.s) {
            Button { change(minutes, by: -5) } label: { Text(verbatim: "−5") }
                .buttonStyle(ChipStyle())
                .accessibilityLabel(L10n.tr("mini.long.less"))
                .accessibilityIdentifier("mini.long.less")
            Text(TimeRuler.text(minutes.wrappedValue))
                .font(TextRole.pally(.bold, 28, .title))
                .foregroundStyle(Color.steady.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("mini.long.value")
            Button { change(minutes, by: 5) } label: { Text(verbatim: "+5") }
                .buttonStyle(ChipStyle())
                .accessibilityLabel(L10n.tr("mini.long.more"))
                .accessibilityIdentifier("mini.long.more")
        }
    }

    private func change(_ minutes: Binding<Int>, by amount: Int) {
        // From 1 up it goes to 5, not 6.
        let from = minutes.wrappedValue == 1 && amount > 0 ? 0 : minutes.wrappedValue
        minutes.wrappedValue = min(max(from + amount, 1), TimeRuler.longest)
    }

    private func start() {
        env.haptics.play(.firm)
        startedAt = Date()
        itemID = GuessStore.start(.howLong, expected: Double(guess),
                                  dueAt: startedAt.addingTimeInterval(Double(guess) * 60 / env.launch.timeScale),
                                  now: startedAt, context)
        guessID = itemID
        flow.itemID = itemID
        step = .running
    }

    // MARK: Doing it

    private func elapsed(_ now: Date = Date()) -> Double {
        max(0, now.timeIntervalSince(startedAt)) * env.launch.timeScale / 60
    }

    private var running: some View {
        TimelineView(.animation(minimumInterval: 1, paused: paused)) { timeline in
            let minutes = elapsed(timeline.date)
            let isOver = minutes >= Double(guess)
            MiniScreen(title: L10n.tr(isOver ? "mini.long.over" : "mini.long.running"),
                       subtitle: isOver ? L10n.f("mini.long.over.sub", TimeRuler.text(Int(minutes)))
                           : L10n.f("mini.long.running.sub", TimeRuler.text(guess)),
                       fixed: true) {
                ClockDial(guess: guess, live: minutes)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 320)
                    .accessibilityElement()
                    .accessibilityLabel(L10n.f("mini.long.live", TimeRuler.text(Int(minutes))))
            } footer: {
                Button(L10n.tr("mini.long.done"), action: finish)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.long.done")
                if let itemID, !isOver { RemindLink(itemID: itemID, title: L10n.tr("mini.long.remind")) }
                Button(L10n.tr("mini.long.cancel"), action: cancel)
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.long.cancel")
            }
        }
    }

    private func finish() {
        real = max(1, Int(elapsed().rounded()))
        if let itemID { GuessStore.finish(itemID, actual: Double(real), context) }
        end()
        step = .result
    }

    private func cancel() {
        if let itemID { GuessStore.cancel(itemID, context) }
        end()
        flow.finish(L10n.tr("mini.long.cancelled"), asks: false)
    }

    private func end() {
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }

    // MARK: How it turned out

    private var result: some View {
        MiniScreen(title: L10n.f("mini.long.result", TimeRuler.text(real))) {
            VStack(spacing: Spacing.m) {
                TimeResult(guess: guess, real: real)
                NotAGradeNote(text: advice)
            }
        } footer: {
            Button(L10n.tr("common.done")) { env.closeMini() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.done")
            // Forgetting to stop the clock is part of the picture, so it can be put right.
            Button(L10n.tr("mini.long.fix")) {
                corrected = min(real, TimeRuler.longest)
                step = .fix
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.long.fix")
        }
        .onAppear { env.sound.play(.good) }
    }

    private var advice: String {
        if TimeRuler.isClose(Double(guess), Double(real)) { return L10n.tr("mini.long.advice.same") }
        return real > guess ? L10n.f("mini.long.advice.longer", TimeRuler.text(real))
            : L10n.tr("mini.long.advice.shorter")
    }

    private var fix: some View {
        MiniScreen(title: L10n.tr("mini.long.fix.title"), subtitle: L10n.tr("mini.long.fix.sub"), fixed: true) {
            dial($corrected)
        } footer: {
            stepper($corrected)
            Button(L10n.tr("mini.long.fix.save")) {
                real = corrected
                if let guessID, let guess = GuessStore.find(guessID, context) {
                    guess.actual = Double(real)
                    try? context.save()
                }
                step = .result
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.long.fix.save")
        }
    }
}

/// The guess, and the real time growing over it.
private struct TimeResult: View {
    let guess: Int
    let real: Int
    @State private var shown = 0.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    var body: some View {
        VStack(spacing: Spacing.s) {
            ClockDial(guess: guess, live: shown).frame(width: 230, height: 230)
                .accessibilityHidden(true)
            HStack(spacing: Spacing.m) {
                key(ClockDial.guessed, "mini.long.guessed")
                key(ClockDial.real, "mini.long.real")
            }
        }
        .onAppear {
            withAnimation(reduceMotion || sensoryMode ? nil : .easeInOut(duration: 1.4).delay(0.3)) { shown = Double(real) }
        }
    }

    private func key(_ colour: Color, _ text: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(colour).frame(width: 14, height: 14)
            Text(L10n.tr(text))
                .font(TextRole.nunito(.bold, 15, .subheadline))
                .foregroundStyle(Color.steady.textPrimary)
        }
    }
}

/// A clock face with the guess as a slice. The real time, when there is one, is a ring around it;
/// every further hour is one more, narrower lap.
struct ClockDial: View, Animatable {
    static let guessed = MiniPaint.hex(0x2AA7B8)
    static let real = MiniPaint.hex(0xFF7A59)

    var guess: Int
    /// Real minutes so far, or in the end.
    var live: Double?
    var hasHand = false

    var animatableData: Double {
        get { live ?? 0 }
        set { if live != nil { live = newValue } }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 340
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            Self.disc(context, 166, .white)
            for tick in 0..<12 {
                let angle = Double(tick) / 12 * 2 * .pi
                let isQuarter = tick % 3 == 0
                var mark = Path()
                mark.move(to: Self.point(angle, 148))
                mark.addLine(to: Self.point(angle, isQuarter ? 130 : 140))
                context.stroke(mark, with: .color(MiniPaint.ink.opacity(0.33)),
                               style: StrokeStyle(lineWidth: isQuarter ? 6 : 3, lineCap: .round))
            }
            if let live {
                Self.laps(context, live, Self.real, radius: 122)
                Self.disc(context, live > 60 ? 74 : 86, .white)
                Self.laps(context, Double(guess), Self.guessed, radius: live > 60 ? 68 : 78)
            } else {
                Self.laps(context, Double(guess), Self.guessed, radius: 122)
            }
            if hasHand {
                let tip = Self.point(Double(guess) / 60 * 2 * .pi, 122)
                var hand = Path()
                hand.move(to: .zero)
                hand.addLine(to: tip)
                context.stroke(hand, with: .color(MiniPaint.ink), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                context.fill(Path(ellipseIn: CGRect(x: tip.x - 17, y: tip.y - 17, width: 34, height: 34)), with: .color(MiniPaint.ink))
                context.fill(Path(ellipseIn: CGRect(x: tip.x - 6, y: tip.y - 6, width: 12, height: 12)), with: .color(.white))
            }
            Self.disc(context, 12, MiniPaint.ink)
        }
    }

    /// 0 is at the top, clockwise.
    private static func point(_ angle: Double, _ radius: Double) -> CGPoint {
        CGPoint(x: sin(angle) * radius, y: -cos(angle) * radius)
    }

    private static func disc(_ context: GraphicsContext, _ radius: CGFloat, _ colour: Color) {
        context.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius)), with: .color(colour))
    }

    private static func laps(_ context: GraphicsContext, _ minutes: Double, _ colour: Color, radius: CGFloat) {
        var left = minutes
        for lap in 0..<4 where left > 0 {
            let part = min(1, left / 60)
            var slice = Path()
            let r = radius - CGFloat(lap) * 13
            if part >= 1 {
                slice.addEllipse(in: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
            } else {
                slice.move(to: .zero)
                slice.addArc(center: .zero, radius: r, startAngle: .degrees(-90), endAngle: .degrees(-90 + part * 360), clockwise: false)
                slice.closeSubpath()
            }
            context.fill(slice, with: .color(colour.opacity([0.62, 0.8, 0.92, 1][lap])))
            left -= 60
        }
    }
}
