import SwiftUI

/// 10. Nie odpisuje. The worst reason takes the whole circle until others stand next to it. It is not argued
/// away: it keeps its share. Then the person decides when to look at the phone, instead of every minute.
struct NoReplyView: View {
    static let reasons = ["busy", "forgot", "words", "asleep", "battery", "badDay"]

    private enum Step: Hashable {
        case reasons, when, waiting, early, back, silence
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step
    /// In the order they were added.
    @State private var chosen: [String]
    @State private var itemID: UUID?
    @State private var dueAt: Date

    /// With `item`: the hour the person chose has come, or not yet.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _chosen = State(initialValue: item == nil ? [] : Array(Self.reasons.prefix(3)))
        _step = State(initialValue: item.map { $0.isDue() ? Step.back : Step.early } ?? .reasons)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .reasons: pick
            case .when: when
            case .waiting, .early: waiting
            case .back: back
            case .silence: silence
            }
        }
        .onAppear { if itemID != nil { env.reminders.clearDelivered() } }
    }

    // MARK: Reasons

    private var pick: some View {
        MiniScreen(title: L10n.tr("mini.silent.title"), subtitle: reasonLine) {
            VStack(spacing: Spacing.l) {
                ReasonPie(chosen: chosen).frame(width: 210, height: 210)
                ChipLayout {
                    ForEach(Self.reasons, id: \.self) { reason in
                        let isOn = chosen.contains(reason)
                        Button(L10n.tr("mini.silent.\(reason)")) { toggle(reason) }
                            .buttonStyle(ChipStyle(dot: ReasonPie.paint(reason), isOn: isOn))
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                            .accessibilityIdentifier("mini.silent.\(reason)")
                    }
                }
            }
        } footer: {
            Button(L10n.tr("common.next")) { step = .when }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(chosen.isEmpty)
                .opacity(chosen.isEmpty ? 0.5 : 1)
                .accessibilityIdentifier("mini.silent.next")
            Button(L10n.tr("mini.silent.life")) { flow.help = .someoneElse }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.silent.life")
        }
    }

    private var reasonLine: String {
        switch chosen.count {
        case 0: return L10n.tr("mini.silent.sub.0")
        case 1: return L10n.tr("mini.silent.sub.1")
        default: return L10n.tr("mini.silent.sub.2")
        }
    }

    private func toggle(_ reason: String) {
        env.haptics.play(.tap)
        withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.85)) {
            if let index = chosen.firstIndex(of: reason) { chosen.remove(at: index) } else { chosen.append(reason) }
        }
    }

    // MARK: When

    private var when: some View {
        MiniScreen(title: L10n.tr("mini.silent.when"), subtitle: L10n.tr("mini.silent.when.sub")) {
            ReasonPie(chosen: chosen).frame(width: 180, height: 180)
        } footer: {
            WaitChoiceRows(choices: WaitChoice.phone(), wording: "at") { choice in
                dueAt = choice.date(from: Date())
                itemID = MiniStore.putAside(itemID, .noReply, text: "", dueAt: dueAt, context)
                flow.itemID = itemID
                step = .waiting
            }
        }
    }

    private var waiting: some View {
        MiniScreen(title: L10n.tr(step == .early ? "mini.silent.early" : "mini.silent.down"),
                   subtitle: L10n.f("mini.silent.down.sub", MiniTime.when(dueAt))) {
            PhoneFaceDown().frame(height: 210)
        } footer: {
            if step == .early {
                Button(L10n.tr("mini.silent.keepWaiting")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.silent.keepWaiting")
                Button(L10n.tr("mini.silent.now")) { step = .back }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.silent.now")
            } else if let itemID {
                ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() }
            }
        }
    }

    // MARK: Back

    private var back: some View {
        MiniScreen(title: L10n.tr("mini.silent.back"), subtitle: L10n.tr("mini.silent.back.sub")) {
            VStack(spacing: Spacing.s) {
                Button(L10n.tr("mini.silent.answered")) {
                    forget()
                    flow.finish(L10n.tr("mini.silent.answered.end"), L10n.tr("mini.silent.answered.sub"))
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.silent.answered")
                Button(L10n.tr("mini.silent.still")) { step = .silence }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.silent.still")
            }
        } footer: {
            EmptyView()
        }
    }

    private var silence: some View {
        MiniScreen(title: L10n.tr("mini.silent.still.title"), subtitle: L10n.tr("mini.silent.still.sub")) {
            ReasonPie(chosen: chosen).frame(width: 200, height: 200)
        } footer: {
            Button(L10n.tr("mini.silent.again")) { step = .when }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.silent.again")
            Button(L10n.tr("mini.silent.stop")) {
                forget()
                flow.finish(L10n.tr("mini.silent.stop.end"), L10n.tr("mini.silent.stop.sub"))
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.silent.stop")
        }
    }

    private func forget() {
        MiniStore.forget(itemID, context)
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }
}

/// Equal shares: the fear (dark) and every other reason that could be true.
struct ReasonPie: View {
    var chosen: [String] = []

    static func paint(_ reason: String) -> Color {
        let index = NoReplyView.reasons.firstIndex(of: reason) ?? 0
        return MiniPaint.reasons[index % MiniPaint.reasons.count]
    }

    var body: some View {
        let share = 1 / Double(chosen.count + 1)
        ZStack {
            // Every slice always exists, so shares grow and shrink instead of popping in.
            ForEach(Array(NoReplyView.reasons.enumerated()), id: \.element) { index, reason in
                let place = chosen.firstIndex(of: reason)
                let from = place.map { share * Double($0 + 1) } ?? 1
                PieSlice(from: from, to: place == nil ? 1 : from + share)
                    .fill(MiniPaint.reasons[index % MiniPaint.reasons.count])
            }
            PieSlice(from: 0, to: share).fill(MiniPaint.ink)
            ForEach(0..<(chosen.isEmpty ? 0 : chosen.count + 1), id: \.self) { i in
                Rectangle()
                    .fill(.white)
                    .frame(width: 4)
                    .frame(maxHeight: .infinity)
                    .scaleEffect(y: 0.5, anchor: .top)
                    .rotationEffect(.degrees(share * 360 * Double(i)))
            }
        }
        .clipShape(Circle())
        .shadow(color: .black.opacity(0.1), radius: 14, y: 8)
        .accessibilityElement()
        .accessibilityLabel(L10n.f("mini.silent.pie", String(chosen.count + 1)))
        .accessibilityIdentifier("mini.silent.pie")
    }
}

/// A slice of a circle, clockwise from the top. 0–1.
private struct PieSlice: Shape {
    var from: Double
    var to: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(from, to) }
        set { (from, to) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        guard to - from > 0.0001 else { return Path() }
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.move(to: centre)
        path.addArc(center: centre, radius: min(rect.width, rect.height) / 2,
                    startAngle: .degrees(from * 360 - 90), endAngle: .degrees(to * 360 - 90), clockwise: false)
        path.closeSubpath()
        return path
    }
}

/// The phone lies with its screen to the table.
struct PhoneFaceDown: View {
    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height * 0.9, w = h * 0.52
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: w * 0.2, style: .continuous).fill(MiniPaint.hex(0x4B4668))
                RoundedRectangle(cornerRadius: w * 0.14, style: .continuous)
                    .fill(MiniPaint.hex(0x5E587F))
                    .frame(width: w * 0.42, height: w * 0.42)
                    .overlay {
                        HStack(spacing: w * 0.05) {
                            Circle().fill(MiniPaint.ink).frame(width: w * 0.13)
                            Circle().fill(MiniPaint.ink).frame(width: w * 0.13)
                        }
                    }
                    .padding(w * 0.09)
            }
            .frame(width: w, height: h)
            .rotationEffect(.degrees(-12))
            .shadow(color: .black.opacity(0.18), radius: 16, y: 12)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }
}
