import SwiftUI

/// 21. Jutro. Things to do tomorrow go onto the list one by one, and each puts out a window. Six at most: a longer
/// list wakes up instead of calming down. In the morning the list comes back and asks for one thing to start with.
struct TomorrowView: View {
    static let most = 6
    nonisolated static let examples = ["bread", "call", "bin", "bill", "bag", "cup"]

    private enum Step: Hashable {
        case write(Int)
        case asleep, early, morning
        case first(String)
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniObjectHeight) private var height
    @State private var step: Step
    @State private var tasks: [String]
    @State private var draft = ""
    @State private var itemID: UUID?
    @State private var dueAt: Date
    @FocusState private var focused: Bool

    /// With `item`: the list, in the morning or still at night.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _tasks = State(initialValue: item.map { TextLines.split($0.text) } ?? [])
        _step = State(initialValue: item.map { $0.isDue() ? Step.morning : Step.early } ?? .write(0))
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .write(let count): write(count)
            case .asleep, .early: asleep
            case .morning: morning
            case .first(let task): first(task)
            }
        }
        .onAppear {
            env.sound.prepare()
            if itemID != nil { env.reminders.clearDelivered() }
        }
        .onChange(of: step, initial: true) { _, step in
            switch step {
            case .write, .asleep, .early: flow.isNight = true
            case .morning, .first: flow.isNight = false
            }
        }
        .onChange(of: atRisk) { _, risk in flow.draftAtRisk = risk }
    }

    private var atRisk: Bool { itemID == nil && (!tasks.isEmpty || !draft.trimmed.isEmpty) }

    // MARK: Before sleep

    private func write(_ count: Int) -> some View {
        MiniScreen(title: L10n.tr("mini.tomorrow.ask.\(min(count, Self.most - 1))"),
                   subtitle: tasks.last.map { L10n.f("mini.tomorrow.saved", $0) } ?? L10n.tr("mini.tomorrow.sub")) {
            VStack(spacing: Spacing.m) {
                HouseView(lit: Self.most - tasks.count).frame(height: min(230, height * 0.55))
                MiniPaper(placeholder: L10n.tr("mini.tomorrow.placeholder"), text: $draft, lines: 1...2,
                          identifier: "mini.tomorrow.text", focused: $focused)
            }
        } footer: {
            if draft.trimmed.isEmpty {
                ChipLayout {
                    ForEach(Self.examples.dropFirst(count).prefix(2), id: \.self) { example in
                        Button(L10n.tr("mini.tomorrow.example.\(example)")) { add(L10n.tr("mini.tomorrow.example.\(example)")) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.tomorrow.example")
                    }
                }
            } else {
                Button(L10n.tr("mini.tomorrow.add")) { add(draft) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.tomorrow.add")
            }
            if count > 0 {
                Button(L10n.tr("mini.tomorrow.enough"), action: sleep)
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.tomorrow.enough")
            }
        }
    }

    private func add(_ task: String) {
        env.sound.play(.thump)
        env.haptics.play(.tap)
        tasks.append(String(task.trimmed.prefix(80)))
        draft = ""
        if tasks.count >= Self.most { sleep() } else { step = .write(tasks.count) }
    }

    private func sleep() {
        focused = false
        let last = draft.trimmed
        if !last.isEmpty, tasks.count < Self.most { tasks.append(String(last.prefix(80))) }
        draft = ""
        dueAt = WaitChoice.morning.date(from: Date())
        itemID = MiniStore.putAside(itemID, .tomorrow, text: TextLines.join(tasks), dueAt: dueAt, context)
        flow.itemID = itemID
        step = .asleep
    }

    /// Nothing to rate and nothing more to read: the next thing is to put the phone away.
    private var asleep: some View {
        MiniScreen(title: L10n.tr("mini.tomorrow.asleep"), subtitle: L10n.f("mini.tomorrow.asleep.sub", MiniTime.when(dueAt))) {
            HouseView(lit: 0).frame(height: min(280, height * 0.8))
        } footer: {
            if step == .early {
                Button(L10n.tr("mini.tomorrow.night")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.tomorrow.night")
                Button(L10n.tr("mini.tomorrow.show")) { step = .morning }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.tomorrow.show")
            } else if let itemID {
                ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() }
            }
        }
    }

    // MARK: In the morning

    private var morning: some View {
        MiniScreen(title: L10n.tr("mini.tomorrow.list"), subtitle: L10n.tr("mini.tomorrow.list.sub")) {
            VStack(spacing: Spacing.s) {
                ForEach(Array(tasks.enumerated()), id: \.offset) { _, task in
                    Button(task) { step = .first(task) }
                        .buttonStyle(MiniRowStyle())
                        .privacySensitive()
                        .accessibilityIdentifier("mini.tomorrow.task")
                }
            }
        } footer: {
            Button(L10n.tr("mini.tomorrow.throw")) {
                forget()
                flow.finish(L10n.tr("mini.tomorrow.throw.end"), asks: false)
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.tomorrow.throw")
        }
    }

    private func first(_ task: String) -> some View {
        MiniScreen(title: task, subtitle: L10n.tr("mini.tomorrow.first")) {
            HouseView(lit: 1, isDay: true).frame(height: min(260, height * 0.8))
        } footer: {
            Button(L10n.tr("mini.tomorrow.go")) {
                if let index = tasks.firstIndex(of: task) { tasks.remove(at: index) }
                let isEmpty = tasks.isEmpty
                if isEmpty {
                    forget()
                } else if let itemID, let item = MiniStore.item(itemID, context) {
                    // The rest stays under "waiting for you", without another reminder.
                    item.text = TextLines.join(tasks)
                    item.wantsReminder = false
                    try? context.save()
                    env.reminders.sync(context)
                }
                flow.suggestion = .cutting
                flow.handover = task
                flow.finish(L10n.tr("mini.tomorrow.go.end"), L10n.tr(isEmpty ? "mini.tomorrow.go.last" : "mini.tomorrow.go.rest"),
                            asks: false)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.tomorrow.go")
            Button(L10n.tr("mini.tomorrow.other")) { step = .morning }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.tomorrow.other")
        }
    }

    private func forget() {
        MiniStore.forget(itemID, context)
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }
}

/// A house with six windows. They go out from the top.
struct HouseView: View {
    var lit = 6
    var isDay = false

    private static let size = CGSize(width: 260, height: 276)

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            ZStack(alignment: .topLeading) {
                Color.clear
                if isDay {
                    Circle().fill(MiniPaint.hex(0xFFC93C)).frame(width: 60, height: 60).offset(x: 190, y: 4)
                } else {
                    MoonShape().fill(MiniPaint.hex(0xF6E6B8)).frame(width: 48, height: 48).offset(x: 206, y: 8)
                }
                Path(svg: "M14 68L131 14L248 68z").fill(MiniPaint.hex(isDay ? 0xB8573A : 0x3A4280))
                RoundedRectangle(cornerRadius: 6).fill(MiniPaint.hex(isDay ? 0xF6C99B : 0x2D3468))
                    .frame(width: 202, height: 212).offset(x: 30, y: 64)
                ForEach(0..<6, id: \.self) { index in
                    window(isLit: index >= 6 - lit)
                        .offset(x: 54 + CGFloat(index % 2) * 92, y: 84 + CGFloat(index / 2) * 60)
                }
            }
            .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    private func window(isLit: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(MiniPaint.hex(isDay ? 0xFFF0D2 : 0x1B2047))
            RoundedRectangle(cornerRadius: 6).fill(MiniPaint.hex(0xFFC65C))
                .shadow(color: MiniPaint.hex(0xFFC65C).opacity(0.6), radius: 10)
                .opacity(isLit ? 1 : 0)
            Rectangle().fill(MiniPaint.hex(isDay ? 0xB8573A : 0x2D3468)).frame(width: 4)
        }
        .frame(width: 62, height: 42)
        .calmAnimation(.easeOut(duration: 0.7), value: isLit)
    }
}

private struct MoonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let moon = Path(ellipseIn: rect)
        return moon.subtracting(Path(ellipseIn: rect.offsetBy(dx: -rect.width * 0.24, dy: -rect.height * 0.14)))
    }
}
