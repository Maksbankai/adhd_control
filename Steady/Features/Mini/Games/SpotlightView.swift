import SwiftUI

/// 32. Reflektor. Something slipped out and it feels as if everyone was looking. The lamp is in the person's own
/// hands: turned to the hall, it shows people who are busy with themselves.
struct SpotlightView: View {
    nonisolated static let thoughts = Spotlight.heads.count

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var hall = Spotlight()
    @State private var aim = Spotlight.me

    private var calm: Bool { reduceMotion || sensoryMode }
    private var thought: String? { hall.lit.map { L10n.tr("mini.light.thought.\($0)") } }

    var body: some View {
        MiniScreen(title: L10n.tr("mini.light.\(stage)"), subtitle: subtitle, fixed: true) {
            MiniBoard(size: Spotlight.size) {
                HallView(aim: aim, lit: hall.lit)
                if let lit = hall.lit, let thought { bubble(thought, over: Spotlight.heads[lit]) }
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { point(at: $0.location, following: true) })
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(thought ?? L10n.tr("mini.light.hall"))
            .accessibilityIdentifier("mini.light.hall")
        } footer: {
            if hall.isDone {
                Button(L10n.tr("mini.light.off"), action: finish)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.light.off")
            }
            Button(L10n.tr("mini.light.move")) {
                point(at: hall.next(), following: false)
                if let thought { AccessibilityNotification.Announcement(thought).post() }
            }
            .buttonStyle(PillButtonStyle(kind: hall.isDone ? .ghost : .primary))
            .accessibilityIdentifier("mini.light.move")
            if !hall.isDone {
                Button(L10n.tr("mini.light.hurt")) { flow.play(.repair) }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.light.hurt")
            }
        }
        .onAppear {
            flow.isNight = true
            env.sound.prepare()
        }
    }

    private var stage: String { hall.isDone ? "nobody" : hall.seen.isEmpty ? "title" : "each" }

    /// Very large text does not fit over a head, so the thought comes up here.
    private var subtitle: String {
        if typeSize.isAccessibilitySize, let thought { return thought }
        return L10n.tr("mini.light.\(stage).sub")
    }

    private func point(at place: CGPoint, following: Bool) {
        let place = Spotlight.inside(place)
        withAnimation(calm ? nil : following ? .interactiveSpring(response: 0.18, dampingFraction: 0.9)
                      : .spring(response: 0.6, dampingFraction: 0.8)) {
            aim = place
            if hall.point(at: place) {
                env.haptics.play(.tap)
                env.sound.play(.click)
            }
        }
    }

    /// The lights in the hall come up again.
    private func finish() {
        flow.isNight = false
        flow.finish(L10n.tr("mini.light.end"), L10n.tr("mini.light.end.sub"))
    }

    private func bubble(_ thought: String, over head: CGPoint) -> some View {
        Text(L10n.f("common.quoted", thought))
            .font(.custom("Nunito-Bold", fixedSize: 16))
            .foregroundStyle(MiniPaint.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .frame(width: 196, height: 90, alignment: .bottom)
            .position(x: min(258, max(102, head.x)), y: head.y - 84)
            .id(thought)
            .transition(calm ? .opacity : .scale(scale: 0.6, anchor: .bottom).combined(with: .opacity))
    }
}

/// The stage, the hall and the light between them.
struct HallView: View {
    var aim: CGPoint
    var lit: Int?

    private static let coats: [UInt32] = [0xE8623F, 0x3E7BD6, 0x12907F, 0xC9527B, 0xE0A029, 0x8A63C9, 0x5B8C3A]
    private static let skins: [UInt32] = [0xE9C09A, 0xC98E62, 0xF3D2B3, 0x8A5A3C, 0xE9C09A, 0xD9A77C, 0xF3D2B3]
    private static let hair: [UInt32] = [0x3A2A22, 0x1F1614, 0xA8622E, 0x1F1614, 0xC9A04A, 0x3A2A22, 0x6B4226]

    private var onMe: Bool { hypot(aim.x - Spotlight.me.x, aim.y - Spotlight.me.y) < 62 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            stage
            ZStack(alignment: .topLeading) {
                ForEach(Spotlight.heads.indices, id: \.self) { index in
                    Canvas { context, _ in Self.person(context, index) }
                        .frame(width: 100, height: 140)
                        .brightness(index == lit ? 0.02 : -0.3)
                        .position(x: Spotlight.heads[index].x, y: Spotlight.heads[index].y + 20)
                }
            }
            // The back rows sink into the dark.
            .mask {
                LinearGradient(stops: [.init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            PearlView(size: 58)
                .brightness(onMe ? 0 : -0.18)
                .position(x: 180, y: 157)
            LightBeam(aim: aim)
                .fill(LinearGradient(colors: [MiniPaint.hex(0xFFE9A8).opacity(0.85), MiniPaint.hex(0xFFE9A8).opacity(0.16)],
                                     startPoint: .top, endPoint: .bottom))
            LampHead()
                .rotationEffect(.radians(-Double(LightBeam.angle(aim))), anchor: UnitPoint(x: 0.5, y: 44 / 84))
                .position(x: 180, y: 42)
        }
        .frame(width: Spotlight.size.width, height: Spotlight.size.height)
        .accessibilityHidden(true)
    }

    /// Shapes and not a canvas: this part never changes, so nothing has to paint it again while the lamp moves.
    private var stage: some View {
        ZStack(alignment: .topLeading) {
            Path(svg: "M0 0H42Q34 90 0 146ZM360 0H318Q326 90 360 146Z").fill(MiniPaint.hex(0x8E2F4E))
            Path(svg: "M0 0H20Q17 56 0 102ZM360 0H340Q343 56 360 102Z").fill(MiniPaint.hex(0xA93C5E))
            Path(svg: "M40 176H320L360 206V214H0V206Z").fill(MiniPaint.hex(0x7A5236))
            Path(svg: "M0 214H360V230H0Z").fill(MiniPaint.hex(0x573723))
        }
    }

    /// Head and shoulders, the head in the middle at 30.
    private static func person(_ context: GraphicsContext, _ index: Int) {
        var context = context
        context.translateBy(x: 50, y: 50)
        context.fill(Path(svg: "M-40 60Q-40 22 0 22Q40 22 40 60V90H-40Z"), with: .color(MiniPaint.hex(coats[index])))
        context.fill(Path(ellipseIn: CGRect(x: -25, y: -25, width: 50, height: 50)), with: .color(MiniPaint.hex(skins[index])))
        context.fill(Path(svg: "M-26 2Q-28 -28 0 -29Q28 -30 26 2Q14 -12 0 -12Q-14 -12 -26 2Z"), with: .color(MiniPaint.hex(hair[index])))
    }
}

/// A lamp on a short pole, shining down.
private struct LampHead: View {
    var body: some View {
        Canvas { context, _ in
            context.translateBy(x: 40, y: 44)
            context.fill(Path(CGRect(x: -6, y: -40, width: 12, height: 26)), with: .color(MiniPaint.hex(0x5A5178)))
            context.fill(Path(svg: "M-20 -16H20L27 22H-27Z"), with: .color(MiniPaint.hex(0x453D60)))
            context.fill(Path(ellipseIn: CGRect(x: -27, y: 15, width: 54, height: 14)), with: .color(MiniPaint.hex(0xFFE9A8)))
        }
        .frame(width: 80, height: 84)
    }
}

/// From the lamp to a round patch of light.
struct LightBeam: Shape {
    var aim: CGPoint

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(aim.x, aim.y) }
        set { aim = CGPoint(x: newValue.first, y: newValue.second) }
    }

    static func angle(_ aim: CGPoint) -> CGFloat { atan2(aim.x - 180, aim.y - 48) }

    func path(in rect: CGRect) -> Path {
        let turn = Self.angle(aim)
        let wide: CGFloat = 52, low: CGFloat = 26, k: CGFloat = 0.5523
        let left = CGPoint(x: 180 - 24 * cos(turn), y: 58 + 24 * sin(turn) * 0.6)
        let right = CGPoint(x: 180 + 24 * cos(turn), y: 58 - 24 * sin(turn) * 0.6)
        var path = Path()
        path.move(to: left)
        path.addLine(to: CGPoint(x: aim.x - wide, y: aim.y))
        path.addCurve(to: CGPoint(x: aim.x, y: aim.y + low), control1: CGPoint(x: aim.x - wide, y: aim.y + low * k),
                      control2: CGPoint(x: aim.x - wide * k, y: aim.y + low))
        path.addCurve(to: CGPoint(x: aim.x + wide, y: aim.y), control1: CGPoint(x: aim.x + wide * k, y: aim.y + low),
                      control2: CGPoint(x: aim.x + wide, y: aim.y + low * k))
        path.addLine(to: right)
        path.closeSubpath()
        return path
    }
}

/// Switched off: only the lamp.
struct SpotlightKeepsake: View {
    var body: some View {
        LampHead()
            .scaleEffect(2.4)
            .frame(width: 200, height: 210)
    }
}

#Preview { HallView(aim: Spotlight.heads[1], lit: 1).background(MiniPaint.nightTop) }
