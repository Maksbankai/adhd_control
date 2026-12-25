import SwiftData
import SwiftUI

/// 29. Zostań przy dobrym. An almost empty picture. Where the finger rests, a question about the senses comes up,
/// and every answer draws its own part, so the picture is this moment and nobody else's.
struct StayGoodView: View {
    private enum Step: Hashable {
        case look, question(Int), end, album
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Query(sort: \GoodMoment.createdAt, order: .reverse) private var moments: [GoodMoment]
    @State private var step = Step.look
    @State private var picture = MomentPicture()
    /// The bright place under the finger.
    @State private var held: Int?
    @State private var gauge: CGFloat = 0
    @State private var page = 0
    @State private var isSaved = false

    /// How long the finger rests before the question comes.
    static let rest = 1.3

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: stage) { stage in
            switch stage {
            case .album: album
            // One picture through the whole activity: only the words around it change.
            default: canvas
            }
        }
        .onAppear { env.sound.prepare() }
        .onChange(of: picture.count > 0 && !isSaved) { _, risk in flow.draftAtRisk = risk }
        .task(id: held) {
            guard let held else { return }
            withAnimation(calm ? nil : .linear(duration: Self.rest)) { gauge = 1 }
            try? await Task.sleep(for: .seconds(Self.rest))
            guard !Task.isCancelled, step == .look else { return }
            env.haptics.play(.tap)
            self.held = nil
            step = .question(held)
        }
    }

    private var stage: Step { step == .album ? .album : .look }

    // MARK: The picture

    private var title: String {
        switch step {
        case .question(let index): return L10n.tr("mini.good.\(MomentPicture.questions[index])")
        case .end: return picture.summary
        default: return L10n.tr(picture.count == 0 ? "mini.good.think" : "mini.good.next")
        }
    }

    private var subtitle: String {
        switch step {
        case .question: return L10n.tr("mini.good.first")
        case .end: return L10n.tr("mini.good.saved")
        default: return L10n.tr("mini.good.hold")
        }
    }

    private var canvas: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            MomentView(picture: picture, showsPlaces: step == .look, isAsking: true, held: held, gauge: gauge) { place in
                guard place != held, place == nil || step == .look else { return }
                withAnimation(calm ? nil : .easeOut(duration: 0.2)) { gauge = 0 }
                held = place
            } onOpen: { step = .question($0) }
                .frame(height: min(400, max(260, height * 0.86)))
        } footer: {
            switch step {
            case .question(let index):
                ChipLayout {
                    ForEach(0..<MomentPicture.answers, id: \.self) { answer in
                        Button(L10n.tr(MomentPicture.answerKey(index, answer))) { choose(index, answer) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.good.answer.\(answer)")
                    }
                }
            case .end:
                Button(L10n.tr("common.done")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.done")
                if moments.count > 1 { albumLink }
            default:
                Button(L10n.tr("mini.good.show")) {
                    if let next = picture.next { step = .question(next) }
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.good.show")
                if picture.count > 0 {
                    Button(L10n.tr("mini.good.enough"), action: finish)
                        .buttonStyle(MiniLinkStyle())
                        .accessibilityIdentifier("mini.good.enough")
                } else {
                    Button(L10n.tr("mini.good.none")) {
                        flow.finish(L10n.tr("mini.good.none.end"), L10n.tr("mini.good.none.end.sub"), asks: false)
                    }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.good.none")
                    if !moments.isEmpty { albumLink }
                }
            }
        }
    }

    private var albumLink: some View {
        Button(L10n.tr("mini.good.album")) {
            page = 0
            step = .album
        }
        .buttonStyle(MiniLinkStyle())
        .accessibilityIdentifier("mini.good.album")
    }

    private func choose(_ question: Int, _ answer: Int) {
        env.sound.play(.click)
        env.haptics.play(.tap)
        gauge = 0
        withAnimation(calm ? .easeOut(duration: 0.25) : .spring(response: 0.7, dampingFraction: 0.75)) {
            picture.chosen[question] = answer
        }
        if picture.isComplete { finish() } else { step = .look }
    }

    private func finish() {
        env.sound.play(.good)
        context.insert(GoodMoment(picture))
        isSaved = true
        try? context.save()
        step = .end
    }

    // MARK: Moments from before

    @ViewBuilder
    private var album: some View {
        let index = min(page, max(0, moments.count - 1))
        if moments.indices.contains(index) {
            let moment = moments[index]
            MiniScreen(title: moment.picture.summary, subtitle: MiniTime.when(moment.createdAt).capitalizedFirst) {
                MomentView(picture: moment.picture)
                    .frame(height: min(400, max(260, height * 0.86)))
                    .id(moment.id)
                    .transition(.opacity)
            } footer: {
                if moments.count > 1 {
                    Button(L10n.tr("mini.good.nextOne")) {
                        withAnimation(.easeInOut(duration: 0.3)) { page = (index + 1) % moments.count }
                    }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.good.nextOne")
                } else {
                    Button(L10n.tr("common.done")) { env.closeMini() }
                        .buttonStyle(PillButtonStyle(kind: .primary))
                        .accessibilityIdentifier("mini.done")
                }
                Button(L10n.tr("mini.good.delete")) {
                    let isLast = moments.count == 1
                    context.delete(moment)
                    try? context.save()
                    if isLast { step = isSaved ? .end : .look }
                }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.good.delete")
            }
        }
    }
}

/// The picture of one good moment. Sky and hills take their colours from the light; sound, touch and company
/// draw themselves where their question was.
struct MomentView: View {
    let picture: MomentPicture
    /// Bright places for the questions still to come.
    var showsPlaces = false
    /// A kept moment has no more questions: places without an answer stay empty.
    var isAsking = false
    var held: Int?
    var gauge: CGFloat = 0
    var onHold: (Int?) -> Void = { _ in }
    var onOpen: (Int) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    private static let size = CGSize(width: 361, height: 404)
    /// Where every question lives, in the picture's own points.
    private static let places = [CGPoint(x: 76, y: 88), CGPoint(x: 284, y: 120), CGPoint(x: 96, y: 310), CGPoint(x: 276, y: 300)]

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            ZStack(alignment: .topLeading) {
                MomentScene(light: picture.chosen[0]).transition(.opacity).id("scene-\(picture.chosen[0] ?? -1)")
                ForEach(0..<4, id: \.self) { index in
                    if let answer = picture.chosen[index] {
                        MomentPart(question: index, answer: answer)
                            .transition(arrival(index))
                    } else if isAsking {
                        place(index)
                    }
                }
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { onHold(question(at: $0.location)) }
                .onEnded { _ in onHold(nil) }, isEnabled: showsPlaces)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityElement(children: showsPlaces ? .contain : .ignore)
        .accessibilityLabel(picture.summary.isEmpty ? L10n.tr("mini.good.picture") : picture.summary)
        .accessibilityIdentifier("mini.good.picture")
    }

    /// Grows out of the place where the question was.
    private func arrival(_ index: Int) -> AnyTransition {
        guard !reduceMotion, !sensoryMode else { return .opacity }
        let anchor = UnitPoint(x: Self.places[index].x / Self.size.width, y: Self.places[index].y / Self.size.height)
        return .scale(scale: 0.2, anchor: anchor).combined(with: .opacity)
    }

    private func question(at point: CGPoint) -> Int? {
        (0..<4).first { picture.chosen[$0] == nil && hypot(point.x - Self.places[$0].x, point.y - Self.places[$0].y) < 82 }
    }

    private func place(_ index: Int) -> some View {
        ZStack {
            Circle().fill(.white.opacity(0.4)).frame(width: 150, height: 150)
            Circle().fill(.white.opacity(0.55)).frame(width: 116, height: 116)
            if showsPlaces {
                Circle().trim(from: 0, to: held == index ? gauge : 0)
                    .stroke(MiniPaint.ink, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 68, height: 68)
                Circle().fill(MiniPaint.ink).frame(width: 16, height: 16)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(L10n.tr("mini.good.\(MomentPicture.questions[index])"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen(index) }
        .accessibilityHidden(!showsPlaces)
        .accessibilityIdentifier("mini.good.place.\(index)")
        // Last, so VoiceOver frames the circle and not the whole picture.
        .position(Self.places[index])
    }
}

/// Sky and two hills. Golden, bright, half-dark, or pale before the first answer.
private struct MomentScene: View {
    let light: Int?

    private static let colours: [[UInt32]] = [[0xF2C9A0, 0xFBE6CC, 0xD9A98A, 0x9DB59A], [0xFFB95E, 0xFFE7BE, 0xF2935C, 0x5E9E78],
                                              [0x5DB8F0, 0xD3F0FF, 0xF0B35A, 0x4FAE6B], [0x3B3470, 0xE58A7B, 0x5A4A86, 0x2F5563]]

    var body: some View {
        let colours = Self.colours[light.map { $0 + 1 } ?? 0].map { MiniPaint.hex($0) }
        ZStack {
            LinearGradient(colors: [colours[0], colours[1]], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6))
            Path(svg: "M-16 230Q94 110 204 222Q294 140 377 214L377 410L-16 410Z").fill(colours[2])
            Path(svg: "M-16 252Q174 204 377 262L377 410L-16 410Z").fill(colours[3])
        }
    }
}

/// What one answer draws.
private struct MomentPart: View {
    let question: Int
    let answer: Int

    var body: some View {
        Canvas { context, _ in
            switch (question, answer) {
            case (0, 0):
                Self.disc(context, 76, 92, 44, 0xFFF6DA)
                for ray in 0..<10 {
                    let angle = Double(ray) / 10 * 2 * .pi
                    Self.line(context, [(76 + cos(angle) * 54, 92 + sin(angle) * 54), (76 + cos(angle) * 70, 92 + sin(angle) * 70)], 0xFFF3A8, 7)
                }
            case (0, 1):
                Self.disc(context, 76, 92, 34, 0xFFF3A8)
            case (0, _):
                Self.disc(context, 76, 92, 24, 0xFFF6DA)
                for star in 0..<14 {
                    Self.disc(context, Double((star * 97 + 31) % 340) + 10, Double((star * 53 + 17) % 120) + 16, 2.4, 0xFFFFFF)
                }
            case (1, 0):
                for wave in 0..<3 {
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: 244 + wave * 42, y: 108 + wave % 2 * 8), radius: CGFloat(13 + wave * 3),
                               startAngle: .degrees(27), endAngle: .degrees(153), clockwise: false)
                    context.stroke(arc, with: .color(.white), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
            case (1, 1):
                Self.line(context, [(222, 122), (344, 122)], 0xFFFFFF, 8)
            case (1, _):
                for note in 0..<3 {
                    let x = 230.0 + Double(note) * 44, y = 134.0 - Double(note) * 14
                    Self.disc(context, x, y, 11, 0xFFFFFF)
                    Self.line(context, [(x + 9, y), (x + 9, y - 38), (x + 24, y - 30)], 0xFFFFFF, 6)
                }
            case (2, 0):
                context.fill(Path(roundedRect: CGRect(x: 58, y: 276, width: 62, height: 72), cornerRadius: 14), with: .color(.white))
                var handle = Path()
                handle.addArc(center: CGPoint(x: 122, y: 310), radius: 16, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
                context.stroke(handle, with: .color(.white), lineWidth: 9)
                for steam in 0..<2 {
                    let x = 78.0 + Double(steam) * 22
                    Self.line(context, [(x, 264), (x + 6, 250), (x, 236)], 0xFFFFFF, 6)
                }
            case (2, 1):
                for blade in 0..<22 {
                    let x = 12.0 + Double(blade) * 8, lean = Double((blade * 37) % 26) - 13, tall = 40.0 + Double((blade * 23) % 60)
                    Self.line(context, [(x, 380), (x + lean, 380 - tall)], blade % 3 == 0 ? 0xD7F2B0 : 0x8FD08A, 6)
                }
            case (2, _):
                Self.line(context, [(8, 386), (96, 318)], 0xFFDCC0, 34)
                Self.line(context, [(180, 386), (102, 312)], 0xC98A5E, 34)
            case (3, 0):
                Self.person(context, 246, body: 0x3E63C8, skin: 0xFFDCC0, hair: 0x3A2430)
                Self.person(context, 306, body: 0xF0B53A, skin: 0xE8B88F, hair: 0x8A4A2A)
            case (3, 1):
                Self.person(context, 276, body: 0x7A4FD0, skin: 0xFFDCC0, hair: 0x3A2430)
            default:
                context.fill(Path(roundedRect: CGRect(x: 230, y: 316, width: 88, height: 50), cornerRadius: 24), with: .color(MiniPaint.hex(0x8A5A3C)))
                Self.disc(context, 314, 304, 25, 0x8A5A3C)
                Self.line(context, [(300, 290), (296, 268)], 0x8A5A3C, 13)
                Self.line(context, [(324, 288), (330, 268)], 0x8A5A3C, 13)
                Self.line(context, [(234, 330), (216, 304)], 0x8A5A3C, 11)
                Self.disc(context, 322, 302, 3.5, 0x2B2416)
                Self.disc(context, 336, 310, 4.5, 0x2B2416)
            }
        }
    }

    private static func disc(_ context: GraphicsContext, _ x: Double, _ y: Double, _ radius: Double, _ colour: UInt32) {
        context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)),
                     with: .color(MiniPaint.hex(colour)))
    }

    private static func line(_ context: GraphicsContext, _ points: [(Double, Double)], _ colour: UInt32, _ width: CGFloat) {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        context.stroke(path, with: .color(MiniPaint.hex(colour)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private static func person(_ context: GraphicsContext, _ x: Double, body: UInt32, skin: UInt32, hair: UInt32) {
        context.fill(Path(roundedRect: CGRect(x: x - 24, y: 296, width: 48, height: 82), cornerRadius: 20), with: .color(MiniPaint.hex(body)))
        disc(context, x, 276, 20, skin)
        var cap = Path()
        cap.addArc(center: CGPoint(x: x, y: 272), radius: 21, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        cap.closeSubpath()
        context.fill(cap, with: .color(MiniPaint.hex(hair)))
    }
}
