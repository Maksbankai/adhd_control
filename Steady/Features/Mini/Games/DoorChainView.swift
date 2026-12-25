import SwiftUI

/// 37. Łańcuszek. "Yes" on the tongue, "no" inside. Between wide open and slammed shut there is a chain:
/// three widths of the gap, and words for each.
struct DoorChainView: View {
    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var request = "own"
    @State private var asked: String?
    @State private var place = DoorChain.notToday
    @State private var gap = DoorChain.notToday.gap
    @State private var startGap: CGFloat?

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: asked == nil) { isAsking in
            if isAsking { ask } else { door }
        }
        .onAppear { env.sound.prepare() }
    }

    private var ask: some View {
        let ready = DoorChain.requests.map { L10n.tr("mini.chain.\($0)") }
        return MiniScreen(title: L10n.tr("mini.chain.title")) {
            ChipsOrOwn(options: ready, placeholder: L10n.tr("mini.chain.own"), identifier: "mini.chain", limit: 34) { words in
                request = ready.firstIndex(of: words).map { DoorChain.requests[$0] } ?? "own"
                asked = words
            }
        } footer: {
            // Refusing somebody dangerous is not a matter of the right words.
            Button(L10n.tr("mini.chain.afraid")) {
                hideKeyboard()
                flow.help = .harm
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.chain.afraid")
        }
    }

    private var door: some View {
        MiniScreen(title: (asked ?? "").capitalizedFirst + "?", subtitle: L10n.tr("mini.chain.door.sub"), fixed: true) {
            MiniBoard(size: ChainDoor.size, reserve: 90) {
                ChainDoor(gap: gap)
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged(follow).onEnded { _ in
                        startGap = nil
                        withAnimation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { gap = place.gap }
                    })
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.tr("mini.chain.picture"))
            .accessibilityValue(L10n.tr("mini.chain.place.\(place.rawValue)"))
            .accessibilityAdjustableAction { way in
                if let next = DoorChain(rawValue: place.rawValue + (way == .increment ? 1 : -1)) { set(next) }
            }
            .accessibilityIdentifier("mini.chain.door")
        } footer: {
            Text(place.phrase(request))
                .font(TextRole.nunito(.bold, 19, .body))
                .foregroundStyle(MiniPaint.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 52)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.white, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .accessibilityIdentifier("mini.chain.phrase")
            ChipLayout {
                ForEach(DoorChain.allCases, id: \.self) { option in
                    Button(L10n.tr("mini.chain.place.\(option.rawValue)")) { set(option) }
                        .buttonStyle(ChipStyle(isOn: option == place))
                        .accessibilityAddTraits(option == place ? .isSelected : [])
                        .accessibilityIdentifier("mini.chain.place.\(option.rawValue)")
                }
            }
            Button(L10n.tr("mini.copy")) {
                MiniClipboard.copy(place.phrase(request))
                flow.finish(L10n.tr("mini.chain.end"), L10n.tr("mini.chain.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.chain.copy")
        }
    }

    private func follow(_ drag: DragGesture.Value) {
        let start = startGap ?? gap
        startGap = start
        withAnimation(calm ? nil : .interactiveSpring(response: 0.2, dampingFraction: 0.85)) {
            gap = DoorChain.held(start + drag.translation.width * 0.8)
        }
        let near = DoorChain.nearest(gap)
        if near != place { settle(near) }
    }

    private func set(_ option: DoorChain) {
        settle(option)
        withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.62)) { gap = option.gap }
    }

    private func settle(_ option: DoorChain) {
        guard option != place else { return }
        place = option
        env.haptics.play(option == .some ? .tap : .beat)
        env.sound.play(option == .some ? .click : .thump)
    }
}

/// A door on its hinges at the right, held by a chain, and somebody waiting behind it.
struct ChainDoor: View, Animatable {
    static let size = CGSize(width: 360, height: 410)
    var gap: CGFloat

    var animatableData: CGFloat {
        get { gap }
        set { gap = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            context.fill(Path(roundedRect: CGRect(x: 66, y: 6, width: 228, height: 394), cornerRadius: 10), with: .color(MiniPaint.hex(0x8A5A34)))
            let hole = Path(CGRect(x: 82, y: 22, width: 196, height: 378))
            context.fill(hole, with: .color(MiniPaint.hex(0xFFF0BE)))
            var behind = context
            behind.clip(to: hole)
            behind.fill(Path(svg: "M70 400V190Q70 156 106 156Q142 156 150 190V400Z"), with: .color(MiniPaint.hex(0xD7694B)))
            behind.fill(Path(ellipseIn: CGRect(x: 82, y: 92, width: 60, height: 60)), with: .color(MiniPaint.hex(0xE9C09A)))
            behind.fill(Path(svg: "M80 122Q78 86 112 86Q146 86 144 118Q124 104 110 104Q94 104 80 122Z"), with: .color(MiniPaint.hex(0x3A2A22)))

            context.fill(panel(0, 1, 0, 1), with: .color(MiniPaint.hex(0x3F8F7F)))
            context.fill(panel(0.14, 0.86, 0.06, 0.36), with: .color(MiniPaint.hex(0x33796B)))
            context.fill(panel(0.14, 0.86, 0.56, 0.94), with: .color(MiniPaint.hex(0x33796B)))
            let edge = 82 + gap
            context.fill(Path(ellipseIn: CGRect(x: edge + 9, y: 241, width: 18, height: 18)), with: .color(MiniPaint.hex(0xFFC93C)))

            // The chain is as long as it is: the wider the gap, the less it hangs.
            let far = edge + 36, reach = far - 64
            let sag = max(0, 128 * 128 - reach * reach).squareRoot() * 0.62
            var chain = Path()
            chain.move(to: CGPoint(x: 64, y: 193))
            chain.addQuadCurve(to: CGPoint(x: far, y: 193), control: CGPoint(x: (64 + far) / 2, y: 193 + sag))
            context.stroke(chain, with: .color(MiniPaint.hex(0x6E5A2E)), style: StrokeStyle(lineWidth: 11, lineCap: .round, dash: [6, 11]))
            context.stroke(chain, with: .color(MiniPaint.hex(0xFFD65C)), style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [6, 11]))
            for x in [50, edge + 24] {
                context.fill(Path(roundedRect: CGRect(x: x, y: 176, width: 26, height: 34), cornerRadius: 6), with: .color(MiniPaint.hex(0xFFC93C)))
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    /// A part of the leaf in shares of its width and height. The free edge is further away, so it is a bit smaller.
    private func panel(_ left: CGFloat, _ right: CGFloat, _ top: CGFloat, _ bottom: CGFloat) -> Path {
        let lean = gap * 0.13
        func point(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            let from = 22 + lean * (1 - u), to = 400 - lean * 0.4 * (1 - u)
            return CGPoint(x: 82 + gap + (196 - gap) * u, y: from + (to - from) * v)
        }
        var path = Path()
        path.addLines([point(left, top), point(right, top), point(right, bottom), point(left, bottom)])
        path.closeSubpath()
        return path
    }
}

struct DoorChainKeepsake: View {
    var body: some View {
        ChainDoor(gap: DoorChain.some.gap)
            .scaleEffect(0.6)
            .frame(width: 216, height: 246)
    }
}
