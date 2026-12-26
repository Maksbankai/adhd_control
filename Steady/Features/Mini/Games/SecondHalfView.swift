import SwiftUI

/// 33. Druga połowa. "The day is ruined anyway": what is ruined is a piece of it. That piece comes off the calendar,
/// and one small thing goes on the clean one.
struct SecondHalfView: View {
    nonisolated static let things = ["water", "shower", "window", "message", "sit"]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var sheet = DaySheet()
    @State private var pull = CGSize.zero
    @State private var torn = false
    @State private var thing: String?

    private var calm: Bool { reduceMotion || sensoryMode }
    private var time: String {
        sheet.now.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(AppLanguage.current.locale))
    }

    var body: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            MiniBoard(size: CGSize(width: 360, height: 410), reserve: torn && thing == nil ? 170 : 0) {
                lower
                upper
                if !torn { mark }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(torn ? L10n.f("mini.half.from", time) : L10n.tr("mini.half.sheet"))
            .accessibilityIdentifier("mini.half.sheet")
        } footer: {
            footer
        }
        .onAppear { env.sound.prepare() }
    }

    private var title: String {
        if !torn { return L10n.tr("mini.half.title") }
        return L10n.tr(thing == nil ? "mini.half.what" : "mini.half.start")
    }

    private var subtitle: String? {
        if !torn { return L10n.f("mini.half.title.sub", time) }
        return thing == nil ? L10n.tr("mini.half.what.sub") : nil
    }

    @ViewBuilder private var footer: some View {
        if !torn {
            Button(L10n.tr("mini.half.tear")) { tear(CGSize(width: 150, height: -60)) }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.half.tear")
        } else if thing == nil {
            ChipsOrOwn(options: Self.things.map { L10n.tr("mini.half.thing.\($0)") },
                       placeholder: L10n.tr("mini.half.own"), identifier: "mini.half", limit: 30) { words in
                env.sound.play(.click)
                withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.65)) { thing = words }
            }
        } else {
            Button(L10n.tr("mini.half.go")) {
                flow.finish(L10n.f("mini.half.end", time), L10n.tr("mini.half.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.half.go")
            Button(L10n.tr("mini.half.other")) { withAnimation(calm ? nil : .spring(response: 0.4, dampingFraction: 0.8)) { thing = nil } }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.half.other")
        }
    }

    // MARK: The page

    private var upper: some View {
        SheetTop(sheet: sheet)
            .frame(width: DaySheet.size.width, height: DaySheet.size.height)
            .contentShape(Rectangle().size(CGSize(width: DaySheet.size.width, height: sheet.cut)))
            .rotationEffect(.degrees(torn ? (pull.width < 0 ? -75 : 75) : Double(pull.width) / 14), anchor: .top)
            .scaleEffect(torn && !calm ? 0.5 : 1)
            .opacity(torn ? 0 : 1)
            .offset(x: 50 + (torn && !calm ? (pull.width < 0 ? -330 : 330) : pull.width),
                    y: 10 + (torn && !calm ? 190 : pull.height))
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(MiniBoardSpace.name))
                .onChanged { drag in
                    guard !torn else { return }
                    // Paper holds for a moment before it gives way.
                    let far = hypot(drag.translation.width, drag.translation.height)
                    let give: CGFloat = far < 34 ? 0.35 : 1
                    pull = CGSize(width: drag.translation.width * give, height: min(6, drag.translation.height) * give)
                }
                .onEnded { drag in
                    guard !torn else { return }
                    if hypot(drag.translation.width, drag.translation.height) > 58 {
                        tear(drag.translation)
                    } else {
                        withAnimation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { pull = .zero }
                    }
                })
            .allowsHitTesting(!torn)
    }

    private var lower: some View {
        ZStack(alignment: .top) {
            SheetLow(sheet: sheet)
            VStack(spacing: 14) {
                Text(L10n.f("mini.half.from", time))
                    .font(.custom("Pally-Bold", fixedSize: 23))
                    .foregroundStyle(MiniPaint.ink)
                if let thing {
                    Text(thing.capitalizedFirst)
                        .font(.custom("Nunito-Bold", fixedSize: 20))
                        .foregroundStyle(MiniPaint.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .privacySensitive()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 18)
                        .frame(width: 190)
                        .background(MiniPaint.hex(0xFFD65C), in: UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4,
                                                                                         bottomTrailingRadius: 22, topTrailingRadius: 4))
                        .shadow(color: .black.opacity(0.12), radius: 5, y: 4)
                        .rotationEffect(.degrees(-2))
                        .transition(calm ? .opacity : .scale(scale: 1.5).combined(with: .opacity))
                }
            }
            .padding(.top, sheet.cut + 16)
            .opacity(torn ? 1 : 0)
        }
        .frame(width: DaySheet.size.width, height: DaySheet.size.height, alignment: .top)
        // The clean part moves up to the middle.
        .offset(x: 50, y: 10 - (torn ? (sheet.cut - 90) * 0.55 : 0))
    }

    private var mark: some View {
        Text(time)
            .font(.custom("Nunito-Bold", fixedSize: 15))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(MiniPaint.ink, in: Capsule())
            .position(x: 30, y: sheet.cut + 10)
            .allowsHitTesting(false)
    }

    private func tear(_ way: CGSize) {
        guard !torn else { return }
        env.sound.play(.rip)
        env.haptics.play(.beat)
        withAnimation(calm ? .easeInOut(duration: 0.2) : .easeIn(duration: 0.7)) {
            pull = way
            torn = true
        }
    }
}

/// What is already gone from the day: scribbles and a coffee stain.
private struct SheetTop: View {
    let sheet: DaySheet

    var body: some View {
        Canvas { context, size in
            var page = Path()
            page.move(to: CGPoint(x: 0, y: 14))
            page.addLine(to: CGPoint(x: size.width, y: 14))
            for point in sheet.edge.reversed() { page.addLine(to: point) }
            page.closeSubpath()
            var shaded = context
            shaded.addFilter(.shadow(color: .black.opacity(0.16), radius: 6, y: 5))
            shaded.fill(page, with: .color(MiniPaint.hex(0xEFE6D6)))
            context.fill(Path(svg: "M0 26C0 18 6 12 14 12H246C254 12 260 18 260 26V56H0Z"), with: .color(MiniPaint.hex(0xC6453A)))
            for (i, y) in stride(from: 88.0, to: Double(sheet.cut) - 18, by: 36).enumerated() {
                let lead = 20 + Double(i) * 3
                var line = Path()
                line.move(to: CGPoint(x: 22, y: y))
                line.addQuadCurve(to: CGPoint(x: 22 + lead * 2, y: y), control: CGPoint(x: 22 + lead, y: y - 26))
                line.addQuadCurve(to: CGPoint(x: 66 + lead * 2, y: y - 2), control: CGPoint(x: 44 + lead * 2, y: y + 26))
                line.addQuadCurve(to: CGPoint(x: 110 + lead * 2, y: y + 3), control: CGPoint(x: 88 + lead * 2, y: y - 28))
                line.addQuadCurve(to: CGPoint(x: min(238, 150 + lead * 2), y: y), control: CGPoint(x: 130 + lead * 2, y: y + 22))
                context.stroke(line, with: .color(MiniPaint.hex(0x6A5F48).opacity(0.55)),
                               style: StrokeStyle(lineWidth: CGFloat(5 - i % 3), lineCap: .round))
            }
            let stain = 80 + (Double(sheet.cut) - 80) * 0.55
            context.stroke(Path(ellipseIn: CGRect(x: 160, y: stain - 30, width: 72, height: 60)),
                           with: .color(MiniPaint.hex(0xA97641).opacity(0.4)), lineWidth: 7)
            let locale = AppLanguage.current.locale
            let day = sheet.now.formatted(Date.FormatStyle().weekday(.wide).day().locale(locale))
            context.draw(Text(day).font(.custom("Pally-Bold", fixedSize: 21)).foregroundStyle(.white), at: CGPoint(x: 130, y: 35))
        }
    }
}

/// The rest of the day, still clean.
private struct SheetLow: View {
    let sheet: DaySheet

    var body: some View {
        Canvas { context, size in
            var page = Path()
            page.addLines(sheet.edge)
            page.addLine(to: CGPoint(x: size.width, y: size.height - 14))
            page.addQuadCurve(to: CGPoint(x: size.width - 14, y: size.height), control: CGPoint(x: size.width, y: size.height))
            page.addLine(to: CGPoint(x: 14, y: size.height))
            page.addQuadCurve(to: CGPoint(x: 0, y: size.height - 14), control: CGPoint(x: 0, y: size.height))
            page.closeSubpath()
            var shaded = context
            shaded.addFilter(.shadow(color: .black.opacity(0.14), radius: 6, y: 5))
            shaded.fill(page, with: .color(.white))
            for y in stride(from: Double(sheet.cut) + 74, to: Double(size.height) - 14, by: 36) {
                context.fill(Path(CGRect(x: 22, y: y, width: 216, height: 2)), with: .color(MiniPaint.hex(0xE6DCC8)))
            }
        }
    }
}

struct SecondHalfKeepsake: View {
    var body: some View {
        SheetLow(sheet: DaySheet())
            .frame(width: DaySheet.size.width, height: DaySheet.size.height)
            .offset(y: -DaySheet().cut * 0.45)
            .scaleEffect(0.62)
            .frame(width: 170, height: 190)
            .rotationEffect(.degrees(-4))
    }
}
