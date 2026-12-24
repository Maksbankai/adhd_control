import SwiftUI

/// 23. Tylko jedno. Everything out of the head and onto the desk, one thing stays, and every other one goes
/// into the drawer with its own "when". What has a time stops coming back to mind.
struct OnlyOneView: View {
    static let most = 6
    nonisolated static let examples = ["laundry", "bank", "project", "shopping", "mail", "bill"]

    private enum Step: Hashable {
        case dump, pick, put(Int), remind, one
        case back, later
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var step: Step
    @State private var things: [String]
    @State private var draft = ""
    @State private var chosen = 0
    /// The note is on its way into the drawer.
    @State private var isPutting = false
    @State private var stored: [UUID] = []
    @State private var itemID: UUID?
    @State private var dueAt: Date
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }

    /// With `item`: one thing back from the drawer.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _things = State(initialValue: item.map { [$0.text] } ?? [])
        _step = State(initialValue: item == nil ? .dump : .back)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .dump: dump
            case .pick: pick
            case .put(let index): put(index)
            case .remind: remind
            case .one: one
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

    /// From the first note until the last one has its place.
    private var atRisk: Bool {
        guard itemID == nil else { return false }
        switch step {
        case .dump: return !things.isEmpty || !draft.trimmed.isEmpty
        case .pick, .put: return true
        default: return false
        }
    }

    // MARK: Onto the desk

    private var dump: some View {
        MiniScreen(title: L10n.tr(things.isEmpty ? "mini.one.dump" : "mini.one.more"),
                   subtitle: things.isEmpty ? L10n.tr("mini.one.dump.sub") : nil) {
            VStack(spacing: Spacing.m) {
                if things.isEmpty {
                    DrawerView().frame(height: 130)
                } else {
                    desk { _, note in note.transition(landing) }
                }
                MiniPaper(placeholder: L10n.tr("mini.one.placeholder"), text: $draft, lines: 1...2,
                          identifier: "mini.one.text", focused: $focused)
            }
        } footer: {
            if draft.trimmed.isEmpty {
                ChipLayout {
                    ForEach(Self.examples.filter { !things.contains(L10n.tr("mini.one.example.\($0)")) }.prefix(2), id: \.self) { example in
                        Button(L10n.tr("mini.one.example.\(example)")) { add(L10n.tr("mini.one.example.\(example)")) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.one.example")
                    }
                }
                if !things.isEmpty {
                    Button(L10n.tr("mini.one.all"), action: choose)
                        .buttonStyle(PillButtonStyle(kind: .primary))
                        .accessibilityIdentifier("mini.one.all")
                }
            } else {
                Button(L10n.tr("mini.one.add")) { add(draft) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.one.add")
            }
        }
    }

    private var landing: AnyTransition { calm ? .opacity : .scale(scale: 1.25).combined(with: .opacity) }

    /// Notes in two columns, each lying a little differently.
    private func desk<Note: View>(@ViewBuilder note: @escaping (Int, DeskNote) -> Note) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
            ForEach(Array(things.enumerated()), id: \.offset) { index, thing in
                note(index, DeskNote(text: thing, colour: index))
                    .rotationEffect(.degrees([-3, 2.5, 2, -2.5, -2, 3][index % 6]))
            }
        }
        .padding(.horizontal, 6)
    }

    private func add(_ thing: String) {
        env.sound.play(.click)
        env.haptics.play(.tap)
        withAnimation(calm ? nil : .spring(response: 0.4, dampingFraction: 0.68)) {
            things.append(String(thing.trimmed.prefix(80)))
        }
        draft = ""
        // More than six is an overload of its own.
        if things.count >= Self.most { choose() }
    }

    private func choose() {
        focused = false
        if things.count == 1 { keep(0) } else { step = .pick }
    }

    // MARK: One stays

    private var pick: some View {
        MiniScreen(title: L10n.tr("mini.one.pick"), subtitle: L10n.tr("mini.one.pick.sub")) {
            desk { index, note in
                Button { keep(index) } label: { note }
                    .buttonStyle(PressableStyle())
                    .accessibilityIdentifier("mini.one.note")
            }
        } footer: {}
    }

    private func keep(_ index: Int) {
        env.haptics.play(.firm)
        chosen = index
        next(after: -1)
    }

    private func next(after index: Int) {
        isPutting = false
        if let next = things.indices.first(where: { $0 > index && $0 != chosen }) {
            step = .put(next)
        } else {
            step = stored.isEmpty || env.reminders.permission == .denied ? .one : .remind
        }
    }

    // MARK: The rest into the drawer

    private func put(_ index: Int) -> some View {
        MiniScreen(title: L10n.tr("mini.one.when"), subtitle: L10n.tr("mini.one.when.sub")) {
            ZStack(alignment: .bottom) {
                DeskNote(text: things.indices.contains(index) ? things[index] : "", colour: index, isBig: true)
                    .frame(maxWidth: 250)
                    .scaleEffect(isPutting ? 0.5 : 1)
                    .offset(y: isPutting ? 40 : -112)
                    .opacity(isPutting && calm ? 0 : 1)
                DrawerView().frame(height: 124)
            }
            .frame(height: 290, alignment: .bottom)
        } footer: {
            ForEach(DrawerTime.options()) { time in
                row(time, identifier: "mini.one.when.\(time.rawValue)") { putAway(index, time) }
            }
            if things.indices.filter({ $0 >= index && $0 != chosen }).count > 1 {
                Button(L10n.tr("mini.one.rest")) { putAwayRest(from: index) }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.one.rest")
            }
        }
        .disabled(isPutting)
    }

    private func row(_ time: DrawerTime, identifier: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(L10n.tr("mini.one.when.\(time.rawValue)"))
                Spacer()
                if let date = time.date() {
                    Text(MiniTime.when(date))
                        .font(TextRole.nunito(.medium, 15, .subheadline))
                        .foregroundStyle(Color.steady.textPrimary.opacity(0.75))
                }
            }
        }
        .buttonStyle(MiniRowStyle())
        .accessibilityIdentifier(identifier)
    }

    private func putAway(_ index: Int, _ time: DrawerTime) {
        guard !isPutting else { return }
        store(index, time)
        env.sound.play(.thump)
        env.haptics.play(.tap)
        withAnimation(calm ? .easeOut(duration: 0.2) : .easeIn(duration: 0.36)) { isPutting = true }
        Task {
            try? await Task.sleep(for: .milliseconds(calm ? 220 : 400))
            next(after: index)
        }
    }

    private func putAwayRest(from index: Int) {
        for other in things.indices where other >= index && other != chosen { store(other, .tomorrow) }
        env.sound.play(.thump)
        next(after: things.count)
    }

    private func store(_ index: Int, _ time: DrawerTime) {
        guard let date = time.date() else { return }
        stored.append(MiniStore.putAside(nil, .onlyOne, text: things[index], dueAt: date, context))
    }

    private var remind: some View {
        MiniScreen(title: L10n.tr("mini.one.remind"), subtitle: L10n.tr("mini.one.remind.sub")) {
            DrawerView().frame(height: 180)
        } footer: {
            Button(L10n.tr("mini.one.remind.yes")) {
                Task {
                    _ = await env.reminders.remind(about: stored, context)
                    step = .one
                }
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.one.remind.yes")
            Button(L10n.tr("mini.remind.no")) { step = .one }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.remind.no")
        }
    }

    private var thing: String { things.indices.contains(chosen) ? things[chosen] : "" }

    private var one: some View {
        MiniScreen(title: L10n.tr("mini.one.one"), subtitle: stored.isEmpty ? nil : L10n.tr("mini.one.one.sub")) {
            DeskNote(text: thing, colour: chosen, isBig: true)
                .frame(maxWidth: 280)
                .rotationEffect(.degrees(-2))
        } footer: {
            doIt
        }
    }

    @ViewBuilder
    private var doIt: some View {
        Button(L10n.tr("mini.one.go")) {
            forget()
            flow.finish(L10n.f("mini.one.end", thing), L10n.tr("mini.one.end.sub"), asks: false)
        }
        .buttonStyle(PillButtonStyle(kind: .primary))
        .accessibilityIdentifier("mini.one.go")
        Button(L10n.tr("mini.one.cut")) {
            forget()
            flow.handover = thing
            flow.play(.cutting)
        }
        .buttonStyle(MiniLinkStyle())
        .accessibilityIdentifier("mini.one.cut")
    }

    // MARK: Back from the drawer

    private var back: some View {
        MiniScreen(title: L10n.tr(dueAt <= Date() ? "mini.one.back" : "mini.one.early"),
                   subtitle: dueAt <= Date() ? nil : MiniTime.when(dueAt).capitalizedFirst) {
            DeskNote(text: thing, colour: 1, isBig: true)
                .frame(maxWidth: 280)
                .rotationEffect(.degrees(2))
        } footer: {
            doIt
            Button(L10n.tr("mini.one.notNow")) { step = .later }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.one.notNow")
        }
    }

    private var later: some View {
        MiniScreen(title: L10n.tr("mini.one.later")) {
            DrawerView().frame(height: 170)
        } footer: {
            ForEach(DrawerTime.options()) { time in
                row(time, identifier: "mini.one.later.\(time.rawValue)") {
                    env.sound.play(.thump)
                    if let date = time.date() {
                        _ = MiniStore.putAside(itemID, .onlyOne, text: thing, dueAt: date, context)
                        env.reminders.sync(context)
                        env.closeMini()
                    } else {
                        forget()
                        flow.finish(L10n.tr("mini.one.dropped"), asks: false)
                    }
                }
            }
        }
    }

    private func forget() {
        guard let itemID else { return }
        MiniStore.forget(itemID, context)
        self.itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }
}

/// The front of a desk drawer.
struct DrawerView: View {
    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width, geo.size.height * 2.3)
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(MiniPaint.hex(0x5B8560))
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(MiniPaint.hex(0x4A7050), lineWidth: 3)
                    .padding(12)
                Capsule().fill(MiniPaint.hex(0xF4C35A)).frame(width: 92, height: 15)
            }
            .frame(width: width)
            .frame(maxWidth: .infinity)
        }
        .accessibilityHidden(true)
    }
}
