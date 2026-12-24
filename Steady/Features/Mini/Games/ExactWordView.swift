import SwiftData
import SwiftUI

/// 28. Dokładniejsze słowo. Up is more energy, right is more pleasant; the word nearest to the finger grows
/// and says what it means, so nobody has to remember it. The same words are also a plain list.
struct ExactWordView: View {
    private enum Step: Hashable {
        case map, list
        case chosen(String)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var step: Step?
    @State private var near: FeelingWord?
    @State private var saved = false

    /// A map to feel around with a finger is no use to a screen reader or to very large text.
    private var start: Step { voiceOver || typeSize.isAccessibilitySize ? .list : .map }

    var body: some View {
        MiniSteps(step: step ?? start) { step in
            switch step {
            case .map: map
            case .list: list
            case .chosen(let id): chosen(FeelingMap.words.first { $0.id == id } ?? FeelingMap.words[0])
            }
        }
    }

    private var map: some View {
        MiniScreen(title: near?.word ?? L10n.tr("mini.word.title"),
                   subtitle: near?.meaning ?? L10n.tr("mini.word.sub"), fixed: true) {
            FeelingMapView(near: $near) { env.haptics.play(.tap) }
        } footer: {
            Button(L10n.tr("mini.word.this")) { if let near { choose(near) } }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .opacity(near == nil ? 0 : 1)
                .disabled(near == nil)
                .calmAnimation(Motion.gentle, value: near == nil)
                .accessibilityIdentifier("mini.word.this")
            Button(L10n.tr("mini.word.list")) { step = .list }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.word.list")
        }
    }

    private var list: some View {
        MiniScreen(title: L10n.tr("mini.word.which")) {
            LazyVStack(spacing: Spacing.s) {
                ForEach(FeelingMap.words) { word in
                    Button { choose(word) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(word.word)
                            Text(word.meaning)
                                .font(TextRole.nunito(.medium, 16, .callout))
                                .foregroundStyle(Color.steady.textPrimary.opacity(0.82))
                        }
                    }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.word.\(word.id)")
                }
            }
        } footer: {
            if start == .map {
                Button(L10n.tr("mini.word.map")) { step = .map }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.word.map.back")
            }
        }
    }

    private func choose(_ word: FeelingWord) {
        env.haptics.play(.tap)
        near = word
        saved = false
        step = .chosen(word.id)
    }

    private func chosen(_ word: FeelingWord) -> some View {
        MiniScreen(title: word.word + ".", subtitle: word.meaning) {
            FeelingMapView(near: .constant(word), quiet: true)
        } footer: {
            Button(L10n.tr("common.done")) {
                // A pleasant feeling is not examined any further: naming it can dim it too.
                flow.finish(word.word + ".", L10n.tr(word.isPleasant ? "mini.word.end.pleasant" : "mini.word.end"),
                            asks: !word.isPleasant)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.word.done")
            if ProfileStore.current(context).storeHistory {
                Button(L10n.tr(saved ? "mini.word.saved" : "mini.word.save")) { save(word) }
                    .buttonStyle(MiniLinkStyle())
                    .disabled(saved)
                    .accessibilityIdentifier("mini.word.save")
            }
        }
    }

    private func save(_ word: FeelingWord) {
        let entry = JournalEntry()
        entry.emotion = word.stored
        context.insert(entry)
        guard (try? context.save()) != nil else { return }
        saved = true
        env.haptics.play(.tap)
        AccessibilityNotification.Announcement(L10n.tr("mini.word.saved")).post()
    }
}

/// The map of feelings. `quiet`: only the chosen word, to look at.
struct FeelingMapView: View {
    @Binding var near: FeelingWord?
    var quiet = false
    var onChange: () -> Void = {}

    @Environment(\.miniObjectHeight) private var height
    @State private var size = CGSize(width: 353, height: 420)

    var body: some View {
        MapLayout {
            ForEach(FeelingMap.words) { word in
                Text(word.word)
                    .font(.custom("Nunito-Bold", fixedSize: 15))
                    .foregroundStyle(MiniPaint.ink.opacity(quiet ? 0.28 : 1))
                    .opacity(word.id == near?.id ? 0 : 1)
                    .layoutValue(key: MapSpot.self, value: CGPoint(x: word.x, y: word.y))
            }
            if let near {
                Text(near.word)
                    .font(.custom("Nunito-Bold", fixedSize: 27))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(height: 50)
                    .background(MiniPaint.ink, in: Capsule())
                    .layoutValue(key: MapSpot.self, value: CGPoint(x: near.x, y: near.y))
                    .id(near.id)
                    .transition(.scale(scale: 0.55).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: near)
        .padding(6)
        .frame(maxWidth: .infinity)
        .frame(height: min(470, quiet ? height * 0.8 : height))
        .background(LinearGradient(colors: [MiniPaint.hex(0xFFB59A), MiniPaint.hex(0xF3E4E8), MiniPaint.hex(0xBDE8C6)],
                                   startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { pick($0.location) }, isEnabled: !quiet)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.tr("mini.word.map.label"))
        .accessibilityValue(near?.word ?? "")
        .accessibilityAdjustableAction { direction in
            let words = FeelingMap.words
            let index = words.firstIndex { $0.id == near?.id } ?? -1
            near = words[min(max(index + (direction == .increment ? 1 : -1), 0), words.count - 1)]
        }
        .accessibilityHidden(quiet)
        .accessibilityIdentifier("mini.word.map")
    }

    private func pick(_ point: CGPoint) {
        guard size.width > 0, size.height > 0 else { return }
        let word = FeelingMap.nearest(x: point.x / size.width, y: point.y / size.height, aspect: size.height / size.width)
        guard word.id != near?.id else { return }
        near = word
        onChange()
    }

    private struct MapSpot: LayoutValueKey {
        static let defaultValue = CGPoint.zero
    }

    /// Every word at its own place, pushed back in when it would stick out.
    private struct MapLayout: Layout {
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            proposal.replacingUnspecifiedDimensions(by: CGSize(width: 353, height: 420))
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            for view in subviews {
                let size = view.sizeThatFits(.unspecified)
                let spot = view[MapSpot.self]
                let x = bounds.minX + spot.x * bounds.width, y = bounds.minY + spot.y * bounds.height
                view.place(at: CGPoint(x: min(max(x, bounds.minX + size.width / 2), bounds.maxX - size.width / 2),
                                       y: min(max(y, bounds.minY + size.height / 2), bounds.maxY - size.height / 2)),
                           anchor: .center, proposal: .unspecified)
            }
        }
    }
}

/// The map without any word chosen, at rest.
struct ExactWordKeepsake: View {
    var body: some View {
        // Made smaller as a whole: laid out in less room the words would run into each other.
        FeelingMapView(near: .constant(nil), quiet: true)
            .environment(\.miniObjectHeight, 525)
            .frame(width: 353, height: 420)
            .scaleEffect(0.62)
            .frame(width: 219, height: 260)
    }
}
