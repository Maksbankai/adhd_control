import SwiftUI

/// 25. Zakładka. Two questions before leaving a task: where it stopped and what the first move back is.
/// Then the bookmark closes the book, and the head is free to go.
struct BookmarkView: View {
    nonisolated static let places = ["mail", "task", "code"]
    nonisolated static let moves = ["read", "open", "one"]

    private enum Step: Hashable {
        case place, move, pull, go
        case back, later
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var step: Step
    @State private var place: String
    @State private var firstMove: String
    @State private var draft = ""
    @State private var pull: CGFloat = 0
    @State private var isShut = false
    @State private var itemID: UUID?
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }

    /// With `item`: back at the book.
    init(item: ReturnItem?) {
        let lines = item.map { TextLines.split($0.text) } ?? []
        _itemID = State(initialValue: item?.id)
        _place = State(initialValue: lines.first ?? "")
        _firstMove = State(initialValue: lines.count > 1 ? lines[1] : "")
        _step = State(initialValue: item == nil ? .place : .back)
    }

    var body: some View {
        MiniSteps(step: stage) { stage in
            switch stage {
            case .place: ask("place", Self.places) { place = $0; step = .move }
            case .move: ask("move", Self.moves) { firstMove = $0; step = .pull }
            // The same book is pulled and shut, so it stays in place.
            case .pull, .go: shut
            case .back: back
            case .later: later
            }
        }
        .onAppear {
            env.sound.prepare()
            if itemID != nil { env.reminders.clearDelivered() }
        }
        .onChange(of: atRisk) { _, risk in flow.draftAtRisk = risk }
    }

    private var stage: Step { step == .go ? .pull : step }
    private var atRisk: Bool { itemID == nil && (!draft.trimmed.isEmpty || !place.isEmpty) }

    // MARK: Two questions

    private func ask(_ key: String, _ options: [String], _ answer: @escaping (String) -> Void) -> some View {
        MiniScreen(title: L10n.tr("mini.mark.\(key)"), subtitle: L10n.tr("mini.mark.\(key).sub")) {
            VStack(spacing: Spacing.m) {
                BookView().frame(height: 190)
                MiniPaper(placeholder: L10n.tr("mini.mark.own"), text: $draft, lines: 1...3,
                          identifier: "mini.mark.\(key).text", focused: $focused)
            }
        } footer: {
            if draft.trimmed.isEmpty {
                ChipLayout {
                    ForEach(options, id: \.self) { option in
                        Button(L10n.tr("mini.mark.\(key).\(option)")) { answer(L10n.tr("mini.mark.\(key).\(option)")) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.mark.\(key).\(option)")
                    }
                }
            } else {
                Button(L10n.tr("common.next")) {
                    focused = false
                    let words = String(draft.trimmed.prefix(200))
                    draft = ""
                    answer(words)
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.mark.next")
            }
        }
    }

    // MARK: The bookmark

    private var shut: some View {
        MiniScreen(title: L10n.tr(step == .go ? "mini.mark.go" : "mini.mark.pull"),
                   subtitle: L10n.tr(step == .go ? "mini.mark.go.sub" : "mini.mark.pull.sub"), fixed: true) {
            BookView(isShut: isShut, pull: pull)
                .frame(height: 280)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        guard !isShut else { return }
                        pull = min(max(value.translation.height / 150, 0), 1)
                        if pull >= 1 { close() }
                    }
                    .onEnded { _ in
                        guard !isShut else { return }
                        if pull > 0.7 { close() } else {
                            withAnimation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.7)) { pull = 0 }
                        }
                    }, isEnabled: !isShut)
                .accessibilityElement()
                .accessibilityLabel(L10n.tr(isShut ? "mini.mark.book.shut" : "mini.mark.book"))
                .accessibilityIdentifier("mini.mark.book")
        } footer: {
            if step == .go {
                times
                Button(L10n.tr("mini.mark.when.none")) { env.closeMini() }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.mark.when.none")
            } else {
                Button(L10n.tr("mini.mark.close"), action: close)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .disabled(isShut)
                    .accessibilityIdentifier("mini.mark.close")
            }
        }
    }

    /// Saved at this moment: whoever leaves right away finds the bookmark on the first screen.
    private func close() {
        guard !isShut else { return }
        env.sound.play(.thump)
        env.haptics.play(.firm)
        withAnimation(calm ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.7)) {
            isShut = true
            pull = 1
        }
        itemID = MiniStore.putAside(nil, .bookmark, text: TextLines.join([place, firstMove]), dueAt: Date(), context)
        flow.itemID = itemID
        Task {
            try? await Task.sleep(for: .milliseconds(calm ? 250 : 800))
            step = .go
        }
    }

    /// Picking a time here is asking for a reminder.
    private func leave(until choice: WaitChoice) {
        guard let itemID else { return }
        _ = MiniStore.putAside(itemID, .bookmark, text: "", dueAt: choice.date(from: Date()), context)
        Task {
            _ = await env.reminders.remind(about: [itemID], context)
            env.closeMini()
        }
    }

    // MARK: Back

    private var back: some View {
        MiniScreen(title: firstMove.isEmpty ? place : L10n.f("mini.mark.back", firstMove),
                   subtitle: firstMove.isEmpty ? nil : L10n.f("mini.mark.back.sub", place)) {
            BookView().frame(height: 250)
        } footer: {
            Button(L10n.tr("mini.mark.do")) {
                MiniStore.forget(itemID, context)
                itemID = nil
                flow.itemID = nil
                env.reminders.sync(context)
                flow.finish(L10n.tr("mini.mark.end"), firstMove.isEmpty ? place : firstMove.capitalizedFirst, asks: false)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.mark.do")
            Button(L10n.tr("mini.one.notNow")) { step = .later }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.mark.notNow")
        }
    }

    private var later: some View {
        MiniScreen(title: L10n.tr("mini.mark.later"), subtitle: L10n.tr("mini.mark.go.sub")) {
            BookView(isShut: true).frame(height: 230)
        } footer: {
            times
        }
    }

    @ViewBuilder
    private var times: some View {
        if env.reminders.permission == .denied {
            Text(L10n.tr("mini.remind.denied"))
                .font(TextRole.nunito(.bold, 16, .callout))
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        ForEach(WaitChoice.bookmark) { choice in
            Button(L10n.tr("mini.mark.when.\(choice.rawValue)")) { leave(until: choice) }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.mark.when.\(choice.rawValue)")
        }
    }
}

/// An open book with a ribbon. The left cover folds over when it is shut.
struct BookView: View, Animatable {
    /// 0 open, 1 shut.
    private var shut: CGFloat
    /// How far the ribbon is pulled, 0–1.
    private var pull: CGFloat

    private static let size = CGSize(width: 340, height: 330)

    init(isShut: Bool = false, pull: CGFloat? = nil) {
        shut = isShut ? 1 : 0
        self.pull = pull ?? (isShut ? 1 : 0)
    }

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(shut, pull) }
        set {
            shut = newValue.first
            pull = newValue.second
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / Self.size.width, size.height / Self.size.height)
            context.translateBy(x: size.width / 2, y: size.height / 2 - 24 * scale)
            context.scaleBy(x: scale, y: scale)
            // The spine moves left as the book closes, so the shut book lies in the middle.
            context.translateBy(x: -82 * shut, y: 0)
            let cover = MiniPaint.hex(0xD9482F), page = MiniPaint.hex(0xFFFDF6), line = MiniPaint.hex(0xD9CDB8)
            func box(_ rect: CGRect, _ radius: CGFloat, _ colour: Color, _ context: GraphicsContext) {
                context.fill(Path(roundedRect: rect, cornerRadius: radius, style: .continuous), with: .color(colour))
            }
            // Right half: cover, page, a few lines up to the place where the reading stopped.
            box(CGRect(x: 0, y: -112, width: 166, height: 232), 14, cover, context)
            box(CGRect(x: 0, y: -104, width: 158, height: 212), 8, page, context)
            let widths: [CGFloat] = [112, 96, 60]
            for (row, width) in widths.enumerated() {
                box(CGRect(x: 22, y: -76 + CGFloat(row) * 28, width: width, height: 7), 3.5, line, context)
            }
            // The left half turns around the spine: narrower and narrower, then its cover over the right half.
            let turn = cos(shut * .pi)
            if turn > 0 {
                var left = context
                left.scaleBy(x: turn, y: 1)
                box(CGRect(x: -166, y: -112, width: 166, height: 232), 14, cover, left)
                box(CGRect(x: -158, y: -104, width: 158, height: 212), 8, page, left)
                for row in 0..<6 {
                    box(CGRect(x: -136, y: -76 + CGFloat(row) * 28, width: row == 5 ? 62 : 112, height: 7), 3.5, line, left)
                }
            }
            // The ribbon.
            let length = 60 + pull * 200, x: CGFloat = 112
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: x, y: -118))
            ribbon.addLine(to: CGPoint(x: x + 30, y: -118))
            ribbon.addLine(to: CGPoint(x: x + 30, y: -118 + length))
            ribbon.addLine(to: CGPoint(x: x + 15, y: -132 + length))
            ribbon.addLine(to: CGPoint(x: x, y: -118 + length))
            ribbon.closeSubpath()
            if turn > 0 { context.fill(ribbon, with: .color(MiniPaint.hex(0x3357D6))) }
            if turn <= 0 {
                context.fill(ribbon, with: .color(MiniPaint.hex(0x3357D6)))
                var front = context
                front.scaleBy(x: -turn, y: 1)
                box(CGRect(x: 0, y: -112, width: 166, height: 232), 14, cover, front)
                box(CGRect(x: 26, y: -76, width: 114, height: 44), 8, MiniPaint.hex(0xF7C873), front)
            }
        }
        .accessibilityHidden(true)
    }
}
