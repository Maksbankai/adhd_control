import SwiftUI

/// 15. Naprawa. What happened, which part is mine, what I will do about it: the three parts of an apology that
/// matter most. "Please forgive me" matters least, so it is not here. One deed is mended, not a person.
struct RepairView: View {
    static let parts = ["what", "mine", "fix"]

    private enum Step: Hashable {
        case part(Int)
        case whole, when, waiting, early, back, later
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step
    @State private var answers: [String] = []
    @State private var draft = ""
    @State private var copied = false
    @State private var glued = 0.0
    @State private var promise: String
    @State private var itemID: UUID?
    @State private var dueAt: Date
    @FocusState private var focused: Bool

    /// With `item`: the promised repair comes back.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _promise = State(initialValue: item?.text ?? "")
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _step = State(initialValue: item.map { $0.isDue() ? Step.back : Step.early } ?? .part(0))
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .part(let index): part(index)
            case .whole: whole
            case .when, .later: when
            case .waiting, .early: waiting
            case .back: back
            }
        }
        .onAppear { if itemID != nil { env.reminders.clearDelivered() } }
        .onChange(of: atRisk) { _, risk in flow.draftAtRisk = risk }
    }

    private var atRisk: Bool { itemID == nil && (!answers.isEmpty || !draft.trimmed.isEmpty) }

    // MARK: Three parts

    private func part(_ index: Int) -> some View {
        let key = Self.parts[index]
        return MiniScreen(title: L10n.tr("mini.repair.\(key)"),
                          subtitle: L10n.tr(RepairText.hasBut(draft) ? "mini.repair.but" : "mini.repair.\(key).sub")) {
            VStack(spacing: Spacing.m) {
                BowlView(mended: index, glued: 0).frame(height: 150)
                VStack(spacing: Spacing.s) {
                    ForEach(1...2, id: \.self) { number in
                        let words = L10n.tr("mini.repair.\(key).\(number)")
                        Button(words) { answer(index, words) }
                            .buttonStyle(MiniRowStyle())
                            .accessibilityIdentifier("mini.repair.\(key).\(number)")
                    }
                    MiniPaper(placeholder: L10n.tr("mini.repair.own"), text: $draft, lines: 1...4,
                              identifier: "mini.repair.own", focused: $focused)
                }
            }
        } footer: {
            if !draft.trimmed.isEmpty {
                Button(L10n.tr("common.next")) { answer(index, draft.trimmed) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.repair.next")
            }
            if index == 0 { HarmLink() }
        }
    }

    private func answer(_ index: Int, _ words: String) {
        focused = false
        env.sound.play(.thump)
        env.haptics.play(.tap)
        answers = Array(answers.prefix(index)) + [RepairText.sentence(words)]
        draft = ""
        if index + 1 < Self.parts.count {
            step = .part(index + 1)
        } else {
            draft = answers.joined(separator: " ")
            promise = answers.last ?? ""
            copied = false
            step = .whole
        }
    }

    private var whole: some View {
        MiniScreen(title: L10n.tr("mini.repair.whole"), subtitle: L10n.tr("mini.repair.whole.sub")) {
            VStack(spacing: Spacing.m) {
                BowlView(mended: 3, glued: glued).frame(height: 170)
                    .onAppear { withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.4).delay(0.4)) { glued = 1 } }
                MiniPaper(placeholder: L10n.tr("mini.repair.own"), text: $draft, lines: 3...8,
                          identifier: "mini.repair.text", focused: $focused)
            }
        } footer: {
            Button(L10n.tr("common.done")) { finish() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.repair.done")
            CopyButton(words: draft, copied: $copied)
            Button(L10n.tr("mini.repair.remind")) {
                focused = false
                step = .when
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.repair.remind")
        }
        .onChange(of: draft) { copied = false }
    }

    private func finish() {
        focused = false
        flow.finish(L10n.tr("mini.repair.end"), L10n.tr("mini.repair.end.sub"))
    }

    // MARK: The promise

    private var when: some View {
        MiniScreen(title: L10n.tr("mini.repair.when"), subtitle: L10n.f("common.quoted", promise)) {
            BowlView(mended: 3, glued: 1).frame(height: 190)
        } footer: {
            WaitChoiceRows(choices: WaitChoice.promise(), wording: "at") { choice in
                dueAt = choice.date(from: Date())
                itemID = MiniStore.putAside(itemID, .repair, text: promise, dueAt: dueAt, context)
                flow.itemID = itemID
                draft = ""
                answers = []
                step = .waiting
            }
        }
    }

    private var waiting: some View {
        MiniScreen(title: L10n.f("mini.repair.waiting", MiniTime.when(dueAt)), subtitle: L10n.f("common.quoted", promise)) {
            BowlView(mended: 3, glued: 1).frame(height: 190)
        } footer: {
            if step == .early {
                Button(L10n.tr("mini.repair.fine")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.repair.fine")
                Button(L10n.tr("mini.repair.already")) { step = .back }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.repair.already")
            } else if let itemID {
                ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() }
            }
        }
    }

    private var back: some View {
        MiniScreen(title: L10n.tr("mini.repair.back"), subtitle: L10n.f("common.quoted", promise)) {
            VStack(spacing: Spacing.s) {
                Button(L10n.tr("mini.repair.kept")) {
                    forget()
                    flow.finish(L10n.tr("mini.repair.kept.end"), L10n.tr("mini.repair.kept.sub"))
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.repair.kept")
                Button(L10n.tr("mini.repair.notYet")) { step = .later }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.repair.notYet")
                Button(L10n.tr("mini.repair.drop")) {
                    forget()
                    flow.finish(L10n.tr("mini.repair.drop.end"), L10n.tr("mini.repair.drop.sub"), asks: false)
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.repair.drop")
            }
        } footer: {
            EmptyView()
        }
    }

    private func forget() {
        MiniStore.forget(itemID, context)
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }
}

/// A bowl in three pieces. `mended`: how many are back in place; `glued` 0–1: how far the gold has run.
struct BowlView: View {
    var mended = 3
    var glued = 1.0

    private static let size = CGSize(width: 393, height: 250)
    private static let pieces = ["M62 60L150 60L168 118L140 206L100 176L70 120Z",
                                 "M150 60L262 60L238 128L168 118Z",
                                 "M262 60L331 60L322 120L292 176L252 206L140 206L168 118L238 128Z"]
    private static let paints = [MiniPaint.hex(0xE97F52), MiniPaint.hex(0xF2A078), MiniPaint.hex(0xDB6A3F)]
    private static let away: [(x: CGFloat, y: CGFloat, turn: Double)] = [(-30, 14, -7), (4, -30, 4), (28, 18, 6)]
    private static let cracks = ["M150 60L168 118L140 206", "M168 118L238 128L262 60"]

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            ZStack {
                Capsule().fill(MiniPaint.hex(0xB9522B)).frame(width: 96, height: 14).position(x: 196, y: 212)
                    .opacity(mended >= 3 ? 1 : 0)
                ForEach(0..<3, id: \.self) { index in
                    let home = index < mended
                    Path(svg: Self.pieces[index])
                        .fill(Self.paints[index])
                        .rotationEffect(.degrees(home ? 0 : Self.away[index].turn))
                        .offset(x: home ? 0 : Self.away[index].x, y: home ? 0 : Self.away[index].y)
                }
                ForEach(0..<2, id: \.self) { index in
                    Path(svg: Self.cracks[index])
                        .trim(from: 0, to: glued)
                        .stroke(MiniPaint.hex(0xFFD166), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                }
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .calmAnimation(.spring(response: 0.6, dampingFraction: 0.75), value: mended)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }
}
