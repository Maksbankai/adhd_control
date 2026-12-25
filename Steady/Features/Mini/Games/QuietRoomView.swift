import SwiftUI

/// Things that make a room loud, bright or scratchy.
enum RoomThing: String, CaseIterable, Identifiable {
    // In drawing order.
    case window, lamp, tv, sweater, phone, candle

    var id: String { rawValue }
    var name: String { L10n.tr("mini.room.\(rawValue)") }
    /// The same thing, for real, around the person.
    var advice: String { L10n.tr("mini.room.\(rawValue).do") }

    /// Where it is in the drawing (393 × 470).
    var area: CGRect {
        switch self {
        case .window: return CGRect(x: 22, y: 40, width: 144, height: 172)
        case .lamp: return CGRect(x: 254, y: 52, width: 116, height: 220)
        case .tv: return CGRect(x: 46, y: 256, width: 162, height: 124)
        case .sweater: return CGRect(x: 210, y: 274, width: 108, height: 126)
        case .phone: return CGRect(x: 60, y: 382, width: 122, height: 88)
        case .candle: return CGRect(x: 184, y: 401, width: 110, height: 69)
        }
    }
}

/// 4. Ścisz świat. Sometimes it is not the feeling that needs mending but the noise around it. Each thing put
/// out here is a request to put out the same thing in the real room; the picture gets dimmer with each.
struct QuietRoomView: View {
    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var off: Set<RoomThing> = []
    @State private var last: RoomThing?
    @State private var cannot = false

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true, longest: Self.longest) {
            room
        } footer: {
            Button(L10n.tr("mini.enoughHere"), action: finish)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.room.enough")
            Button(L10n.tr("mini.room.cannot")) {
                last = nil
                cannot = true
            }
            .buttonStyle(MiniLinkStyle())
            .opacity(cannot ? 0 : 1)
            .disabled(cannot)
            .accessibilityHidden(cannot)
            .accessibilityIdentifier("mini.room.cannot")
        }
    }

    /// Room is kept for the longest words, so the next thing is still under the finger after a touch.
    private static var longest: (title: String, subtitle: String) {
        let titles = RoomThing.allCases.map(\.advice) + [L10n.tr("mini.room.title")]
        return (titles.max { $0.count < $1.count } ?? "", L10n.tr("mini.room.sub"))
    }

    private var room: some View {
        // With very large words the picture gives some of its room to them.
        let tall = typeSize.isAccessibilitySize ? height * 0.75 : height
        let scale = min(353, tall * RoomView.size.width / RoomView.size.height) / RoomView.size.width
        return RoomView(off: off)
            .overlay(alignment: .topLeading) {
                // A stack of its own: the overlay centres things of different sizes on each other, so the small
                // ones answered beside their picture.
                ZStack(alignment: .topLeading) {
                    ForEach(RoomThing.allCases) { thing in
                        Button { toggle(thing) } label: { Color.clear.contentShape(Rectangle()) }
                            .frame(width: thing.area.width * scale, height: thing.area.height * scale)
                            .offset(x: thing.area.minX * scale, y: thing.area.minY * scale)
                            .accessibilityLabel(thing.name)
                            .accessibilityValue(L10n.tr(off.contains(thing) ? "mini.off" : "mini.on"))
                            .accessibilityIdentifier("mini.room.\(thing.rawValue)")
                    }
                }
            }
            .frame(width: RoomView.size.width * scale, height: RoomView.size.height * scale)
    }

    private func toggle(_ thing: RoomThing) {
        cannot = false
        env.haptics.play(.tap)
        withAnimation(.easeInOut(duration: calm ? 0.2 : 0.6)) {
            if off.contains(thing) {
                off.remove(thing)
                last = nil
            } else {
                off.insert(thing)
                last = thing
            }
            // The loud orange around the picture calms down together with the room.
            flow.cooling = Double(off.count) / Double(RoomThing.allCases.count)
        }
    }

    private var title: String {
        if cannot { return L10n.tr("mini.room.cover") }
        if let last { return last.advice }
        return L10n.tr("mini.room.title")
    }

    private var subtitle: String {
        if cannot { return L10n.tr("mini.room.cover.sub") }
        guard last != nil else { return L10n.tr("mini.room.sub") }
        return L10n.tr("mini.room.less.\(min(off.count, RoomThing.allCases.count))")
    }

    private func finish() {
        if off.isEmpty {
            flow.finish(L10n.tr("mini.room.none"), L10n.tr("mini.room.none.sub"))
        } else {
            flow.finish(L10n.tr("mini.room.end"), L10n.tr("mini.room.end.sub"))
        }
    }
}

/// The room. What is on is drawn over what is off, so each thing can fade on its own.
struct RoomView: View {
    nonisolated static let size = CGSize(width: 393, height: 470)

    var off: Set<RoomThing> = []

    private var darkness: Double { off.isEmpty ? 0 : 0.12 + 0.5 * Double(off.count) / Double(RoomThing.allCases.count) }

    var body: some View {
        ZStack {
            layer(Self.base)
            ForEach(RoomThing.allCases) { thing in
                layer(Self.lit(thing)).opacity(off.contains(thing) ? 0 : 1)
            }
            Color(red: 0.07, green: 0.05, blue: 0.14).opacity(darkness)
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(true)
    }

    private func layer(_ draw: @escaping (inout GraphicsContext) -> Void) -> some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / Self.size.width, y: size.height / Self.size.height)
            draw(&context)
        }
    }

    nonisolated private static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
    }

    nonisolated private static func fill(_ c: inout GraphicsContext, _ path: Path, _ hex: UInt32, _ opacity: Double = 1) {
        c.fill(path, with: .color(MiniPaint.hex(hex).opacity(opacity)))
    }

    nonisolated private static func line(_ c: inout GraphicsContext, _ svg: String, _ hex: UInt32, _ width: CGFloat) {
        c.stroke(Path(svg: svg), with: .color(MiniPaint.hex(hex)), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// Turned like a phone thrown on the carpet.
    nonisolated private static func tilted(_ path: Path) -> Path {
        path.applying(CGAffineTransform(translationX: 120, y: 429).rotated(by: -9 * .pi / 180).translatedBy(x: -120, y: -429))
    }

    nonisolated private static func base(_ c: inout GraphicsContext) {
        fill(&c, rect(0, 0, 393, 372), 0xF6B26B)
        fill(&c, rect(0, 372, 393, 98), 0xD08550)
        fill(&c, Path(ellipseIn: CGRect(x: 20, y: 402, width: 340, height: 62)), 0xEDA873)
        // Window with the curtains drawn.
        fill(&c, rect(26, 44, 136, 164, 10), 0xFFF6E5)
        fill(&c, rect(38, 56, 112, 140), 0x7D6492)
        for x in stride(from: 50.0, to: 150, by: 14) { fill(&c, rect(x, 56, 3, 140), 0x6A5280) }
        fill(&c, rect(90, 56, 8, 140), 0xFFF6E5)
        // Lamp.
        line(&c, "M312 128V366", 0x5B3526, 9)
        fill(&c, rect(278, 360, 68, 12, 6), 0x5B3526)
        fill(&c, Path(svg: "M282 58h60l26 74H256z"), 0xE07A5F)
        // Television.
        line(&c, "M84 366l-8 24M170 366l8 24", 0x33253E, 8)
        fill(&c, rect(52, 262, 150, 104, 14), 0x33253E)
        fill(&c, rect(64, 273, 126, 78, 6), 0x4A3A57)
        // Armchair.
        fill(&c, Path(svg: "M222 300q0-26 26-26h30q26 0 26 26v92h-82z"), 0x7A4632)
        fill(&c, rect(212, 334, 102, 46, 12), 0x8F553D)
        line(&c, "M222 380v32M304 380v32", 0x7A4632, 9)
        // Phone and candle.
        fill(&c, tilted(rect(92, 412, 56, 34, 7)), 0x24182F)
        fill(&c, rect(208, 424, 34, 34, 6), 0xFFF6E5)
    }

    nonisolated private static func lit(_ thing: RoomThing) -> (inout GraphicsContext) -> Void {
        { c in
            switch thing {
            case .window:
                fill(&c, rect(38, 56, 112, 140), 0x9BD5F5)
                fill(&c, Path(svg: "M38 196v-50h24v-28h22v44h20v-62h26v46h20v50z"), 0x4A6B9A)
                line(&c, "M62 86q12 12 0 24M76 76q22 22 0 44", 0xFFFFFF, 6)
                fill(&c, rect(90, 56, 8, 140), 0xFFF6E5)
            case .lamp:
                fill(&c, Path(svg: "M278 126L192 456H393V200L346 126z"), 0xFFF3B0, 0.5)
                fill(&c, Path(svg: "M282 58h60l26 74H256z"), 0xFFDD66)
            case .tv:
                fill(&c, rect(64, 273, 126, 78, 6), 0x3EE0C5)
                fill(&c, Path(svg: "M64 330l22-30 20 18 26-38 24 28 34-14v51H64z"), 0xF2437B)
            case .sweater:
                fill(&c, Path(svg: "M226 292l22-12q14 12 30 0l24 12 10 64-20 4-4-24v40h-50v-40l-4 24-20-4z"), 0x8E5BD0)
                line(&c, "M240 306l8 10 8-10 8 10 8-10 8 10M240 330l8 10 8-10 8 10 8-10 8 10", 0xFFE27A, 4)
            case .phone:
                fill(&c, tilted(rect(98, 417, 44, 24, 3)), 0x8ED0FF)
                fill(&c, Path(ellipseIn: CGRect(x: 134, y: 396, width: 28, height: 28)), 0xFF6A3D)
                line(&c, "M148 403v8M148 417v.5", 0xFFFFFF, 4)
            case .candle:
                fill(&c, Path(svg: "M225 424c-12-14 6-18 0-34 16 12 12 26 0 34z"), 0xFFB020)
                line(&c, "M212 400q-10-10 0-20M240 398q10-10 0-20", 0xFFFFFF, 5)
            }
        }
    }
}
