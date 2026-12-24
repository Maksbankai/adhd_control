import SwiftUI

/// 3. Mruczenie. Humming is only possible while breathing out, so the breath gets longer without counting or
/// watching it. Hold the string and hum along with the phone; five times is enough.
struct HummingView: View {
    static let times = 5
    /// Shorter than this is a slip of the finger.
    static let shortest: TimeInterval = 1
    /// Nobody needs to go on longer; the string lets go by itself.
    static let longest: TimeInterval = 25

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.lowPower) private var lowPower
    @AppStorage("mini.hum.sound") private var soundOn = true
    @AppStorage("mini.hum.vibration") private var vibrationOn = true

    @GestureState private var touching = false
    @State private var since: Date?
    @State private var releasedAt = Date.distantPast
    /// How far the string swung when it was let go.
    @State private var releasedLevel = 0.0
    /// Lengths of the hums so far: each leaves a trace on the string.
    @State private var hums: [TimeInterval] = []
    @State private var tooShort = false
    @State private var dizzy = false

    private var calm: Bool { reduceMotion || sensoryMode }
    private var isOn: Bool { since != nil }

    var body: some View {
        MiniSteps(step: dizzy) { dizzy in
            if dizzy { stop } else { string }
        }
        .onAppear { if soundOn { env.sound.prepare() } }
        .onDisappear { silence() }
        .onChange(of: paused) { _, paused in if paused { cancel() } }
        .keepsScreenAwake(!paused)
    }

    // MARK: String

    private var string: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            VStack(spacing: Spacing.m) {
                wave
                HStack(spacing: Spacing.m) {
                    MiniToggle.sound($soundOn, identifier: "mini.hum.sound")
                    // The same thing without holding.
                    Button { isOn ? release() : press() } label: {
                        roundIcon(isOn ? "pause-linear" : "play-linear", size: 22)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(L10n.tr(isOn ? "mini.hum.stop" : "mini.hum.start"))
                    .accessibilityIdentifier("mini.hum.button")
                    if env.haptics.enabled {
                        MiniToggle.vibration($vibrationOn, identifier: "mini.hum.vibration")
                    }
                }
            }
            .onChange(of: soundOn) { _, on in if isOn { env.sound.hum(on) } }
            .onChange(of: vibrationOn) { _, on in
                guard isOn else { return }
                if on { env.haptics.play(.hum) } else { env.haptics.stop() }
            }
        } footer: {
            Button(L10n.tr("mini.enoughHere")) { finish() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.hum.enough")
            Button(L10n.tr("mini.hum.dizzy")) {
                cancel()
                dizzy = true
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.hum.dizzy")
        }
        .task(id: since) {
            guard since != nil else { return }
            try? await Task.sleep(for: .seconds(Self.longest))
            if !Task.isCancelled { release() }
        }
    }

    private var wave: some View {
        TimelineView(.animation(minimumInterval: Motion.liveFrame(lowPower: lowPower), paused: calm || resting)) { timeline in
            HumString(level: level(at: timeline.date), time: timeline.date.timeIntervalSinceReferenceDate,
                      traces: hums.map { min(0.95, 0.25 + $0 / 12) }, still: calm)
        }
        .frame(height: min(280, height - 60))
        .contentShape(Rectangle())
        // Resets by itself when the system cuts the touch off, so the phone never keeps humming alone.
        .gesture(DragGesture(minimumDistance: 0).updating($touching) { _, touching, _ in touching = true })
        .onChange(of: touching) { _, touching in if touching { press() } else { release() } }
        .accessibilityElement()
        .accessibilityLabel(L10n.tr("mini.hum.string"))
        .accessibilityValue(L10n.f("mini.hum.count", String(hums.count), String(Self.times)))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { isOn ? release() : press() }
        .accessibilityIdentifier("mini.hum.string")
    }

    /// Nothing moves any more: the drawing may sleep.
    private var resting: Bool { !isOn && releasedAt == .distantPast }

    private func level(at date: Date) -> Double {
        if let since { return 1 - exp(-date.timeIntervalSince(since) * 3.5) }
        return releasedLevel * exp(-date.timeIntervalSince(releasedAt) * 2.2)
    }

    // MARK: Humming

    private func press() {
        guard !isOn, hums.count < Self.times else { return }
        tooShort = false
        since = Date()
        if soundOn { env.sound.hum(true) }
        if vibrationOn { env.haptics.play(.hum) }
    }

    private func release() {
        guard let since else { return }
        let length = Date().timeIntervalSince(since)
        releasedLevel = level(at: Date())
        releasedAt = Date()
        self.since = nil
        silence()
        guard length >= Self.shortest else {
            tooShort = true
            settle()
            return
        }
        withAnimation(calm ? nil : .easeOut(duration: 0.6)) { hums.append(length) }
        settle()
        if hums.count == Self.times {
            Task {
                try? await Task.sleep(for: .milliseconds(1200))
                finish()
            }
        }
    }

    /// Lets the drawing sleep once the string is still.
    private func settle() {
        let mark = releasedAt
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            if releasedAt == mark, !isOn { releasedAt = .distantPast }
        }
    }

    private func cancel() {
        since = nil
        silence()
    }

    private func silence() {
        env.sound.hum(false)
        env.haptics.stop()
    }

    private func finish() {
        guard flow.current == .humming, !dizzy else { return }
        cancel()
        if hums.count >= Self.times {
            flow.finish(L10n.tr("mini.hum.end"), L10n.tr("mini.hum.end.sub"))
        } else {
            flow.finish(L10n.tr("mini.hum.early"), L10n.tr("mini.hum.end.sub"))
        }
    }

    private var title: String {
        if isOn { return L10n.tr("mini.hum.on") }
        if tooShort { return L10n.tr("mini.hum.short") }
        switch hums.count {
        case 0: return L10n.tr("mini.hum.title")
        case 1: return L10n.tr("mini.hum.breath")
        case Self.times - 1: return L10n.tr("mini.hum.last")
        case Self.times...: return L10n.tr("mini.hum.end")
        default: return L10n.tr("mini.hum.again")
        }
    }

    private var subtitle: String { L10n.tr("mini.hum.sub") }

    // MARK: Dizzy

    private var stop: some View {
        MiniScreen(title: L10n.tr("mini.hum.stop.title"), subtitle: L10n.tr("mini.hum.stop.sub")) {
            HumString(level: 0, time: 0, traces: [], still: true)
                .frame(height: 120)
                .accessibilityHidden(true)
        } footer: {
            Button(L10n.tr("mini.hum.fine")) {
                flow.finish(L10n.tr("mini.hum.rest"), L10n.tr("mini.hum.rest.sub"), asks: false)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.hum.fine")
            Button(L10n.tr("mini.hum.noBreath")) { flow.play(.quietRoom) }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.hum.noBreath")
        }
    }
}

/// A string between two pegs. `level` is how far it swings; the traces of earlier hums stay behind it.
struct HumString: View {
    let level: Double
    let time: TimeInterval
    let traces: [Double]
    /// No motion: a hum shows as a thicker, brighter string.
    let still: Bool

    var body: some View {
        Canvas { context, size in
            let middle = size.height / 2, from: CGFloat = 14, length = size.width - 28
            let reach = min(size.height * 0.4, 96)

            func curve(_ amount: Double, _ clock: Double, _ shift: Double) -> Path {
                var path = Path()
                for step in 0...64 {
                    let u = Double(step) / 64
                    let y = sin(u * .pi) * 0.78 * sin(clock * 21 + shift) + sin(u * .pi * 3) * 0.22 * sin(clock * 37 + shift * 2)
                    let point = CGPoint(x: from + length * u, y: middle + reach * amount * y)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                return path
            }

            func draw(_ path: Path, _ colour: Color, _ width: CGFloat) {
                context.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }

            for (i, trace) in traces.enumerated() {
                // A frozen swing, wider for a longer hum.
                draw(curve(trace, 0.075, Double(i) * 1.3), MiniPaint.stringTrail.opacity(0.2 + 0.07 * Double(i)), 5)
            }
            if still {
                draw(curve(0, 0, 0), MiniPaint.string, 8 + 14 * level)
            } else {
                draw(curve(-level, time, 0), MiniPaint.string.opacity(0.28), 5)
                draw(curve(level * 0.4, time, 0), MiniPaint.string.opacity(0.42), 5)
                draw(curve(level, time, 0), MiniPaint.string, 9)
            }
            for x in [from, from + length] {
                context.fill(Path(ellipseIn: CGRect(x: x - 11, y: middle - 11, width: 22, height: 22)), with: .color(MiniPaint.leafDark))
            }
        }
    }
}
