import SwiftUI

/// 18. To ma sens. The phrases people silence themselves with are stickers: tear them off and "it makes sense"
/// is underneath. Then the feeling gets its "because". The feeling is accepted here, not the deed.
struct MakesSenseView: View {
    enum Feeling: String, CaseIterable {
        case anger, shame, sadness, fear, envy
        var word: String { L10n.tr("mini.sense.\(rawValue)") }
        /// Two reasons of its own and two that fit any feeling.
        var reasons: [String] {
            ["mini.sense.\(rawValue).because.1", "mini.sense.\(rawValue).because.2",
             "mini.sense.because.day", "mini.sense.because.pile"].map { L10n.tr($0) }
        }
    }

    private enum Step: Hashable {
        case tear, feel
        case why(Feeling)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var step = Step.tear
    @State private var torn: Set<Int> = []

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .tear: tear
            case .feel: feel
            case .why(let feeling): why(feeling)
            }
        }
        .onAppear { env.sound.prepare() }
        .task(id: torn.count) {
            guard torn.count == StickerBoard.count else { return }
            // Long enough to read what was underneath.
            try? await Task.sleep(for: .seconds(1.6 / env.launch.timeScale))
            if !Task.isCancelled { step = .feel }
        }
    }

    private var tear: some View {
        MiniScreen(title: L10n.tr("mini.sense.title"), subtitle: L10n.tr("mini.sense.sub"), fixed: true) {
            StickerBoard(torn: torn, calm: reduceMotion || sensoryMode) { index in
                env.sound.play(.rip)
                env.haptics.play(.tap)
                torn.insert(index)
            }
        } footer: {
            EmptyView()
        }
    }

    private var feel: some View {
        MiniScreen(title: L10n.tr("mini.sense.feel")) {
            ChipLayout(spacing: 10) {
                ForEach(Feeling.allCases, id: \.self) { feeling in
                    Button(feeling.word) {
                        env.haptics.play(.tap)
                        step = .why(feeling)
                    }
                    .buttonStyle(ChipStyle())
                    .accessibilityIdentifier("mini.sense.\(feeling.rawValue)")
                }
            }
        } footer: {
            Button(L10n.tr("mini.sense.unknown")) {
                flow.suggestion = .exactWord
                flow.finish(L10n.tr("mini.sense.unknown.end"), L10n.tr("mini.sense.unknown.end.sub"), asks: false)
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.sense.unknown")
        }
    }

    private func why(_ feeling: Feeling) -> some View {
        MiniScreen(title: L10n.f("mini.sense.why", feeling.word), subtitle: L10n.tr("mini.sense.why.sub")) {
            VStack(spacing: Spacing.s) {
                ForEach(feeling.reasons, id: \.self) { reason in
                    Button(reason) {
                        flow.finish(L10n.f("mini.sense.end", feeling.word, reason), L10n.tr("mini.sense.end.sub"))
                    }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.sense.reason")
                }
            }
        } footer: {
            Button(L10n.tr("mini.sense.otherFeeling")) { step = .feel }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.sense.back")
        }
    }
}

/// Four stickers over "it makes sense". Pull one, or just tap it.
struct StickerBoard: View {
    nonisolated static let count = 4

    var torn: Set<Int> = []
    var calm = false
    var onTear: (Int) -> Void = { _ in }

    @Environment(\.miniObjectHeight) private var height
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var pulls: [Int: CGSize] = [:]
    @State private var thrown: [Int: CGSize] = [:]

    private static let tilts = [-6.0, 4, -3, 6]
    private static let shifts: [CGFloat] = [-24, 26, -14, 20]
    /// White on each of them reads at 4.5:1 or more.
    private static let paints = [MiniPaint.hex(0xC4412C), MiniPaint.hex(0x2F63D6), MiniPaint.hex(0x0C7A6C), MiniPaint.hex(0x9A45C9)]
    private static let far: CGFloat = 54

    var body: some View {
        ZStack {
            Text(L10n.tr("mini.sense.under"))
                .font(TextRole.pally(.bold, 44, .largeTitle))
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .accessibilityHidden(torn.count < Self.count)
                .accessibilityIdentifier("mini.sense.under")
            VStack(spacing: typeSize.isAccessibilitySize ? Spacing.s : 0) {
                ForEach(0..<Self.count, id: \.self) { sticker($0) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: min(400, height))
    }

    private func sticker(_ index: Int) -> some View {
        let gone = torn.contains(index)
        let pull = thrown[index] ?? pulls[index] ?? .zero
        return Text(L10n.tr("mini.sense.sticker.\(index + 1)").tidyLines)
            .font(TextRole.pally(.bold, 24, .title2))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.sm)
            .frame(minHeight: 84)
            .background(Self.paints[index], in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.9), lineWidth: 4)
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.16), radius: pull == .zero ? 6 : 16, y: pull == .zero ? 3 : 12)
            // It bends while it is pulled, like paper that still holds on one side.
            .rotation3DEffect(.degrees(calm ? 0 : min(34, Double(hypot(pull.width, pull.height)) / 3)), axis: (x: 1, y: 0, z: 0))
            .rotationEffect(.degrees(Self.tilts[index] + (calm ? 0 : Double(pull.width) / 9)))
            .offset(x: Self.shifts[index] + pull.width, y: pull.height)
            .opacity(gone ? 0 : 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { value in
                        guard !gone else { return }
                        // The glue holds it back a little.
                        pulls[index] = CGSize(width: value.translation.width * 0.6, height: value.translation.height * 0.6)
                    }
                    .onEnded { value in
                        guard !gone else { return }
                        if hypot(value.translation.width, value.translation.height) > Self.far {
                            tear(index, value.translation)
                        } else {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { pulls[index] = nil }
                        }
                    }
            )
            .onTapGesture { if !gone { tear(index, CGSize(width: 60, height: -20)) } }
            .allowsHitTesting(!gone)
            .zIndex(pull == .zero ? 0 : 1)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(L10n.tr("mini.sense.sticker.hint"))
            .accessibilityAction { if !gone { tear(index, CGSize(width: 60, height: -20)) } }
            .accessibilityHidden(gone)
            .accessibilityIdentifier("mini.sense.sticker.\(index + 1)")
    }

    private func tear(_ index: Int, _ pull: CGSize) {
        withAnimation(calm ? .easeOut(duration: 0.2) : .easeIn(duration: 0.5)) {
            if !calm { thrown[index] = CGSize(width: pull.width * 3.2, height: pull.height * 3 + 260) }
            onTear(index)
        }
    }
}

/// What was under the stickers, with the last of them still falling.
struct MakesSenseKeepsake: View {
    var body: some View {
        Text(L10n.tr("mini.sense.under"))
            .font(TextRole.pally(.bold, 34, .largeTitle))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundStyle(Color.steady.textPrimary)
            .padding(.horizontal, Spacing.l)
            .frame(width: 270, height: 130)
            .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(MiniPaint.hex(0xC4412C))
                    .frame(width: 54, height: 32)
                    .rotationEffect(.degrees(24))
                    .offset(x: 16, y: -14)
            }
            .rotationEffect(.degrees(-3))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
    }
}
