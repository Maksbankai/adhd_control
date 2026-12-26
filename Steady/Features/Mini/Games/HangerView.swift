import SwiftUI

/// 35. Wieszak. A whole day on display. What was worn for others comes off, one heavy thing at a time,
/// and goes on a hook until tomorrow. Under it all is the person.
struct HangerView: View {
    nonisolated static let masks = ["smile", "interrupt", "hear", "ease", "still"]
    nonisolated static let real = ["shoes", "watch", "tight", "hair"]
    nonisolated static let most = 4

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    /// In the order they were chosen; the last one is on top.
    @State private var chosen: [String] = []
    @State private var started = false
    /// How many are still on.
    @State private var worn = 0
    @State private var lift = CGSize.zero

    private static let board = CGSize(width: 360, height: 420)
    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: started) { started in
            if started { rack } else { choose }
        }
        .onAppear { env.sound.prepare() }
    }

    // MARK: What was worn

    private var choose: some View {
        MiniScreen(title: L10n.tr("mini.hanger.title"), subtitle: L10n.tr("mini.hanger.title.sub")) {
            ChipLayout {
                ForEach(Self.masks, id: \.self) { mask in
                    let isOn = chosen.contains(mask)
                    Button(L10n.tr("mini.hanger.mask.\(mask)").capitalizedFirst) {
                        env.haptics.play(.tap)
                        if isOn { chosen.removeAll { $0 == mask } } else { chosen.append(mask) }
                    }
                    .buttonStyle(ChipStyle(isOn: isOn))
                    .disabled(!isOn && chosen.count == Self.most)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("mini.hanger.mask.\(mask)")
                }
            }
        } footer: {
            Button(L10n.tr("mini.hanger.have")) {
                worn = chosen.count
                started = true
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(chosen.isEmpty)
            .opacity(chosen.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.hanger.have")
            // Everything as if behind glass: first back to the room, through the hands.
            Button(L10n.tr("mini.hanger.glass")) { flow.play(.colderWarmer) }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.hanger.glass")
        }
    }

    // MARK: Taking it off

    private var rack: some View {
        let top = worn > 0 ? L10n.tr("mini.hanger.mask.\(chosen[worn - 1])") : nil
        return MiniScreen(title: top.map { L10n.f("mini.hanger.off", $0) } ?? L10n.tr("mini.hanger.you"),
                          subtitle: L10n.tr(worn > 0 ? "mini.hanger.off.sub" : "mini.hanger.you.sub"), fixed: true) {
            MiniBoard(size: Self.board, reserve: worn > 0 ? 0 : 30) {
                RackDrawing(hooks: chosen.count)
                PearlView(size: 104)
                    .brightness(-0.2 * Double(worn) / Double(max(1, chosen.count)))
                    .scaleEffect(1 + 0.14 * CGFloat(chosen.count - worn) / CGFloat(max(1, chosen.count)))
                    .position(x: 180, y: 284)
                ForEach(Array(garments.enumerated()), id: \.offset) { index, garment in garmentView(garment, index) }
            }
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.tr("mini.hanger.rack"))
            .accessibilityIdentifier("mini.hanger.rack")
        } footer: {
            if worn > 0 {
                Button(L10n.tr("mini.hanger.hang"), action: hang)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.hanger.hang")
            } else {
                ChipLayout {
                    ForEach(Self.real, id: \.self) { thing in
                        Button(L10n.tr("mini.hanger.real.\(thing)").capitalizedFirst) {
                            flow.finish(L10n.tr("mini.hanger.end"), L10n.tr("mini.hanger.end.sub"))
                        }
                        .buttonStyle(ChipStyle())
                        .accessibilityIdentifier("mini.hanger.real.\(thing)")
                    }
                }
            }
        }
    }

    /// The more there is, the heavier the clothes that lie deepest.
    private var garments: [Garment] { Array(Garment.allCases.suffix(chosen.count)) }

    private func hook(_ index: Int) -> CGFloat { 180 + (CGFloat(index) - CGFloat(chosen.count - 1) / 2) * 84 }

    private func garmentView(_ garment: Garment, _ index: Int) -> some View {
        let hung = index >= worn, isTop = index == worn - 1
        return GarmentDrawing(garment: garment)
            .contentShape(Rectangle())
            .scaleEffect(hung ? 0.44 : 1, anchor: UnitPoint(x: 0.5, y: 14 / 210))
            .rotationEffect(.degrees(isTop ? Double(lift.width) / 16 : 0), anchor: .top)
            .offset(x: hung ? hook(index) - 90 : 90 + (isTop ? lift.width : 0), y: hung ? 34 : 180 + (isTop ? lift.height : 0))
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(MiniBoardSpace.name))
                .onChanged { drag in
                    // Heavy: it comes a little behind the finger.
                    withAnimation(calm ? nil : .interactiveSpring(response: 0.42, dampingFraction: 0.86)) {
                        lift = CGSize(width: drag.translation.width * 0.9, height: min(20, drag.translation.height * 0.85))
                    }
                }
                .onEnded { drag in
                    if drag.translation.height * 0.85 < -82 {
                        hang()
                    } else {
                        withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.7)) { lift = .zero }
                    }
                })
            .allowsHitTesting(isTop)
    }

    private func hang() {
        guard worn > 0 else { return }
        env.sound.play(.thump)
        env.haptics.play(.beat)
        withAnimation(calm ? .easeInOut(duration: 0.2) : .spring(response: 0.7, dampingFraction: 0.78)) {
            worn -= 1
            lift = .zero
        }
        if worn == 0 { env.sound.play(.good) }
    }
}

enum Garment: CaseIterable, Hashable { case sweater, jacket, coat, scarf }

/// 180 × 210, the collar in the middle at the top.
struct GarmentDrawing: View {
    let garment: Garment

    var body: some View {
        Canvas { context, _ in
            var context = context
            var shadow = context
            shadow.addFilter(.shadow(color: .black.opacity(0.18), radius: 5, y: 5))
            func fill(_ path: String, _ colour: UInt32, _ opacity: Double = 1) {
                context.fill(Path(svg: path), with: .color(MiniPaint.hex(colour).opacity(opacity)))
            }
            func line(_ path: String, _ colour: UInt32, _ width: CGFloat, _ dash: [CGFloat] = []) {
                context.stroke(Path(svg: path), with: .color(MiniPaint.hex(colour)),
                               style: StrokeStyle(lineWidth: width, lineCap: .round, dash: dash))
            }
            switch garment {
            case .sweater:
                shadow.fill(Path(svg: "M64 14Q90 36 116 14L150 36L170 126L142 134L132 84L134 166H46L48 84L38 134L10 126L30 36Z"),
                            with: .color(MiniPaint.hex(0x4C9A8B)))
                fill("M64 14Q90 36 116 14L122 18Q90 48 58 18Z", 0x2F7468)
                fill("M46 154H134V168H46Z", 0x2F7468)
                line("M54 74H126M54 92H126", 0x2F7468, 6, [6, 10])
            case .jacket:
                shadow.fill(Path(svg: "M62 14Q90 30 118 14L154 38L172 130L144 136L134 88L138 176H42L46 88L36 136L8 130L26 38Z"),
                            with: .color(MiniPaint.hex(0x4A6FB5)))
                fill("M62 14L90 60L118 14L110 10Q90 22 70 10Z", 0x2F4F8E)
                line("M90 64V172", 0x2F4F8E, 5, [5, 9])
                fill("M52 132H80V158H52ZM100 132H128V158H100Z", 0x2F4F8E, 0.7)
            case .coat:
                shadow.fill(Path(svg: "M62 14Q90 34 118 14L156 40L176 128L146 136L136 92L142 206H38L44 92L34 136L4 128L24 40Z"),
                            with: .color(MiniPaint.hex(0xB4553F)))
                fill("M62 14L90 78L118 14L128 21L104 92L90 80L76 92L52 21Z", 0x8A3A28)
                line("M90 82V204", 0x8A3A28, 4)
                for y in [112.0, 142, 172] {
                    context.fill(Path(ellipseIn: CGRect(x: 96, y: y - 5, width: 10, height: 10)), with: .color(MiniPaint.hex(0x8A3A28)))
                }
            case .scarf:
                line("M60 176V188M70 177V189M80 177V189M90 178V190", 0xF0B63F, 5)
                shadow.fill(Path(svg: "M66 52L104 56L98 178L58 176Z"), with: .color(MiniPaint.hex(0xE5A92F)))
                shadow.fill(Path(svg: "M44 18Q90 52 136 18L146 48Q90 86 34 48Z"), with: .color(MiniPaint.hex(0xF0B63F)))
                fill("M62 118L102 120L101 136L61 134ZM60 146L100 148L99 162L59 160Z", 0xC98A1C)
            }
        }
        .frame(width: 180, height: 210)
    }
}

/// A rail with a hook for everything that comes off.
private struct RackDrawing: View {
    let hooks: Int

    var body: some View {
        Canvas { context, _ in
            context.fill(Path(ellipseIn: CGRect(x: 100, y: 395, width: 160, height: 18)), with: .color(MiniPaint.ink.opacity(0.08)))
            context.fill(Path(roundedRect: CGRect(x: 8, y: 20, width: 344, height: 16), cornerRadius: 8), with: .color(MiniPaint.hex(0x8A5A34)))
            for index in 0..<hooks {
                let x = 180 + (CGFloat(index) - CGFloat(hooks - 1) / 2) * 84
                var hook = Path()
                hook.move(to: CGPoint(x: x, y: 34))
                hook.addLine(to: CGPoint(x: x, y: 48))
                hook.addQuadCurve(to: CGPoint(x: x + 10, y: 58), control: CGPoint(x: x, y: 58))
                context.stroke(hook, with: .color(MiniPaint.hex(0x5E3B20)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }
        }
    }
}

struct HangerKeepsake: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            RackDrawing(hooks: 3)
            ForEach(Array([Garment.sweater, .jacket, .scarf].enumerated()), id: \.offset) { index, garment in
                GarmentDrawing(garment: garment)
                    .scaleEffect(0.44, anchor: UnitPoint(x: 0.5, y: 14 / 210))
                    .offset(x: 180 + CGFloat(index - 1) * 84 - 90, y: 34)
            }
            PearlView(size: 104).position(x: 180, y: 226)
        }
        .frame(width: 360, height: 300, alignment: .top)
        .scaleEffect(0.78)
        .frame(width: 282, height: 236)
    }
}
