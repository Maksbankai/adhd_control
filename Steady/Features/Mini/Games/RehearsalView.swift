import SwiftData
import SwiftUI

/// 26. Próba generalna. The person's own "if, then" plan on a stage: the curtain opens at a random moment, the
/// trigger stands there, and the move follows. Three times, so in a real quarrel there is nothing to recall.
struct RehearsalView: View {
    static let times = 3

    private enum Step: Hashable {
        case choose, cue, action, stage
    }

    private struct Plan: Hashable {
        var cue: String
        var action: String
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniPaused) private var paused
    @Query(sort: \ToolkitItem.sortIndex) private var items: [ToolkitItem]
    @State private var step = Step.choose
    @State private var plan = Plan(cue: "", action: "")
    @State private var draft = ""
    @State private var rounds = 0
    @State private var isOpen = false
    @State private var isDone = false
    @FocusState private var focused: Bool

    private var plans: [ToolkitItem] {
        items.filter { $0.kindRaw == ToolkitItem.planKind && !$0.ifCue.trimmed.isEmpty && !$0.thenAction.trimmed.isEmpty }
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .choose: choose
            case .cue:
                write("cue", next: L10n.tr("common.next")) {
                    plan.cue = $0
                    self.step = .action
                }
            case .action:
                write("action", next: L10n.tr("mini.stage.save")) {
                    plan.action = $0
                    keep()
                    self.step = .stage
                }
            case .stage: stage
            }
        }
        .onAppear { env.sound.prepare() }
        .onChange(of: draft.trimmed.isEmpty && plan.cue.isEmpty || step == .stage) { _, isSafe in flow.draftAtRisk = !isSafe }
    }

    // MARK: Which plan

    private var choose: some View {
        MiniScreen(title: L10n.tr(plans.isEmpty ? "mini.stage.first" : "mini.stage.choose"),
                   subtitle: L10n.tr("mini.stage.choose.sub")) {
            VStack(spacing: Spacing.s) {
                if plans.isEmpty {
                    ForEach(PlanEditor.templates.indices, id: \.self) { index in
                        let template = PlanEditor.templates[index]
                        row(Plan(cue: template.0, action: template.1), isNew: true)
                    }
                } else {
                    ForEach(plans.prefix(5)) { row(Plan(cue: $0.ifCue, action: $0.thenAction), isNew: false) }
                }
            }
        } footer: {
            Button(L10n.tr("mini.stage.own")) { step = .cue }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.stage.own")
        }
    }

    private func row(_ choice: Plan, isNew: Bool) -> some View {
        Button {
            plan = choice
            if isNew { keep() }
            step = .stage
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(choice.cue.capitalizedFirst)
                Text(choice.action)
                    .font(TextRole.nunito(.medium, 16, .callout))
                    .foregroundStyle(Color.steady.textPrimary.opacity(0.8))
            }
            .privacySensitive()
        }
        .buttonStyle(MiniRowStyle())
        .accessibilityIdentifier("mini.stage.plan")
    }

    private func write(_ key: String, next: String, _ save: @escaping (String) -> Void) -> some View {
        MiniScreen(title: L10n.tr("mini.stage.\(key)"), subtitle: L10n.tr("mini.stage.\(key).sub")) {
            MiniPaper(placeholder: L10n.tr("mini.stage.\(key).placeholder"), text: $draft, lines: 1...3,
                      identifier: "mini.stage.\(key).text", focused: $focused)
        } footer: {
            Button(next) {
                focused = false
                let words = draft.trimmed
                draft = ""
                save(words)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(draft.trimmed.isEmpty)
            .opacity(draft.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.stage.next")
        }
    }

    /// The first plan goes to Zestaw too, so Emergency Mode can use it.
    private func keep() {
        context.insert(ToolkitItem(kind: ToolkitItem.planKind, title: plan.cue, ifCue: plan.cue, thenAction: plan.action,
                                   sortIndex: items.filter { $0.kindRaw == ToolkitItem.planKind }.count))
        try? context.save()
    }

    // MARK: On stage

    private var title: String {
        if isDone { return L10n.tr("mini.stage.done.\(min(rounds, Self.times))") }
        if isOpen { return plan.cue.capitalizedFirst }
        return L10n.tr(rounds == 0 ? "mini.stage.wait" : "mini.stage.again")
    }

    private var subtitle: String {
        if isDone { return plan.action.capitalizedFirst }
        if isOpen { return L10n.tr("mini.stage.now") }
        return L10n.tr(rounds == 0 ? "mini.stage.wait.sub" : "mini.stage.again.sub")
    }

    private var stage: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            StageView(isOpen: isOpen, isDone: isDone, rounds: rounds)
                .frame(height: 290)
                .accessibilityElement()
                .accessibilityLabel(L10n.tr(isOpen ? "mini.stage.open" : "mini.stage.closed"))
                .accessibilityIdentifier("mini.stage.curtain")
        } footer: {
            Button(plan.action.capitalizedFirst, action: act)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(!isOpen || isDone)
                .opacity(isOpen && !isDone ? 1 : 0.45)
                .privacySensitive()
                .accessibilityIdentifier("mini.stage.act")
        }
        .task(id: "\(rounds)-\(isDone)-\(paused)") { await run() }
    }

    /// Waits for a moment nobody can foresee, opens, and after the move closes again.
    private func run() async {
        guard !paused else { return }
        let speed = env.launch.timeScale
        if isDone {
            try? await Task.sleep(for: .seconds(1.7 / min(speed, 3)))
            guard !Task.isCancelled else { return }
            if rounds >= Self.times {
                flow.finish(L10n.tr("mini.stage.end"), L10n.f("mini.stage.end.sub", plan.cue.capitalizedFirst, plan.action), asks: false)
            } else {
                isOpen = false
                isDone = false
            }
        } else if !isOpen {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.6...4.2) / min(speed, 4)))
            guard !Task.isCancelled else { return }
            env.sound.play(.rip)
            env.haptics.play(.firm)
            isOpen = true
            AccessibilityNotification.Announcement(plan.cue).post()
        }
    }

    private func act() {
        guard isOpen, !isDone else { return }
        env.sound.play(.click)
        env.haptics.play(.tap)
        rounds += 1
        isDone = true
    }
}

/// A small stage with a red curtain. Behind it the trigger, then the move that answers it.
struct StageView: View {
    var isOpen = false
    var isDone = false
    var rounds = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    private static let size = CGSize(width: 366, height: 324)

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.size.width, geo.size.height / Self.size.height)
            ZStack(alignment: .topLeading) {
                Color.clear
                RoundedRectangle(cornerRadius: 10).fill(MiniPaint.hex(isDone ? 0x8FD6B4 : 0xFF9A7D))
                    .frame(width: 334, height: 270).offset(x: 16, y: 24)
                Group {
                    if isDone {
                        CheckMark().stroke(.white, style: StrokeStyle(lineWidth: 22, lineCap: .round, lineJoin: .round))
                            .transition(.opacity)
                    } else {
                        ExclamationMark().fill(MiniPaint.ink).transition(.opacity)
                    }
                }
                .frame(width: 112, height: 150)
                .offset(x: 127, y: 84)
                curtains
                RoundedRectangle(cornerRadius: 13).fill(MiniPaint.hex(0xF6C667))
                    .frame(width: 366, height: 26).offset(y: 8)
                HStack(spacing: 14) {
                    ForEach(0..<RehearsalView.times, id: \.self) { index in
                        Circle().fill(index < rounds ? MiniPaint.hex(0xF0A92E) : MiniPaint.ink.opacity(0.18))
                            .frame(width: 16, height: 16)
                    }
                }
                .frame(width: 366).offset(y: 306)
            }
            .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
            .animation(.easeOut(duration: 0.25), value: isDone)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    /// Folds gather at the sides. With reduced motion the curtain fades instead of rushing apart.
    private var curtains: some View {
        let calm = reduceMotion || sensoryMode
        let width = isOpen && !calm ? 0.13 : 1
        return ZStack {
            half.scaleEffect(x: width, anchor: .leading).frame(maxWidth: .infinity, alignment: .leading)
            half.scaleEffect(x: width, anchor: .trailing).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(width: 334, height: 270)
        .opacity(isOpen && calm ? 0 : 1)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .offset(x: 16, y: 24)
        .animation(calm ? .easeInOut(duration: 0.4) : .spring(response: 0.5, dampingFraction: 0.86), value: isOpen)
    }

    private var half: some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { index in
                Rectangle().fill(MiniPaint.hex(index % 2 == 0 ? 0xDB4664 : 0xC2314F))
            }
        }
        .frame(width: 167, height: 270)
    }
}

private struct ExclamationMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: CGRect(x: rect.midX - 20, y: rect.minY, width: 40, height: rect.height * 0.66), cornerRadius: 20)
        path.addEllipse(in: CGRect(x: rect.midX - 21, y: rect.maxY - 42, width: 42, height: 42))
        return path
    }
}

private struct CheckMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.34, y: rect.midY + rect.height * 0.26))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY - rect.height * 0.28))
        return path
    }
}
