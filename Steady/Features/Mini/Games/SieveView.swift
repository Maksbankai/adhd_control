import SwiftUI

/// 34. Sitko. Somebody's criticism goes into a sieve. What it says about the person falls through as dust;
/// what it says about the thing stays and can be used.
struct SieveView: View {
    private enum Step: Hashable { case write, notCriticism, sieve }

    nonisolated static let answers = ["fix", "ask", "tomorrow", "know"]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @State private var step = Step.write
    @State private var words = ""
    @FocusState private var focused: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .write: write
            case .notCriticism: notCriticism
            case .sieve: ShakingSieve(pieces: CriticismSieve.split(words))
            }
        }
        .onChange(of: words.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
        .onAppear { env.sound.prepare() }
    }

    private var write: some View {
        let ready = !CriticismSieve.split(words).isEmpty
        return MiniScreen(title: L10n.tr("mini.sieve.title"), subtitle: L10n.tr("mini.sieve.title.sub")) {
            VStack(spacing: Spacing.sm) {
                MiniPaper(placeholder: L10n.tr("mini.sieve.placeholder"), text: $words, lines: 3...6,
                          identifier: "mini.sieve.text", focused: $focused)
                if words.isEmpty {
                    Button(L10n.tr("mini.sieve.sample")) { words = L10n.tr("mini.sieve.sample.text") }
                        .buttonStyle(ChipStyle())
                        .accessibilityIdentifier("mini.sieve.sample")
                }
            }
        } footer: {
            Button(L10n.tr("mini.sieve.pour")) {
                focused = false
                if WordGuard.check(words) == .danger {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                } else {
                    step = .sieve
                }
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(!ready)
            .opacity(ready ? 1 : 0.5)
            .accessibilityIdentifier("mini.sieve.pour")
            Button(L10n.tr("mini.sieve.notCriticism")) {
                focused = false
                step = .notCriticism
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.sieve.notCriticism")
        }
        .onChange(of: words) { _, value in
            if value.count > CriticismSieve.longest { words = String(value.prefix(CriticismSieve.longest)) }
        }
    }

    /// Nobody has to look for something useful in contempt.
    private var notCriticism: some View {
        MiniScreen(title: L10n.tr("mini.sieve.abuse"), subtitle: L10n.tr("mini.sieve.abuse.sub")) {
            SieveKeepsake(grains: 0)
        } footer: {
            Button(L10n.tr("mini.talk")) { flow.help = .harm }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.sieve.talk")
            Button(L10n.tr("common.done")) {
                flow.draftAtRisk = false
                env.closeMini()
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.done")
        }
    }
}

private struct ShakingSieve: View {
    @State var pieces: [CriticismSieve.Piece]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Namespace private var space

    @State private var isSifted = false
    @State private var choosing = false
    /// How far the sieve is to the side, how much it has been shaken, and where the finger was.
    @State private var sway: CGFloat = 0
    @State private var shaken: CGFloat = 0
    @State private var finger: CGFloat?
    @State private var lastWay: CGFloat = 0
    @State private var shakingAlone = false

    private static let enough: CGFloat = 520
    private var calm: Bool { reduceMotion || sensoryMode }
    private var grains: [CriticismSieve.Piece] { pieces.filter { !$0.isDust } }
    private var dust: [CriticismSieve.Piece] { pieces.filter(\.isDust) }

    var body: some View {
        MiniScreen(title: L10n.tr(title), subtitle: L10n.tr(title + ".sub"), fixed: true,
                   longest: (L10n.tr("mini.sieve.one"), L10n.tr("mini.sieve.one.sub"))) {
            if typeSize.isAccessibilitySize {
                bigText
            } else {
                MiniBoard(size: CGSize(width: 360, height: 400), reserve: choosing ? 70 : 0) { board }
            }
        } footer: {
            footer
        }
    }

    private var title: String {
        if !isSifted { return "mini.sieve.shake" }
        if choosing { return "mini.sieve.use" }
        return grains.isEmpty ? "mini.sieve.none" : grains.count == 1 ? "mini.sieve.one" : "mini.sieve.many"
    }

    @ViewBuilder private var footer: some View {
        if !isSifted {
            Button(L10n.tr("mini.sieve.shakeIt")) { shakeAlone() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(shakingAlone)
                .accessibilityIdentifier("mini.sieve.shake")
        } else if grains.isEmpty {
            Button(L10n.tr("mini.sieve.fine")) {
                flow.finish(L10n.tr("mini.sieve.end.none"), L10n.tr("mini.sieve.end.none.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.sieve.fine")
        } else if choosing {
            ChipLayout {
                ForEach(SieveView.answers, id: \.self) { answer in
                    Button(L10n.tr("mini.sieve.answer.\(answer)")) {
                        flow.finish(L10n.tr("mini.sieve.end"), L10n.tr("mini.sieve.end.sub"))
                    }
                    .buttonStyle(ChipStyle())
                    .accessibilityIdentifier("mini.sieve.answer.\(answer)")
                }
            }
        } else {
            Button(L10n.tr("mini.sieve.next")) { choosing = true }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.sieve.next")
        }
    }

    // MARK: Sieve

    @ViewBuilder private var board: some View {
        dustView
            .frame(width: 330)
            .frame(width: 360, height: 92, alignment: .top)
            .offset(y: 306)
        ZStack(alignment: .topLeading) {
            SieveDrawing()
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(MiniBoardSpace.name))
                    .onChanged { shake(to: $0.location.x) }
                    .onEnded { _ in
                        finger = nil
                        withAnimation(calm ? nil : .spring(response: 0.3, dampingFraction: 0.5)) { sway = 0 }
                    })
                .allowsHitTesting(!isSifted)
            ChipLayout(spacing: 6) {
                ForEach(isSifted ? grains : pieces) { piece in chip(piece, isGrain: isSifted) }
            }
            .frame(width: 272)
            .frame(width: 360, height: 150)
            .offset(y: 92)
            .allowsHitTesting(isSifted)
        }
        .rotationEffect(.degrees(Double(sway) / 9))
        .offset(x: sway)
    }

    private var dustView: some View {
        ChipLayout(spacing: 4) {
            ForEach(isSifted ? dust : []) { piece in chip(piece, isGrain: false) }
        }
    }

    /// Very large text: the same pieces, one under another.
    private var bigText: some View {
        VStack(spacing: Spacing.s) {
            ForEach(isSifted ? grains + dust : pieces) { piece in
                Button(isSifted && !piece.isDust ? piece.grain : piece.words) { turn(piece) }
                    .buttonStyle(MiniRowStyle())
                    .strikethrough(isSifted && piece.isDust)
                    .disabled(!isSifted)
                    .accessibilityValue(isSifted ? L10n.tr(piece.isDust ? "mini.sieve.dust" : "mini.sieve.grain") : "")
                    .accessibilityIdentifier("mini.sieve.piece.\(piece.id)")
            }
        }
    }

    private func chip(_ piece: CriticismSieve.Piece, isGrain: Bool) -> some View {
        let fallen = isSifted && !isGrain
        return Button { turn(piece) } label: {
            Text(isGrain ? piece.grain : piece.words)
                .font(.custom("Nunito-Bold", fixedSize: fallen ? 15 : 16))
                .strikethrough(fallen, color: MiniPaint.ink.opacity(0.4))
                .foregroundStyle(MiniPaint.ink.opacity(fallen ? 0.8 : 1))
                .multilineTextAlignment(.center)
                .padding(.horizontal, fallen ? 6 : 13)
                .padding(.vertical, fallen ? 4 : 9)
                .frame(minHeight: fallen ? 34 : 42)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(isGrain ? MiniPaint.hex(0xFFD65C) : .white.opacity(fallen ? 0 : 1))
                        .shadow(color: .black.opacity(fallen ? 0 : 0.12), radius: 3, y: 2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .privacySensitive()
        .matchedGeometryEffect(id: piece.id, in: space, isSource: true)
        .disabled(!isSifted)
        .accessibilityValue(isSifted ? L10n.tr(piece.isDust ? "mini.sieve.dust" : "mini.sieve.grain") : "")
        .accessibilityHint(isSifted ? L10n.tr("mini.sieve.turn") : "")
        .accessibilityIdentifier("mini.sieve.piece.\(piece.id)")
    }

    // MARK: Shaking

    private func shake(to x: CGFloat) {
        guard !isSifted, !shakingAlone else { return }
        defer { finger = x }
        guard let finger else { return }
        let step = x - finger
        if step * lastWay < 0 {
            env.haptics.play(.tap)
            env.sound.play(.click)
        }
        if step != 0 { lastWay = step }
        withAnimation(calm ? nil : .interactiveSpring(response: 0.12, dampingFraction: 0.8)) {
            sway = min(34, max(-34, sway + step * 0.8))
        }
        shaken += abs(step)
        if shaken > Self.enough { sift() }
    }

    private func shakeAlone() {
        guard !shakingAlone, !isSifted else { return }
        shakingAlone = true
        Task {
            if !calm {
                for swing in 0..<8 {
                    withAnimation(.easeInOut(duration: 0.11)) { sway = swing.isMultiple(of: 2) ? 26 : -26 }
                    env.haptics.play(.tap)
                    try? await Task.sleep(for: .milliseconds(110))
                }
            }
            sift()
        }
    }

    private func sift() {
        guard !isSifted else { return }
        env.sound.play(.rip)
        withAnimation(calm ? .easeInOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.78)) {
            sway = 0
            isSifted = true
        }
    }

    /// The first guess can be wrong: a piece goes to the other side.
    private func turn(_ piece: CriticismSieve.Piece) {
        guard isSifted, let index = pieces.firstIndex(where: { $0.id == piece.id }) else { return }
        env.haptics.play(.tap)
        withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.75)) {
            pieces[index].isDust.toggle()
            if grains.isEmpty { choosing = false }
        }
    }
}

struct SieveDrawing: View {
    var body: some View {
        Canvas { context, _ in
            context.fill(Path(ellipseIn: CGRect(x: 68, y: 349, width: 224, height: 26)), with: .color(MiniPaint.ink.opacity(0.07)))
            context.fill(Path(svg: "M28 168Q30 262 180 268Q330 262 332 168Z"), with: .color(MiniPaint.hex(0xB9793F)))
            context.fill(Path(svg: "M28 168Q30 238 180 244Q330 238 332 168Z"), with: .color(MiniPaint.hex(0xD39A5C)))
            context.fill(Path(ellipseIn: CGRect(x: 28, y: 102, width: 304, height: 132)), with: .color(MiniPaint.hex(0xD39A5C)))
            let net = Path(ellipseIn: CGRect(x: 42, y: 112, width: 276, height: 112))
            context.fill(net, with: .color(MiniPaint.hex(0xF6EFDD)))
            var inside = context
            inside.clip(to: net)
            var wires = Path()
            for x in stride(from: 42.0, through: 318, by: 12) {
                wires.move(to: CGPoint(x: x, y: 106))
                wires.addLine(to: CGPoint(x: x, y: 230))
            }
            for y in stride(from: 112.0, through: 224, by: 11) {
                wires.move(to: CGPoint(x: 36, y: y))
                wires.addLine(to: CGPoint(x: 324, y: y))
            }
            inside.stroke(wires, with: .color(MiniPaint.hex(0xCDBB93)), lineWidth: 1.6)
        }
        .frame(width: 360, height: 400)
    }
}

/// The sieve with its grain.
struct SieveKeepsake: View {
    var grains = 1

    var body: some View {
        ZStack {
            SieveDrawing()
            if grains > 0 {
                Ellipse().fill(MiniPaint.hex(0xFFC93C))
                    .overlay(alignment: .topLeading) {
                        Ellipse().fill(.white.opacity(0.6)).frame(width: 14, height: 8).offset(x: 12, y: 9)
                    }
                    .frame(width: 58, height: 42)
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 4)
                    .offset(y: -36)
            }
        }
        .frame(width: 360, height: 200)
        .scaleEffect(0.78)
        .frame(width: 282, height: 190)
    }
}
