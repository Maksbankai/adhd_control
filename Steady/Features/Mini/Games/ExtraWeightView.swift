import SwiftData
import SwiftUI

/// 9. Co dokłada ciężaru. The feeling is real, and the body may have put extra weight on it. Six short
/// questions, then the one weight to take off first.
struct ExtraWeightView: View {
    private enum Step: Hashable {
        case ask(ExtraWeight)
        case choose
        case act(ExtraWeight)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniObjectHeight) private var height
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var questions = ExtraWeight.questions(asksAboutFood: true)
    @State private var index = 0
    @State private var weights: [ExtraWeight] = []
    @State private var chosen: ExtraWeight?
    @State private var choosing = false

    private var step: Step {
        if let chosen { return .act(chosen) }
        return choosing || index >= questions.count ? .choose : .ask(questions[index])
    }

    var body: some View {
        // The scale stays; only the words and the buttons change.
        MiniScreen(title: title, subtitle: subtitle) {
            WeightScale(weights: weights.filter { $0 != chosen })
                .frame(height: min(320, height - (choosing ? 90 : 0)))
        } footer: {
            footer
        }
        .onAppear {
            questions = ExtraWeight.questions(asksAboutFood: !ProfileStore.current(context).skipsFoodQuestions)
            env.sound.prepare()
        }
    }

    @ViewBuilder
    private var footer: some View {
        switch step {
        case .ask(let weight):
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Spacing.s)) : AnyLayout(HStackLayout(spacing: Spacing.s))
            layout {
                Button(L10n.tr("mini.yes")) { answer(weight) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.weight.yes")
                Button(L10n.tr("mini.no")) { answer(nil) }
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .accessibilityIdentifier("mini.weight.no")
            }
            // Keeps its place, so the buttons do not jump between questions.
            Button(L10n.tr("mini.weight.noFood"), action: skipFood)
                .buttonStyle(MiniLinkStyle())
                .opacity(weight == .hunger ? 1 : 0)
                .disabled(weight != .hunger)
                .accessibilityHidden(weight != .hunger)
                .accessibilityIdentifier("mini.weight.noFood")
        case .choose:
            // Three at most: more would be a list to think about.
            ForEach(weights.prefix(3)) { weight in
                Button(weight.action) {
                    env.sound.play(.good)
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { chosen = weight }
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.weight.do.\(weight.rawValue)")
            }
        case .act:
            Button(L10n.tr("mini.weight.go")) {
                flow.finish(L10n.tr("mini.weight.end"), L10n.tr("mini.weight.end.sub"), asks: false)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.weight.go")
            Button(L10n.tr("mini.weight.other")) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { chosen = nil }
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.weight.other")
        }
    }

    private func answer(_ weight: ExtraWeight?) {
        if let weight {
            env.sound.play(.thump)
            env.haptics.play(.beat)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { weights.append(weight) }
        } else {
            env.haptics.play(.tap)
        }
        next()
    }

    private func next() {
        index += 1
        guard index >= questions.count else { return }
        if weights.isEmpty {
            flow.suggestion = .exactWord
            flow.finish(L10n.tr("mini.weight.none"), L10n.tr("mini.weight.none.sub"), asks: false)
        } else {
            choosing = true
        }
    }

    /// Never asked again; Settings can turn the question back on.
    private func skipFood() {
        ProfileStore.current(context).skipsFoodQuestions = true
        try? context.save()
        questions = ExtraWeight.questions(asksAboutFood: false)
        index = 0
    }

    private var title: String {
        switch step {
        case .ask(let weight): return weight.question
        case .choose: return L10n.tr("mini.weight.choose")
        case .act(let weight): return weight.action + "."
        }
    }

    private var subtitle: String? {
        switch step {
        case .ask: return nil
        case .choose: return L10n.tr("mini.weight.choose.sub")
        case .act: return L10n.tr("mini.weight.act.sub")
        }
    }
}

/// The feeling on one side, what the body adds on the other.
struct WeightScale: View {
    var weights: [ExtraWeight] = []

    private static let size = CGSize(width: 353, height: 320)

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            let tilt = Angle.degrees(Double(weights.count) * 2.4)
            ZStack {
                post
                Beam()
                    .frame(width: 252, height: 16)
                    .rotationEffect(tilt)
                    .position(x: 176.5, y: 48)
                pan(side: -1, tilt: tilt) { HeartShape().fill(MiniPaint.pieces[0]).frame(width: 66, height: 58) }
                pan(side: 1, tilt: tilt) { stack }
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityElement()
        .accessibilityLabel(weights.isEmpty ? L10n.tr("mini.weight.scale")
                            : L10n.f("mini.weight.scale.with", weights.map(\.name).joined(separator: ", ")))
        .accessibilityIdentifier("mini.weight.scale")
    }

    private var post: some View {
        ZStack {
            Capsule().fill(MiniPaint.leafDark).frame(width: 16, height: 250).position(x: 176.5, y: 170)
            Capsule().fill(MiniPaint.leafDark).frame(width: 140, height: 20).position(x: 176.5, y: 300)
            Circle().fill(MiniPaint.paper).frame(width: 28, height: 28).position(x: 176.5, y: 48)
            Circle().fill(MiniPaint.ink).frame(width: 13, height: 13).position(x: 176.5, y: 48)
        }
    }

    /// Hangs straight down from the end of the beam, however far that is tilted.
    private func pan(side: CGFloat, tilt: Angle, @ViewBuilder load: () -> some View) -> some View {
        let reach: CGFloat = 118 * side
        let end = CGPoint(x: 176.5 + reach * CGFloat(cos(tilt.radians)), y: 48 + reach * CGFloat(sin(tilt.radians)))
        return VStack(spacing: 0) {
            load().frame(width: 110, height: 128, alignment: .bottom)
            Capsule().fill(MiniPaint.ink).frame(width: 108, height: 13)
        }
        .background(alignment: .top) {
            Path { path in
                path.move(to: CGPoint(x: 55, y: 0))
                path.addLine(to: CGPoint(x: 6, y: 130))
                path.move(to: CGPoint(x: 55, y: 0))
                path.addLine(to: CGPoint(x: 104, y: 130))
            }
            .stroke(MiniPaint.ink.opacity(0.45), lineWidth: 3)
            .frame(width: 110, height: 141)
        }
        .position(x: end.x, y: end.y + 70)
    }

    private var stack: some View {
        VStack(spacing: 2) {
            ForEach(weights.reversed()) { weight in
                Text(weight.name)
                    .font(.custom("Nunito-Bold", fixedSize: 12))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .frame(width: 96, height: 19)
                    .background(MiniPaint.weights[ExtraWeight.allCases.firstIndex(of: weight)! % MiniPaint.weights.count],
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .transition(.asymmetric(insertion: .offset(y: -160).combined(with: .opacity),
                                            removal: .offset(x: 90, y: -60).combined(with: .opacity)))
            }
        }
    }

    private struct Beam: View {
        var body: some View { Capsule().fill(MiniPaint.ink) }
    }
}

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        // Drawn in a box of 100 × 88.
        Path(svg: "M50 88C20 64 0 46 0 25C0 9 12 0 26 0C37 0 45 6 50 15C55 6 63 0 74 0C88 0 100 9 100 25C100 46 80 64 50 88Z")
            .applying(CGAffineTransform(scaleX: rect.width / 100, y: rect.height / 88))
            .offsetBy(dx: rect.minX, dy: rect.minY)
    }
}
