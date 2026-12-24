import SwiftUI

/// 20. Aż przestanie znaczyć. One word said aloud with every touch for half a minute, until it is only a sound.
/// Nobody argues whether it is true.
struct JustSoundView: View {
    private enum Step: Hashable {
        case pick
        case say(String)
    }

    nonisolated static let words = ["failure", "lazy", "weird", "toomuch"]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @State private var step = Step.pick
    @State private var own = ""
    @State private var verdict = WordGuard.Verdict.fine
    @FocusState private var focused: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .pick: pick
            case .say(let word): SayView(word: word)
            }
        }
        .onAppear { env.sound.prepare() }
    }

    private var pick: some View {
        MiniScreen(title: L10n.tr(verdict == .fine ? "mini.sound.title" : "mini.sound.refuse"),
                   subtitle: L10n.tr(line)) {
            VStack(spacing: Spacing.l) {
                MiniPaper(placeholder: L10n.tr("mini.sound.placeholder"), text: $own, lines: 1...1,
                          identifier: "mini.sound.text", focused: $focused)
                ChipLayout {
                    ForEach(Self.words, id: \.self) { word in
                        Button(L10n.tr("mini.sound.word.\(word)")) { start(L10n.tr("mini.sound.word.\(word)")) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.sound.word.\(word)")
                    }
                }
            }
        } footer: {
            Button(L10n.tr("mini.sound.this"), action: check)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(own.trimmed.isEmpty)
                .opacity(own.trimmed.isEmpty ? 0.5 : 1)
                .accessibilityIdentifier("mini.sound.this")
        }
        .onChange(of: own) { if !own.trimmed.isEmpty { verdict = .fine } }
    }

    private var line: String {
        switch verdict {
        case .fine: return "mini.sound.sub"
        case .danger: return "mini.sound.danger"
        case .leave: return "mini.sound.leave"
        }
    }

    private func check() {
        let found = WordGuard.check(own)
        guard found != .fine else { return start(String(own.trimmed.prefix(14))) }
        own = ""
        verdict = found
        if found == .danger {
            hideKeyboard()
            env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
        }
    }

    private func start(_ word: String) {
        focused = false
        step = .say(word.uppercased())
    }
}

private struct SayView: View {
    let word: String

    /// The feeling of the word fades within seconds, the belief in it takes 20 to 30.
    private static let seconds = 26.0
    private static let taps = 22

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.lowPower) private var lowPower
    @State private var count = 0
    @State private var active = 0.0
    @State private var echoes: [Echo] = []
    @State private var lastTap = Date.distantPast
    @State private var start = Date()

    struct Echo: Identifiable {
        let id: Int
        let at: Date
    }

    private var calm: Bool { reduceMotion || sensoryMode }
    private var progress: Double { min(1, active / Self.seconds, Double(count) / Double(Self.taps)) }

    var body: some View {
        MiniScreen(title: title, fixed: true) {
            Button(action: tap) {
                TimelineView(.animation(minimumInterval: Motion.liveFrame(lowPower: lowPower), paused: calm || paused || count == 0)) { timeline in
                    LooseWord(word: word, progress: progress, now: timeline.date, start: start, lastTap: lastTap,
                              echoes: calm ? [] : echoes, calm: calm)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 380)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(word)
            .accessibilityIdentifier("mini.sound.word")
        } footer: {
            Button(L10n.tr("mini.sound.worse")) { flow.rate(.worse) }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.sound.worse")
        }
        .task(id: paused || count == 0) {
            guard !paused, count > 0 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                active += 0.1 * env.launch.timeScale
                if progress >= 1 { return finish() }
            }
        }
    }

    private var title: String {
        switch count {
        case ..<6: return L10n.tr("mini.sound.say")
        case ..<14: return L10n.tr("mini.sound.faster")
        case ..<24: return L10n.tr("mini.sound.squeaky")
        default: return L10n.tr("mini.sound.silly")
        }
    }

    private func tap() {
        count += 1
        lastTap = Date()
        env.sound.play(.click)
        env.haptics.play(.tap)
        echoes = echoes.filter { lastTap.timeIntervalSince($0.at) < LooseWord.echoTime } + [Echo(id: count, at: lastTap)]
    }

    private func finish() {
        flow.finish(L10n.tr("mini.sound.end"), L10n.tr("mini.sound.end.sub"))
    }
}

/// The letters drift apart as `progress` goes from 0 to 1; every touch sends a pale copy flying.
private struct LooseWord: View {
    static let echoTime = 1.6

    let word: String
    let progress: Double
    let now: Date
    let start: Date
    let lastTap: Date
    let echoes: [SayView.Echo]
    let calm: Bool

    private static let paints = [MiniPaint.paper, MiniPaint.ink, MiniPaint.hex(0xFFE28A), MiniPaint.hex(0x7A2FC0)]

    static func noise(_ i: Int) -> Double {
        let x = sin(Double(i) * 127.1 + 11.7) * 43_758.5453
        return x - x.rounded(.down)
    }

    var body: some View {
        Canvas { context, size in
            let letters = Array(word)
            let font = Font.custom("Pally-Bold", fixedSize: min(84, size.width * 0.92 / max(1, CGFloat(letters.count) * 0.68)))
            let centre = CGPoint(x: size.width / 2, y: size.height / 2)
            let t = now.timeIntervalSince(start)

            for echo in echoes {
                let p = now.timeIntervalSince(echo.at) / Self.echoTime
                guard p >= 0, p < 1 else { continue }
                var copy = context
                copy.opacity = (1 - p) * 0.5
                copy.translateBy(x: centre.x + (Self.noise(echo.id) - 0.5) * 360 * p, y: centre.y + (Self.noise(echo.id + 50) - 0.5) * 360 * p)
                copy.rotate(by: .radians((Self.noise(echo.id + 90) - 0.5) * 2 * p))
                copy.scaleBy(x: 1 + p * 0.4, y: 1 + p * 0.4)
                copy.draw(Text(word).font(font).foregroundStyle(.white), at: .zero)
            }

            let widths = letters.map { context.resolve(Text(String($0)).font(font)).measure(in: size).width + 1 }
            var x = centre.x - widths.reduce(0, +) / 2
            // With reduced motion the letters only step a little aside.
            let drift = progress * progress * (calm ? 0.3 : 1)
            let kick = calm ? 0 : exp(-now.timeIntervalSince(lastTap) * 6)
            for (i, letter) in letters.enumerated() {
                let home = CGPoint(x: x + widths[i] / 2, y: centre.y)
                x += widths[i]
                let away = CGPoint(x: size.width * (0.12 + 0.76 * Self.noise(i + 3)), y: size.height * (0.12 + 0.76 * Self.noise(i + 13)))
                let sway = calm ? 0 : 8 * progress
                var place = context
                place.translateBy(x: home.x + (away.x - home.x) * drift + sin(t * 2 + Double(i)) * sway,
                                  y: home.y + (away.y - home.y) * drift + cos(t * 1.7 + Double(i) * 2) * sway - kick * 14)
                place.rotate(by: .radians((Self.noise(i + 31) - 0.5) * 5 * drift))
                place.scaleBy(x: 1 + kick * 0.12 + (Self.noise(i + 7) - 0.3) * drift, y: 1 + kick * 0.12 + (Self.noise(i + 17) - 0.3) * drift)
                let paint = progress > 0.6 ? Self.paints[i % Self.paints.count] : MiniPaint.ink
                place.draw(Text(String(letter)).font(font).foregroundStyle(paint), at: .zero)
            }
        }
        .privacySensitive()
    }
}

/// Just letters.
struct LoosenedLetters: View {
    var body: some View {
        ZStack {
            letter("A", 0x2B2416, -84, 18, -24)
            letter("Ó", 0xFFF9F1, -22, -40, 14)
            letter("K", 0x7A2FC0, 40, 34, 32)
            letter("E", 0xFFE28A, 92, -30, -12)
        }
        .frame(width: 260, height: 190)
    }

    private func letter(_ text: String, _ colour: UInt32, _ x: CGFloat, _ y: CGFloat, _ turn: Double) -> some View {
        Text(text)
            .font(.custom("Pally-Bold", fixedSize: 84))
            .foregroundStyle(MiniPaint.hex(colour))
            .rotationEffect(.degrees(turn))
            .offset(x: x, y: y)
    }
}
