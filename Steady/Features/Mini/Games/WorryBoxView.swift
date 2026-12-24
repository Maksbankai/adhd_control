import SwiftUI

/// 19. Pudełko na 18:00. The worry is not forbidden, it gets its own hour. At that hour the box asks about each
/// one: is it still important? Then one step, tomorrow, or the bin.
struct WorryBoxView: View {
    private enum Step: Hashable {
        case write, now, hour, closed, early
        case review(Int)
        case small(Int)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var step: Step
    @State private var draft = ""
    @State private var plan = ""
    /// Everything in the box.
    @State private var worries: [String]
    /// Left for tomorrow during the review.
    @State private var kept: [String] = []
    @State private var lastPlan: String?
    @State private var itemID: UUID?
    @State private var dueAt: Date
    @FocusState private var focused: Bool

    /// With `item`: the box, at its hour or before it.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _worries = State(initialValue: item.map { TextLines.split($0.text) } ?? [])
        _step = State(initialValue: item.map { $0.isDue() ? Step.review(0) : Step.early } ?? .write)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .write: write
            case .now: urgent
            case .hour: hour
            case .closed, .early: closed
            case .review(let index): review(index)
            case .small(let index): small(index)
            }
        }
        .onAppear {
            env.sound.prepare()
            if itemID != nil { env.reminders.clearDelivered() }
        }
        .onChange(of: draft.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
    }

    // MARK: Into the box

    private var write: some View {
        MiniScreen(title: L10n.tr("mini.box.write"), subtitle: L10n.tr("mini.box.write.sub")) {
            VStack(spacing: Spacing.m) {
                BoxView(isOpen: true).frame(height: 190)
                MiniPaper(placeholder: L10n.tr("mini.box.placeholder"), text: $draft, lines: 1...3,
                          identifier: "mini.box.text", focused: $focused)
            }
        } footer: {
            Button(L10n.tr("common.next")) {
                focused = false
                step = .now
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(draft.trimmed.isEmpty)
            .opacity(draft.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.box.next")
            SelfHarmLink()
        }
    }

    /// A deadline, health or danger does not wait in a box.
    private var urgent: some View {
        MiniScreen(title: L10n.tr("mini.box.now"), subtitle: L10n.tr("mini.box.now.sub")) {
            BoxView(isOpen: true, note: draft.trimmed).frame(height: 250)
        } footer: {
            Button(L10n.tr("mini.box.now.no"), action: putIn)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.box.now.no")
            Button(L10n.tr("mini.box.now.yes")) {
                flow.finish(L10n.tr("mini.box.urgent.end"), L10n.tr("mini.box.urgent.end.sub"), asks: false)
            }
            .buttonStyle(PillButtonStyle(kind: .ghost))
            .accessibilityIdentifier("mini.box.now.yes")
        }
    }

    /// One box and one hour for all worries: the next one just joins the others.
    private func putIn() {
        if itemID == nil, let box = MiniStore.waiting(context).first(where: { $0.gameID == .worryBox }) {
            itemID = box.id
            dueAt = box.dueAt
            worries = TextLines.split(box.text)
        }
        if itemID != nil, dueAt > Date() { close(at: dueAt) } else { step = .hour }
    }

    private var hour: some View {
        MiniScreen(title: L10n.tr("mini.box.hour"), subtitle: L10n.tr("mini.box.hour.sub")) {
            BoxView(isOpen: true, note: draft.trimmed).frame(height: 250)
        } footer: {
            ForEach(WorryHour.options(), id: \.self) { date in
                Button(MiniTime.when(date).capitalizedFirst) { close(at: date) }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.box.hour")
            }
        }
    }

    private func close(at date: Date) {
        env.sound.play(.thump)
        env.haptics.play(.tap)
        worries.append(String(draft.trimmed.prefix(200)))
        dueAt = date
        itemID = MiniStore.putAside(itemID, .worryBox, text: TextLines.join(worries), dueAt: date, context)
        flow.itemID = itemID
        env.reminders.sync(context)
        draft = ""
        step = .closed
    }

    private var closed: some View {
        MiniScreen(title: L10n.f("mini.box.closed", MiniTime.when(dueAt)), subtitle: L10n.tr("mini.box.closed.sub")) {
            ClosingBox(isEarly: step == .early).frame(height: 230)
        } footer: {
            if step == .early {
                Button(L10n.tr("mini.repair.fine")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.box.fine")
                Button(L10n.tr("mini.box.open")) { step = .review(0) }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.box.open")
            } else if let itemID {
                ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() }
            }
            Button(L10n.tr("mini.box.more")) { step = .write }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.box.more")
        }
    }

    // MARK: At its hour

    private func review(_ index: Int) -> some View {
        MiniScreen(title: L10n.tr("mini.box.review"), subtitle: L10n.tr("mini.box.review.sub")) {
            BoxView(isOpen: true, note: worries.indices.contains(index) ? worries[index] : nil).frame(height: 250)
        } footer: {
            row("mini.box.drop") { decided(index) }
            row("mini.box.step") {
                plan = ""
                step = .small(index)
            }
            row("mini.box.tomorrow") {
                kept.append(worries[index])
                decided(index)
            }
        }
    }

    private func row(_ key: String, _ action: @escaping () -> Void) -> some View {
        Button(L10n.tr(key)) {
            env.haptics.play(.tap)
            action()
        }
        .buttonStyle(MiniRowStyle())
        .accessibilityIdentifier(key)
    }

    private func small(_ index: Int) -> some View {
        MiniScreen(title: L10n.tr("mini.box.small"), subtitle: worries.indices.contains(index) ? worries[index] : nil) {
            MiniPaper(placeholder: L10n.tr("mini.box.small.placeholder"), text: $plan, lines: 1...4,
                      identifier: "mini.box.plan", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.box.small.done")) {
                focused = false
                lastPlan = plan.trimmed
                decided(index)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(plan.trimmed.isEmpty)
            .opacity(plan.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.box.small.done")
        }
    }

    /// Saved after every worry, so leaving in the middle does not bring decided ones back.
    private func decided(_ index: Int) {
        let left = kept + worries.dropFirst(index + 1)
        if left.isEmpty {
            MiniStore.forget(itemID, context)
            itemID = nil
            flow.itemID = nil
        } else {
            let isLast = index + 1 >= worries.count
            if isLast { dueAt = WorryHour.tomorrow(like: dueAt) }
            if let itemID, let item = MiniStore.item(itemID, context) {
                item.text = TextLines.join(left)
                item.dueAt = dueAt
                try? context.save()
            }
        }
        env.reminders.sync(context)
        if index + 1 < worries.count { return step = .review(index + 1) }
        if !kept.isEmpty {
            flow.finish(L10n.tr("mini.box.end.tomorrow"), L10n.tr("mini.box.end.tomorrow.sub"), asks: false)
        } else if let lastPlan {
            flow.finish(L10n.tr("mini.box.end.step"), lastPlan, asks: false)
        } else {
            flow.finish(L10n.tr("mini.box.end.drop"), asks: false)
        }
    }
}

/// Shuts itself in front of the person.
private struct ClosingBox: View {
    let isEarly: Bool
    @State private var isOpen = true

    var body: some View {
        BoxView(isOpen: isOpen && !isEarly)
            .task {
                try? await Task.sleep(for: .milliseconds(450))
                isOpen = false
            }
    }
}

/// A box with a lid and a ribbon. The note lies above it while it is open.
struct BoxView: View {
    var isOpen = true
    var note: String?

    private static let size = CGSize(width: 300, height: 260)

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            ZStack(alignment: .topLeading) {
                Color.clear
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(MiniPaint.hex(0x7452C8))
                    .frame(width: 208, height: 112).offset(x: 46, y: 144)
                Rectangle().fill(MiniPaint.hex(0x5B3AAE)).frame(width: 208, height: 20).offset(x: 46, y: 152)
                Rectangle().fill(MiniPaint.hex(0xF4B942)).frame(width: 40, height: 112).offset(x: 130, y: 144)
                if let note, isOpen {
                    Text(note)
                        .font(.custom("Nunito-Bold", fixedSize: 19))
                        .foregroundStyle(MiniPaint.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.6)
                        .privacySensitive()
                        .padding(12)
                        .frame(width: 216, height: 90)
                        .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .shadow(color: .black.opacity(0.14), radius: 8, y: 5)
                        .rotationEffect(.degrees(-3))
                        .offset(x: 42, y: 50)
                }
                lid
                    .rotationEffect(.degrees(isOpen ? -38 : 0), anchor: .bottomLeading)
                    .offset(x: 38, y: 122)
                    .zIndex(isOpen ? -1 : 1)
            }
            .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
            .calmAnimation(.spring(response: 0.55, dampingFraction: 0.7), value: isOpen)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityElement()
        .accessibilityLabel(note ?? "")
        .accessibilityHidden(note == nil)
    }

    private var lid: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(MiniPaint.hex(0x8B69DD))
            Rectangle().fill(MiniPaint.hex(0xF4B942)).frame(width: 40)
        }
        .frame(width: 224, height: 34)
    }
}
