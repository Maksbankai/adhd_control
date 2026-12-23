import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 7. Poczekalnia. Write it as it is, let it wait, decide later. Nothing is ever sent from here.
/// The letter is saved the moment it starts to wait and deleted as soon as the person decides.
struct WaitingRoomView: View {
    private enum Step: Hashable {
        case write, when, waiting, early, back, rewrite, trash
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.miniPaused) private var paused
    @State private var step: Step
    @State private var text: String
    @State private var calmer = ""
    @State private var createdAt: Date
    @State private var dueAt: Date
    @State private var itemID: UUID?
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// With `item`: a letter that waits, or has waited long enough.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _text = State(initialValue: item?.text ?? "")
        _createdAt = State(initialValue: item?.createdAt ?? Date())
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _step = State(initialValue: item.map { $0.isDue() ? Step.back : Step.early } ?? Step.write)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .write: write
            case .when: when
            case .waiting, .early: waiting
            case .back: returned
            case .rewrite: rewrite
            case .trash: trash
            }
        }
        .onAppear { if itemID != nil { env.reminders.clearDelivered() } }
        .onChange(of: atRisk) { _, risk in flow.draftAtRisk = risk }
        // The time runs out while the letter is on screen.
        .task(id: Tick(due: dueAt, active: (step == .waiting || step == .early) && !paused)) {
            guard step == .waiting || step == .early, !paused else { return }
            try? await Task.sleep(for: .seconds(max(0, dueAt.timeIntervalSinceNow)))
            if !Task.isCancelled { step = .back }
        }
    }

    private struct Tick: Equatable {
        let due: Date
        let active: Bool
    }

    /// Words that exist only on this screen.
    private var atRisk: Bool {
        switch step {
        case .write, .when: return itemID == nil && !text.trimmed.isEmpty
        case .rewrite: return !calmer.trimmed.isEmpty
        default: return false
        }
    }

    // MARK: Write

    private var write: some View {
        MiniScreen(title: L10n.tr("mini.wait.title"), subtitle: L10n.tr("mini.wait.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.wait.placeholder"), text: $text,
                      // Large letters: a lower sheet, so the button stays above the keyboard for longer.
                      lines: typeSize.isAccessibilitySize ? 3...8 : 6...12,
                      identifier: "mini.wait.text", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.wait.next")) {
                focused = false
                step = .when
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(text.trimmed.isEmpty)
            .opacity(text.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.wait.next")
            Button(L10n.tr("mini.wait.selfHarm")) {
                focused = false
                env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.wait.selfHarm")
        }
    }

    // MARK: When

    private var when: some View {
        MiniScreen(title: L10n.tr("mini.wait.when")) {
            EnvelopeView().frame(width: 260, height: 176)
        } footer: {
            ForEach(WaitChoice.allCases) { choice in
                Button { wait(choice) } label: {
                    HStack {
                        Text(L10n.tr("mini.wait.when.\(choice.rawValue)"))
                        Spacer()
                        Text(MiniTime.when(choice.date(from: Date())))
                            .font(TextRole.nunito(.medium, 15, .subheadline))
                            .foregroundStyle(Color.steady.textPrimary.opacity(0.75))
                    }
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.wait.when.\(choice.rawValue)")
            }
        }
    }

    private func wait(_ choice: WaitChoice) {
        let now = Date()
        dueAt = choice.date(from: now)
        createdAt = now
        if let itemID, let item = MiniStore.item(itemID, context) {
            item.dueAt = dueAt
            item.createdAt = now
        } else {
            let item = ReturnItem(gameID: .waitingRoom, text: text.trimmed, dueAt: dueAt, now: now)
            context.insert(item)
            itemID = item.id
        }
        try? context.save()
        flow.itemID = itemID
        step = .waiting
    }

    // MARK: Waiting

    private var waiting: some View {
        MiniScreen(title: L10n.tr(step == .early ? "mini.wait.early" : "mini.wait.waiting"),
                   subtitle: L10n.f("mini.wait.waiting.sub", MiniTime.when(dueAt))) {
            WaitingRing(from: createdAt, to: dueAt)
        } footer: {
            if step == .early {
                Button(L10n.tr("mini.wait.leave")) { env.closeMini() }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.wait.leave")
                Button(L10n.tr("mini.wait.openAnyway")) { step = .back }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.wait.openAnyway")
            } else if let itemID {
                ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() }
            }
        }
    }

    // MARK: Decide

    private var returned: some View {
        MiniScreen(title: L10n.tr("mini.wait.back")) {
            letter(text)
        } footer: {
            row("mini.wait.rewrite") { step = .rewrite }
            row("mini.wait.trash") {
                forget()
                step = .trash
            }
            row("mini.wait.copy") {
                Self.copy(text)
                forget()
                flow.finish(L10n.tr("mini.wait.copied"), L10n.tr("mini.wait.copied.sub"))
            }
            Button(L10n.tr("mini.wait.notYet")) { step = .when }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.wait.notYet")
        }
    }

    private func row(_ key: String, action: @escaping () -> Void) -> some View {
        Button(L10n.tr(key), action: action)
            .buttonStyle(MiniRowStyle())
            .accessibilityIdentifier(key)
    }

    private func letter(_ words: String) -> some View {
        Text(words)
            .font(TextRole.nunito(.medium, 18, .body))
            .foregroundStyle(Color.steady.textPrimary)
            .lineLimit(8)
            .privacySensitive()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.m + 4)
            .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
            .accessibilityIdentifier("mini.wait.letter")
    }

    /// Starts from an empty sheet: going over the angry version again would keep the anger warm.
    private var rewrite: some View {
        MiniScreen(title: L10n.tr("mini.wait.rewrite.title"), subtitle: L10n.tr("mini.wait.rewrite.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.wait.rewrite.placeholder"), text: $calmer, lines: 3...8,
                      identifier: "mini.wait.calmer", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.wait.rewrite.copy")) {
                focused = false
                Self.copy(calmer.trimmed)
                forget()
                flow.finish(L10n.tr("mini.wait.rewritten"), L10n.tr("mini.wait.rewritten.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(calmer.trimmed.isEmpty)
            .opacity(calmer.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.wait.rewrite.copy")
            Button(L10n.tr("mini.wait.rewrite.old")) { calmer = text }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.wait.rewrite.old")
        }
    }

    private var trash: some View {
        MiniScreen(title: L10n.tr("mini.wait.trashing")) {
            CrumpleView {
                env.haptics.play(.tap)
                flow.finish(L10n.tr("mini.wait.trashed"))
            }
        } footer: {
            EmptyView()
        }
    }

    /// The decision is made, so the words are not kept any longer.
    private func forget() {
        if let itemID, let item = MiniStore.item(itemID, context) { MiniStore.remove(item, context) }
        itemID = nil
        flow.itemID = nil
        env.reminders.sync(context)
    }

    /// This phone only, and gone from the clipboard after ten minutes.
    private static func copy(_ words: String) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: words]],
                                      options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)])
    }
}

/// "Tell me when it is time": asks for the permission only here, after the person has picked a time.
struct ReminderFooter: View {
    let itemID: UUID
    let dueAt: Date
    let onDone: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context

    var body: some View {
        switch env.reminders.permission {
        case .unknown:
            Button(L10n.f("mini.remind.ask", MiniTime.when(dueAt))) {
                Task {
                    await env.reminders.ask()
                    if env.reminders.permission == .allowed { remind(true) }
                }
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.remind.ask")
            Button(L10n.tr("mini.remind.no"), action: onDone)
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.remind.no")
        case .allowed:
            caption(L10n.tr("mini.remind.on"))
                .onAppear { remind(true) }
            Button(L10n.tr("common.done"), action: onDone)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.remind.done")
            Button(L10n.tr("mini.remind.no")) {
                remind(false)
                onDone()
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.remind.no")
        case .denied:
            caption(L10n.tr("mini.remind.denied"))
            Button(L10n.tr("common.done"), action: onDone)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.remind.done")
        }
    }

    private func caption(_ words: String) -> some View {
        Text(words)
            .font(TextRole.nunito(.bold, 16, .callout))
            .foregroundStyle(Color.steady.textPrimary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("mini.remind.note")
    }

    private func remind(_ on: Bool) {
        guard let item = MiniStore.item(itemID, context) else { return }
        item.wantsReminder = on
        try? context.save()
        env.reminders.sync(context)
    }
}

/// The envelope with the time around it.
private struct WaitingRing: View {
    let from: Date
    let to: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { timeline in
            let whole = max(1, to.timeIntervalSince(from))
            let done = min(1, max(0.02, timeline.date.timeIntervalSince(from) / whole))
            ZStack {
                Circle().stroke(Color.steady.surfacePrimary.opacity(0.7), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: done)
                    .stroke(Color.steady.accentFill, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                EnvelopeView().frame(width: 156, height: 106)
            }
        }
        .frame(width: 250, height: 250)
        .accessibilityHidden(true)
    }
}

struct EnvelopeView: View {
    var isOpen = false

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height, r = h * 0.09
            let body = Path(roundedRect: CGRect(x: 0, y: 0, width: w, height: h), cornerRadius: r, style: .continuous)
            context.fill(body, with: .color(MiniPaint.paper))
            var folds = Path()
            folds.move(to: CGPoint(x: r * 0.4, y: h - r * 0.5))
            folds.addLine(to: CGPoint(x: w * 0.4, y: h * 0.52))
            folds.move(to: CGPoint(x: w - r * 0.4, y: h - r * 0.5))
            folds.addLine(to: CGPoint(x: w * 0.6, y: h * 0.52))
            context.stroke(folds, with: .color(MiniPaint.paperEdge), lineWidth: 2.5)
            var flap = Path()
            flap.move(to: CGPoint(x: r * 0.4, y: r * 0.5))
            flap.addLine(to: CGPoint(x: w * 0.45, y: h * 0.56))
            flap.addQuadCurve(to: CGPoint(x: w * 0.55, y: h * 0.56), control: CGPoint(x: w * 0.5, y: h * 0.63))
            flap.addLine(to: CGPoint(x: w - r * 0.4, y: r * 0.5))
            if !isOpen {
                var filled = flap
                filled.closeSubpath()
                context.clip(to: body)
                context.fill(filled, with: .color(MiniPaint.paperFlap))
            }
            context.stroke(flap, with: .color(MiniPaint.paperEdge),
                           style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        .overlay {
            if !isOpen {
                // Sealed with a small pearl.
                GeometryReader { geo in
                    Circle()
                        .fill(RadialGradient(colors: [Color.steady.accentSoft, Color.steady.accentFill],
                                             center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0,
                                             endRadius: geo.size.height * 0.16))
                        .frame(width: geo.size.height * 0.24, height: geo.size.height * 0.24)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.56)
                }
            }
        }
        .shadow(color: .black.opacity(0.12), radius: 16, y: 10)
        .accessibilityHidden(true)
    }
}

/// The sheet crumples into a ball and drops out of the picture.
private struct CrumpleView: View {
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var crumple: CGFloat = 0
    @State private var fall: CGFloat = 0

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        CrumpledSheet(amount: crumple)
            .fill(MiniPaint.paper)
            .overlay { Creases(amount: crumple).stroke(MiniPaint.paperEdge, lineWidth: 2) }
            .frame(width: 230, height: 230)
            .rotationEffect(.degrees(calm ? 0 : Double(crumple) * 24 + Double(fall) * 120))
            .shadow(color: .black.opacity(0.12), radius: 12, y: 8)
            .offset(y: calm ? 0 : fall * 520)
            .opacity(calm ? 1 - fall : 1)
            .frame(height: 260)
            .accessibilityHidden(true)
            .task {
                withAnimation(calm ? nil : .easeInOut(duration: 0.8)) { crumple = 1 }
                try? await Task.sleep(for: .milliseconds(850))
                withAnimation(.easeIn(duration: 0.5)) { fall = 1 }
                try? await Task.sleep(for: .milliseconds(520))
                if !Task.isCancelled { onDone() }
            }
    }
}

/// 0: a flat square sheet. 1: a crumpled ball.
private struct CrumpledSheet: Shape {
    var amount: CGFloat

    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let points = 28
        let half = min(rect.width, rect.height) / 2
        var path = Path()
        for i in 0..<points {
            let a = CGFloat(i) / CGFloat(points) * 2 * .pi
            let square = half * min(1.35, 1 / max(abs(cos(a)), abs(sin(a)))) * 0.92
            let ball = half * (0.38 + 0.11 * noise(i))
            let r = square + (ball - square) * amount
            let point = CGPoint(x: rect.midX + cos(a) * r, y: rect.midY + sin(a) * r)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

private struct Creases: Shape {
    var amount: CGFloat

    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let reach = min(rect.width, rect.height) * 0.3
        for i in 0..<8 {
            let from = CGPoint(x: rect.midX + (noise(i) - 0.5) * reach, y: rect.midY + (noise(i + 9) - 0.5) * reach)
            let to = CGPoint(x: rect.midX + (noise(i + 20) - 0.5) * reach * 1.6,
                             y: rect.midY + (noise(i + 30) - 0.5) * reach * 1.6)
            path.move(to: from)
            path.addLine(to: CGPoint(x: from.x + (to.x - from.x) * amount, y: from.y + (to.y - from.y) * amount))
        }
        return path
    }
}

/// The same "random" 0–1 for the same number, so a shape does not flicker between frames.
private func noise(_ i: Int) -> CGFloat {
    let x = sin(Double(i) * 127.1 + 11.7) * 43758.5453
    return CGFloat(x - x.rounded(.down))
}
