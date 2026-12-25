import SwiftUI

/// "The same" or "worse": something else, that needs no thinking. "The same" looks different every time,
/// so it never turns into a form to click through: two things to pick up, a sack to reach into,
/// or one small thing away from the phone.
struct MiniOtherView: View {
    let worse: Bool
    let look: MiniFlow.OtherLook
    let onClose: () -> Void

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    /// What came out of the sack.
    @State private var drawn: MiniGameID?
    @State private var reaches = 0
    /// How far the thing away from the phone has gone in the picture.
    @State private var sips = 0

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        switch look {
        case .things: things
        case .sack: sack
        case .away: away
        }
    }

    // MARK: Two things

    private var things: some View {
        MiniScreen(title: L10n.tr(flow.otherTitle), subtitle: L10n.tr(worse ? "mini.worse.subtitle" : "mini.same.things.sub")) {
            ThingsToPick(games: flow.offers) { flow.play($0) }
        } footer: {
            if worse {
                Button(L10n.tr("mini.talk")) {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.talk")
                Button(L10n.tr("mini.enough")) { flow.showPeopleAndPlan() }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.enough")
            } else {
                Button(L10n.tr("mini.enough"), action: onClose)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.enough")
            }
        }
    }

    // MARK: Sack

    private var sack: some View {
        MiniScreen(title: drawn.map { MiniCatalog.game($0).name } ?? L10n.tr(flow.otherTitle),
                   subtitle: drawn.map { MiniCatalog.game($0).duration } ?? L10n.tr("mini.same.sack.sub"), fixed: true) {
            VStack(spacing: -18) {
                ZStack {
                    if let drawn {
                        ThingOnBlob(game: drawn, side: 210, seed: reaches)
                            .id(reaches)
                            .transition(calm ? .opacity : .asymmetric(
                                insertion: .scale(scale: 0.15, anchor: .bottom).combined(with: .offset(y: 120)),
                                removal: .scale(scale: 0.15, anchor: .bottom).combined(with: .opacity)))
                    }
                }
                .frame(height: 210)
                Button(action: reach) {
                    SackDrawing(isOpen: drawn != nil)
                        .frame(width: 210, height: 200)
                        .keyframeAnimator(initialValue: 0.0, trigger: reaches) { content, angle in
                            content.rotationEffect(.degrees(angle), anchor: .bottom)
                        } keyframes: { _ in
                            KeyframeTrack {
                                CubicKeyframe(calm ? 0 : -7, duration: 0.09)
                                CubicKeyframe(calm ? 0 : 8, duration: 0.11)
                                CubicKeyframe(calm ? 0 : -4, duration: 0.1)
                                SpringKeyframe(0, duration: 0.3)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(L10n.tr("mini.sack.reach"))
                .accessibilityIdentifier("mini.sack")
            }
            .scaleEffect(min(1, height / 400))
            .frame(height: min(400, height))
        } footer: {
            if let drawn {
                Button(L10n.tr("mini.sack.take")) { flow.play(drawn) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.sack.take")
                Button(L10n.tr("mini.sack.again"), action: reach)
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.sack.again")
            } else {
                Button(L10n.tr("mini.sack.reach"), action: reach)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.sack.reach")
                Button(L10n.tr("mini.enough"), action: onClose)
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.enough")
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: reaches)
    }

    private func reach() {
        withAnimation(calm ? nil : .spring(response: 0.5, dampingFraction: 0.62)) {
            // First what was already chosen for this visit.
            drawn = flow.offers.indices.contains(reaches) ? flow.offers[reaches] : flow.nextOffer()
            reaches += 1
        }
    }

    // MARK: Away from the phone

    private var away: some View {
        let thing = AwayThing.allCases.first { flow.otherTitle.hasSuffix($0.rawValue) } ?? .water
        return MiniScreen(title: L10n.tr("mini.away.\(thing)"), subtitle: L10n.tr("mini.away.\(thing).sub")) {
            Button {
                withAnimation(calm ? nil : .spring(response: 0.6, dampingFraction: 0.75)) {
                    sips = sips >= thing.steps ? 0 : sips + 1
                }
            } label: {
                AwayDrawing(thing: thing, progress: Double(sips) / Double(thing.steps))
                    .frame(width: 260, height: min(300, height))
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityHidden(true)
        } footer: {
            Button(L10n.tr("mini.away.done")) { flow.doneAway() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.away.done")
            Button(L10n.tr("mini.away.here")) { flow.showThings() }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.away.here")
        }
        .sensoryFeedback(.selection, trigger: sips)
    }
}

/// The things of two activities lying about, each on its own patch of colour. Not a list: nothing is lined up.
struct ThingsToPick: View {
    let games: [MiniGameID]
    let onPick: (MiniGameID) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var landed = false

    private static let places: [(x: CGFloat, y: CGFloat, tilt: Double)] = [(0.27, 0, -4), (0.73, 1, 5)]
    private static let nameHeight: CGFloat = 46

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: Spacing.l) {
                ForEach(games, id: \.self) { game in thing(game, side: 170, index: 0) }
            }
        } else {
            let tall = min(410, height)
            GeometryReader { geo in
                let side = min(geo.size.width * 0.54, tall * 0.5)
                ForEach(Array(games.prefix(2).enumerated()), id: \.element) { index, game in
                    let place = Self.places[index]
                    let whole = side + Self.nameHeight
                    thing(game, side: side, index: index)
                        .rotationEffect(.degrees(landed || calm ? 0 : place.tilt * 6))
                        .scaleEffect(landed || calm ? 1 : 0.5)
                        .opacity(landed || calm ? 1 : 0)
                        .animation(calm ? nil : .spring(response: 0.55, dampingFraction: 0.66).delay(0.12 + 0.12 * Double(index)),
                                   value: landed)
                        .position(x: geo.size.width * place.x, y: whole / 2 + (tall - whole) * place.y)
                }
            }
            .frame(height: tall)
            .onAppear { landed = true }
        }
    }

    private var calm: Bool { reduceMotion || sensoryMode }

    private func thing(_ game: MiniGameID, side: CGFloat, index: Int) -> some View {
        Button { onPick(game) } label: {
            VStack(spacing: 2) {
                ThingOnBlob(game: game, side: side, seed: index + game.rawValue.count)
                    .rotationEffect(.degrees(Self.places[index].tilt))
                Text(MiniCatalog.game(game).name)
                    .font(TextRole.pally(.bold, 19, .headline))
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : side * 0.94,
                           minHeight: Self.nameHeight - 2, alignment: .top)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(MiniCatalog.game(game).name)
        .accessibilityIdentifier("mini.offer")
    }
}

/// The object of an activity on a patch of its colour. Every patch has a shape of its own.
struct ThingOnBlob: View {
    let game: MiniGameID
    let side: CGFloat
    let seed: Int

    var body: some View {
        let colours = MiniCatalog.game(game).colours
        ZStack {
            Blob(seed: seed)
                .fill(LinearGradient(colors: [.white.opacity(0.85), MiniPaint.hex(colours.bottom)], startPoint: .top, endPoint: .bottom))
                .overlay { Blob(seed: seed).stroke(MiniPaint.hex(colours.top), lineWidth: 3) }
            // Drawn at its own size, then made to fit.
            MiniKeepsake(game: game)
                .frame(width: 280, height: 260)
                .scaleEffect(side * 0.66 / 280)
                .frame(width: side * 0.66, height: side * 0.62)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// A soft uneven shape, different for every seed.
struct Blob: Shape {
    let seed: Int

    func path(in rect: CGRect) -> Path {
        let count = 7
        let points = (0..<count).map { i -> CGPoint in
            let angle = Double(i) / Double(count) * 2 * .pi + Double(seed) * 0.7
            let reach = 0.92 + 0.08 * sin(Double(seed + 1) * 2.3 + Double(i) * 2.1)
            return CGPoint(x: rect.midX + cos(angle) * reach * rect.width / 2,
                           y: rect.midY + sin(angle) * reach * rect.height / 2)
        }
        func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        var path = Path()
        path.move(to: middle(points[count - 1], points[0]))
        for i in 0..<count {
            path.addQuadCurve(to: middle(points[i], points[(i + 1) % count]), control: points[i])
        }
        path.closeSubpath()
        return path
    }
}

/// A cloth sack, tied or open.
struct SackDrawing: View {
    let isOpen: Bool

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 210, y: size.height / 200)
            let cloth = MiniPaint.hex(0xE7A96B), shade = MiniPaint.hex(0xC98548), cord = MiniPaint.hex(0x7A4B24)
            context.fill(Path(ellipseIn: CGRect(x: 22, y: 180, width: 166, height: 18)), with: .color(.black.opacity(0.1)))
            var body = Path()
            body.move(to: CGPoint(x: 70, y: 62))
            body.addCurve(to: CGPoint(x: 40, y: 188), control1: CGPoint(x: 20, y: 92), control2: CGPoint(x: 6, y: 164))
            body.addQuadCurve(to: CGPoint(x: 170, y: 188), control: CGPoint(x: 105, y: 200))
            body.addCurve(to: CGPoint(x: 140, y: 62), control1: CGPoint(x: 204, y: 164), control2: CGPoint(x: 190, y: 92))
            body.closeSubpath()
            context.fill(body, with: .linearGradient(Gradient(colors: [cloth, shade]), startPoint: CGPoint(x: 60, y: 60), endPoint: CGPoint(x: 170, y: 200)))
            if isOpen {
                context.fill(Path(ellipseIn: CGRect(x: 50, y: 40, width: 110, height: 38)), with: .color(shade))
                context.fill(Path(ellipseIn: CGRect(x: 60, y: 46, width: 90, height: 26)), with: .color(cord))
            } else {
                var ears = Path()
                ears.move(to: CGPoint(x: 80, y: 62))
                ears.addQuadCurve(to: CGPoint(x: 60, y: 18), control: CGPoint(x: 78, y: 40))
                ears.addQuadCurve(to: CGPoint(x: 88, y: 28), control: CGPoint(x: 76, y: 14))
                ears.addQuadCurve(to: CGPoint(x: 122, y: 26), control: CGPoint(x: 106, y: 8))
                ears.addQuadCurve(to: CGPoint(x: 150, y: 20), control: CGPoint(x: 134, y: 14))
                ears.addQuadCurve(to: CGPoint(x: 130, y: 62), control: CGPoint(x: 132, y: 40))
                ears.closeSubpath()
                context.fill(ears, with: .color(cloth))
                context.fill(Path(roundedRect: CGRect(x: 68, y: 56, width: 74, height: 13), cornerRadius: 6.5), with: .color(cord))
            }
            for (from, to, bend) in [(66.0, 50.0, 40.0), (104, 100, 92), (142, 158, 168)] {
                var fold = Path()
                fold.move(to: CGPoint(x: from, y: 84))
                fold.addQuadCurve(to: CGPoint(x: to, y: 150), control: CGPoint(x: bend, y: 116))
                context.stroke(fold, with: .color(shade.opacity(0.7)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
            // A patch, sewn on by hand.
            var patch = context
            patch.translateBy(x: 122, y: 138)
            patch.rotate(by: .degrees(-9))
            patch.fill(Path(roundedRect: CGRect(x: -18, y: -16, width: 36, height: 32), cornerRadius: 6), with: .color(MiniPaint.hex(0xFFD98A)))
            patch.stroke(Path(roundedRect: CGRect(x: -13, y: -11, width: 26, height: 22), cornerRadius: 4), with: .color(cord.opacity(0.7)),
                         style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [4, 5]))
        }
    }
}

/// Small things that need no phone.
enum AwayThing: String, CaseIterable {
    case water, window, door

    /// Taps that carry the picture to its end. They are only for fun.
    var steps: Int { self == .water ? 3 : 1 }
}

struct AwayDrawing: View, Animatable {
    let thing: AwayThing
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 260, size.height / 300)
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            switch thing {
            case .water: Self.water(context, progress)
            case .window: Self.window(context, progress)
            case .door: Self.door(context, progress)
            }
        }
    }

    private static func water(_ context: GraphicsContext, _ progress: Double) {
        var glass = Path()
        glass.move(to: CGPoint(x: -74, y: -130))
        glass.addLine(to: CGPoint(x: 74, y: -130))
        glass.addLine(to: CGPoint(x: 58, y: 130))
        glass.addLine(to: CGPoint(x: -58, y: 130))
        glass.closeSubpath()
        context.fill(glass, with: .color(.white.opacity(0.65)))
        var inside = context
        inside.clip(to: glass)
        let top = -84 + 200 * progress
        inside.fill(Path(CGRect(x: -80, y: top, width: 160, height: 300)),
                    with: .linearGradient(Gradient(colors: [MiniPaint.hex(0xA9DDF5), MiniPaint.hex(0x5DB4E6)]),
                                          startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: 130)))
        inside.fill(Path(ellipseIn: CGRect(x: -74, y: top - 9, width: 148, height: 18)), with: .color(MiniPaint.hex(0xD3EFFB)))
        inside.fill(Path(roundedRect: CGRect(x: -52, y: -116, width: 10, height: 210), cornerRadius: 5), with: .color(.white.opacity(0.75)))
        // Three marks: one for each sip.
        for sip in 0..<3 {
            let isGone = progress * 3 > Double(sip) + 0.5
            context.fill(Path(ellipseIn: CGRect(x: 92, y: -88 + Double(sip) * 40, width: 18, height: 18)),
                         with: .color(isGone ? MiniPaint.hex(0x5DB4E6) : .white.opacity(0.8)))
        }
        context.stroke(glass, with: .color(MiniPaint.ink), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
    }

    private static func window(_ context: GraphicsContext, _ progress: Double) {
        let hole = CGRect(x: -92, y: -124, width: 184, height: 220)
        context.fill(Path(roundedRect: hole.insetBy(dx: -14, dy: -14), cornerRadius: 18), with: .color(.white))
        var view = context
        view.clip(to: Path(roundedRect: hole, cornerRadius: 8))
        view.fill(Path(hole), with: .linearGradient(Gradient(colors: [MiniPaint.hex(0x8CCBF2), MiniPaint.hex(0xE4F5FC)]),
                                                    startPoint: CGPoint(x: 0, y: hole.minY), endPoint: CGPoint(x: 0, y: hole.maxY)))
        view.fill(Path(ellipseIn: CGRect(x: 20, y: -100, width: 44, height: 44)), with: .color(MiniPaint.hex(0xFFD54A)))
        for (x, y, r) in [(-54.0, -58.0, 17.0), (-34, -66, 22), (-12, -57, 16)] {
            view.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.white))
        }
        view.fill(Path(ellipseIn: CGRect(x: -150, y: 40, width: 220, height: 160)), with: .color(MiniPaint.hex(0x7DBE7A)))
        view.fill(Path(ellipseIn: CGRect(x: -20, y: 56, width: 220, height: 160)), with: .color(MiniPaint.hex(0x5FA567)))
        // Two wings on their hinges.
        let width = 92 * (1 - 0.72 * progress)
        for side in [-1.0, 1.0] {
            let wing = CGRect(x: side < 0 ? hole.minX : hole.maxX - width, y: hole.minY, width: width, height: hole.height)
            context.fill(Path(wing), with: .color(MiniPaint.hex(0xDDF1FA).opacity(0.55)))
            context.stroke(Path(wing), with: .color(.white), lineWidth: 9)
            context.fill(Path(roundedRect: CGRect(x: side < 0 ? wing.maxX - 8 : wing.minX, y: -26, width: 8, height: 28), cornerRadius: 4),
                         with: .color(MiniPaint.hex(0xC79A5B)))
        }
        context.fill(Path(roundedRect: CGRect(x: -122, y: 106, width: 244, height: 18), cornerRadius: 9), with: .color(MiniPaint.hex(0xE8D3B4)))
        // Air coming in.
        for (i, y) in [-60.0, -10, 40].enumerated() {
            var air = Path()
            air.move(to: CGPoint(x: -46, y: y))
            air.addCurve(to: CGPoint(x: 54, y: y + 4), control1: CGPoint(x: -14, y: y - 22), control2: CGPoint(x: 20, y: y + 26))
            context.stroke(air.trimmedPath(from: 0, to: max(0, progress * 1.4 - Double(i) * 0.2)), with: .color(.white.opacity(0.9)),
                           style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
    }

    private static func door(_ context: GraphicsContext, _ progress: Double) {
        let hole = CGRect(x: -74, y: -130, width: 148, height: 256)
        context.fill(Path(roundedRect: hole.insetBy(dx: -14, dy: -14), cornerRadius: 14), with: .color(.white))
        context.fill(Path(hole), with: .linearGradient(Gradient(colors: [MiniPaint.hex(0xFFF1C4), MiniPaint.hex(0xFFD98A)]),
                                                       startPoint: CGPoint(x: 0, y: hole.minY), endPoint: CGPoint(x: 0, y: hole.maxY)))
        // Something to walk to: an armchair in the light.
        context.fill(Path(roundedRect: CGRect(x: -20, y: 24, width: 74, height: 66), cornerRadius: 18), with: .color(MiniPaint.hex(0x4FA79A)))
        context.fill(Path(roundedRect: CGRect(x: -30, y: 58, width: 94, height: 40), cornerRadius: 14), with: .color(MiniPaint.hex(0x3B8F83)))
        context.fill(Path(CGRect(x: hole.minX, y: 98, width: hole.width, height: 28)), with: .color(MiniPaint.hex(0xE0B36C)))
        // The leaf turns on its left side.
        let width: CGFloat = hole.width * CGFloat(1 - 0.74 * progress), drop: CGFloat = 20 * CGFloat(progress)
        var leaf = Path()
        leaf.move(to: CGPoint(x: hole.minX, y: hole.minY))
        leaf.addLine(to: CGPoint(x: hole.minX + width, y: hole.minY + drop))
        leaf.addLine(to: CGPoint(x: hole.minX + width, y: hole.maxY + drop * 0.7))
        leaf.addLine(to: CGPoint(x: hole.minX, y: hole.maxY))
        leaf.closeSubpath()
        context.fill(leaf, with: .linearGradient(Gradient(colors: [MiniPaint.hex(0xD98A5A), MiniPaint.hex(0xC47244)]),
                                                 startPoint: CGPoint(x: hole.minX, y: 0), endPoint: CGPoint(x: hole.minX + width, y: 0)))
        for y in [-104.0, 8] {
            context.fill(Path(roundedRect: CGRect(x: hole.minX + width * 0.16, y: y + drop * 0.5, width: width * 0.62, height: 88), cornerRadius: 8),
                         with: .color(MiniPaint.hex(0xB4653A).opacity(0.55)))
        }
        context.fill(Path(ellipseIn: CGRect(x: hole.minX + width * 0.84 - 7, y: drop * 0.6 - 10, width: 14, height: 14)),
                     with: .color(MiniPaint.hex(0xFFD98A)))
    }
}

#Preview {
    HStack { ForEach(AwayThing.allCases, id: \.self) { AwayDrawing(thing: $0, progress: 1).frame(width: 120, height: 140) } }
}
