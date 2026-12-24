import SwiftUI

/// 11. Kamera. The person's own story, one sentence at a time: would a camera have caught it, or did the head
/// add it? Thoughts are not called lies, they are from another film. Nothing written here is kept.
struct CameraView: View {
    private enum Step: Hashable {
        case write, film
        case sort(Int)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var step = Step.write
    @State private var text = ""
    @State private var story: [String] = []
    @State private var facts: [String] = []
    @State private var pull: CGFloat = 0
    @FocusState private var focused: Bool

    private static let far: CGFloat = 90
    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .write: write
            case .sort(let index): sort(index)
            case .film: film
            }
        }
        .onAppear { env.sound.prepare() }
        .onChange(of: text.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
    }

    private var write: some View {
        let ready = !CameraStory.sentences(from: text).isEmpty
        return MiniScreen(title: L10n.tr("mini.camera.title"), subtitle: L10n.tr("mini.camera.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.camera.placeholder"), text: $text,
                      lines: typeSize.isAccessibilitySize ? 3...8 : 5...12, identifier: "mini.camera.text", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.camera.start")) {
                focused = false
                story = CameraStory.sentences(from: text)
                facts = []
                step = .sort(0)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(!ready)
            .opacity(ready ? 1 : 0.5)
            .accessibilityIdentifier("mini.camera.start")
            HarmLink()
        }
    }

    // MARK: One sentence

    private func sort(_ index: Int) -> some View {
        MiniScreen(title: L10n.tr(index == 0 ? "mini.camera.ask" : "mini.camera.ask.next"),
                   subtitle: L10n.tr("mini.camera.ask.sub"), fixed: true) {
            Viewfinder(words: story.indices.contains(index) ? story[index] : "", count: index + 1, of: story.count)
                .offset(x: pull)
                .rotationEffect(.degrees(calm ? 0 : Double(pull) / 22), anchor: .bottom)
                .gesture(DragGesture(minimumDistance: 12)
                    .onChanged { pull = $0.translation.width }
                    .onEnded { value in
                        if abs(value.translation.width) > Self.far {
                            put(index, isFact: value.translation.width > 0)
                        } else {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { pull = 0 }
                        }
                    })
        } footer: {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Spacing.s)) : AnyLayout(HStackLayout(spacing: Spacing.s))
            layout {
                Button(L10n.tr("mini.camera.head")) { put(index, isFact: false) }
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .accessibilityIdentifier("mini.camera.head")
                Button(L10n.tr("mini.camera.fact")) { put(index, isFact: true) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.camera.fact")
            }
            HarmLink()
        }
    }

    private func put(_ index: Int, isFact: Bool) {
        guard step == .sort(index) else { return }
        env.sound.play(.click)
        env.haptics.play(.tap)
        if isFact { facts.append(story[index]) }
        // The card is on its way out already; the next one starts in the middle.
        step = index + 1 < story.count ? .sort(index + 1) : .film
        pull = 0
    }

    // MARK: Film

    private var film: some View {
        MiniScreen(title: L10n.tr(facts.isEmpty ? "mini.camera.film.none" : "mini.camera.film"), subtitle: filmLine) {
            FilmStrip(frames: facts)
        } footer: {
            Button(L10n.tr("common.done")) {
                flow.finish(L10n.tr("mini.camera.end"), L10n.tr("mini.camera.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.camera.done")
            HarmLink()
        }
    }

    private var filmLine: String {
        if facts.isEmpty { return L10n.tr("mini.camera.film.none.sub") }
        return L10n.tr(facts.count == story.count ? "mini.camera.film.all" : "mini.camera.film.some")
    }
}

/// What the camera sees: the sentence between four corners.
struct Viewfinder: View {
    var words = ""
    var count = 1
    var of = 1

    var body: some View {
        Text(words)
            .font(TextRole.pally(.bold, 24, .title2))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.5)
            .privacySensitive()
            .padding(Spacing.xl)
            .frame(maxWidth: .infinity, minHeight: 230)
            .background(MiniPaint.lens, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay { Corners().stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 4, lineCap: .round)).padding(20) }
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 6) {
                    Circle().fill(MiniPaint.record).frame(width: 11, height: 11)
                    if of > 1 {
                        Text("\(count)/\(of)")
                            .font(.custom("Nunito-Bold", fixedSize: 14))
                            .foregroundStyle(.white)
                    }
                }
                .padding(32)
                .accessibilityHidden(true)
            }
            .shadow(color: .black.opacity(0.18), radius: 16, y: 10)
            .accessibilityIdentifier("mini.camera.card")
    }

    private struct Corners: Shape {
        func path(in rect: CGRect) -> Path {
            let arm: CGFloat = 26
            var path = Path()
            for (x, dx) in [(rect.minX, arm), (rect.maxX, -arm)] {
                for (y, dy) in [(rect.minY, arm), (rect.maxY, -arm)] {
                    path.move(to: CGPoint(x: x + dx, y: y))
                    path.addLine(to: CGPoint(x: x, y: y))
                    path.addLine(to: CGPoint(x: x, y: y + dy))
                }
            }
            return path
        }
    }
}

/// The facts, frame after frame.
struct FilmStrip: View {
    var frames: [String] = []

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(frames.enumerated()), id: \.offset) { _, words in
                Text(words)
                    .font(TextRole.nunito(.bold, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .privacySensitive()
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, 6)
                    .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .accessibilityIdentifier("mini.camera.frame")
            }
            if frames.isEmpty {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(MiniPaint.paper.opacity(0.25)).frame(height: 90)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(MiniPaint.lens)
                .overlay {
                    HStack {
                        holes
                        Spacer()
                        holes
                    }
                    .padding(.horizontal, 9)
                    .clipped()
                }
        }
    }

    private var holes: some View {
        GeometryReader { geo in
            VStack(spacing: 10) {
                ForEach(0..<max(1, Int(geo.size.height / 22)), id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.8)).frame(width: 12, height: 12)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(width: 12)
        .accessibilityHidden(true)
    }
}
