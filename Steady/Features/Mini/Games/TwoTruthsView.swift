import SwiftUI

/// 12. Dwie prawdy. "But" wipes out the first half, "and" keeps both. Tap the word, then hold the two truths
/// together until there is a third colour.
struct TwoTruthsView: View {
    struct Pair: Hashable {
        var first: String
        var second: String
    }

    private enum Step: Hashable {
        case choose, own
        case join(Pair)
    }

    nonisolated static let pairs = 4

    @Environment(MiniFlow.self) private var flow
    @State private var step = Step.choose
    @State private var first = ""
    @State private var second = ""
    @FocusState private var onFirst: Bool
    @FocusState private var onSecond: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .choose: choose
            case .own: own
            case .join(let pair): JoinView(pair: pair)
            }
        }
        .onChange(of: first.trimmed.isEmpty && second.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
    }

    private var choose: some View {
        MiniScreen(title: L10n.tr("mini.truths.title")) {
            VStack(spacing: Spacing.s) {
                ForEach(1...Self.pairs, id: \.self) { number in
                    let pair = Pair(first: L10n.tr("mini.truths.\(number).a"), second: L10n.tr("mini.truths.\(number).b"))
                    Button(L10n.f("mini.truths.but", pair.first, pair.second)) { step = .join(pair) }
                        .buttonStyle(MiniRowStyle())
                        .accessibilityIdentifier("mini.truths.\(number)")
                }
            }
        } footer: {
            Button(L10n.tr("mini.truths.own")) { step = .own }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.truths.own")
            HarmLink()
        }
    }

    private var own: some View {
        let ready = !first.trimmed.isEmpty && !second.trimmed.isEmpty
        return MiniScreen(title: L10n.tr("mini.truths.own.title")) {
            VStack(spacing: Spacing.s) {
                MiniPaper(placeholder: L10n.tr("mini.truths.own.a"), text: $first, lines: 1...3,
                          identifier: "mini.truths.own.a", focused: $onFirst)
                MiniPaper(placeholder: L10n.tr("mini.truths.own.b"), text: $second, lines: 1...3,
                          identifier: "mini.truths.own.b", focused: $onSecond)
            }
        } footer: {
            Button(L10n.tr("common.next")) {
                onFirst = false
                onSecond = false
                step = .join(Pair(first: String(first.trimmed.prefix(60)), second: String(second.trimmed.prefix(60))))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(!ready)
            .opacity(ready ? 1 : 0.5)
            .accessibilityIdentifier("mini.truths.next")
            HarmLink()
        }
    }
}

private struct JoinView: View {
    let pair: TwoTruthsView.Pair

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @GestureState private var touching = false
    @State private var isAnd = false
    @State private var isHeld = false
    @State private var together = 0.0
    @State private var done = false

    private static let seconds = 3.0
    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniScreen(title: title, subtitle: isAnd ? L10n.tr("mini.truths.hold.sub") : nil, fixed: true) {
            TruthCircles(pair: pair, isAnd: isAnd, together: together)
                .contentShape(Rectangle())
                // One finger or two, anywhere on the circles.
                .gesture(DragGesture(minimumDistance: 0).updating($touching) { _, touching, _ in touching = true })
                .onChange(of: touching) { _, touching in
                    if touching, !isAnd { change() } else if isAnd { hold(touching) }
                }
                .accessibilityElement()
                .accessibilityLabel(L10n.f(isAnd ? "mini.truths.and" : "mini.truths.but", pair.first, pair.second))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { if isAnd { join() } else { change() } }
                .accessibilityIdentifier("mini.truths.circles")
        } footer: {
            Button(L10n.tr(isAnd ? "mini.truths.join" : "mini.truths.change")) { if isAnd { join() } else { change() } }
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .accessibilityIdentifier("mini.truths.join")
            HarmLink()
        }
        .onChange(of: paused) { _, paused in if paused { hold(false) } }
        .task(id: isHeld) {
            guard isHeld else { return }
            try? await Task.sleep(for: .seconds(Self.seconds))
            if !Task.isCancelled { finish() }
        }
    }

    private var title: String {
        if !isAnd { return L10n.tr("mini.truths.tap") }
        return L10n.tr(isHeld || done ? "mini.truths.both" : "mini.truths.hold")
    }

    private func change() {
        env.haptics.play(.tap)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { isAnd = true }
    }

    private func hold(_ on: Bool) {
        guard !done, on != isHeld else { return }
        isHeld = on
        if on {
            env.haptics.play(.tap)
            withAnimation(calm ? nil : .easeInOut(duration: Self.seconds)) { together = 1 }
        } else {
            withAnimation(calm ? nil : .spring(response: 0.6, dampingFraction: 0.8)) { together = 0 }
        }
    }

    /// The same without holding.
    private func join() {
        guard !done else { return }
        withAnimation(calm ? nil : .easeInOut(duration: 1.4)) { together = 1 }
        Task {
            try? await Task.sleep(for: .seconds(calm ? 0.6 : 1.5))
            finish()
        }
    }

    private func finish() {
        guard !done, flow.current == .twoTruths else { return }
        done = true
        together = 1
        env.haptics.play(.beat)
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            flow.finish(L10n.f("mini.truths.and", pair.first, pair.second) + ".", L10n.tr("mini.truths.end.sub"))
        }
    }
}

/// Two circles that slide over each other. `together` 0–1.
struct TruthCircles: View {
    var pair: TwoTruthsView.Pair?
    var isAnd = true
    var together = 0.0

    @Environment(\.miniObjectHeight) private var height

    var body: some View {
        let size = min(210, height * 0.52)
        let shift = size * (0.44 - 0.2 * together)
        ZStack {
            ZStack {
                circle(0, size).offset(y: -shift)
                circle(1, size).offset(y: shift)
            }
            .compositingGroup()
            if let pair {
                words(pair.first, size).offset(y: -shift - size * 0.14)
                words(pair.second, size).offset(y: shift + size * 0.14)
                Text(L10n.tr(isAnd ? "mini.truths.word.and" : "mini.truths.word.but"))
                    .font(.custom("Pally-Bold", fixedSize: 24))
                    .foregroundStyle(.white)
                    .id(isAnd)
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
                    .frame(width: 66, height: 66)
                    .background(MiniPaint.ink, in: Circle())
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: size * 1.9)
    }

    /// Multiplying the paints gives the third colour where both are.
    private func circle(_ index: Int, _ size: CGFloat) -> some View {
        Circle()
            .fill(MiniPaint.truths[index])
            .frame(width: size, height: size)
            .blendMode(.multiply)
    }

    private func words(_ text: String, _ size: CGFloat) -> some View {
        Text(text)
            .font(TextRole.pally(.bold, 20, .title3))
            .foregroundStyle(MiniPaint.ink)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.5)
            .privacySensitive()
            .frame(width: size * 0.74, height: size * 0.42)
    }
}
