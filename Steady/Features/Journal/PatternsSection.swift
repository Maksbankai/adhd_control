import Charts
import SwiftData
import SwiftUI

/// Counts of what the person entered. No scores, no judgement.
struct PatternsSection: View {
    @Query private var sessions: [EmergencySession]
    @Query private var feedback: [ExerciseFeedback]
    @Query private var journal: [JournalEntry]
    @State private var range: StatsRange = .month

    var body: some View {
        let summary = StatsSummary.make(sessions: sessions, feedback: feedback, journal: journal, range: range, now: Date())
        VStack(alignment: .leading, spacing: Space.xl) {
            HStack(spacing: Space.s) {
                ForEach(StatsRange.allCases) { item in
                    Chip(title: item.title, isSelected: range == item, identifier: "stats.range.\(item.rawValue)") {
                        range = item
                    }
                }
            }
            Text(statement(summary))
                .type(.instruction)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("stats.statement")
            if let before = summary.averageBefore, let after = summary.averageAfter {
                change(before: before, after: after)
            }
            weekdays
            Panel(L10n.tr("stats.emergencyMode"), note: L10n.tr("stats.stoppingEarlyFine")) {
                stat(L10n.tr("stats.timesUsed"), summary.sessions, id: "stats.sessions")
                stat(L10n.tr("stats.finished"), summary.completed, id: "stats.completed")
                stat(L10n.tr("stats.stoppedEarly"), summary.stoppedEarly, id: "stats.stoppedEarly")
                stat(L10n.tr("stats.supportOpened"), summary.supportOpened, id: "stats.support")
            }
            Panel(L10n.tr("stats.urge.title"), note: L10n.tr("stats.urge.note")) {
                if summary.urgeAnswered == 0 {
                    empty(L10n.tr("stats.urge.empty"))
                } else {
                    stat(UrgeOutcome.yes.title, summary.urgeAvoided, id: "stats.urge.yes")
                    stat(UrgeOutcome.partly.title, summary.urgePartly, id: "stats.urge.partly")
                    stat(UrgeOutcome.no.title, summary.urgeActedOn, id: "stats.urge.no")
                }
            }
            Panel(L10n.tr("stats.whatHelped")) {
                if summary.tools.isEmpty { empty(L10n.tr("stats.whatHelped.empty")) }
                ForEach(summary.tools) { tool in
                    Row(ExerciseCatalog.exercise(tool.id).name, subtitle: toolText(tool))
                        .accessibilityElement(children: .combine)
                }
            }
            Panel(L10n.tr("stats.triggers")) {
                if summary.triggers.isEmpty { empty(L10n.tr("stats.triggers.empty")) }
                ForEach(summary.triggers.prefix(8), id: \.name) { stat($0.name, $0.count, id: "stats.trigger") }
                NavigationLink { TriggersView() } label: {
                    Row(L10n.tr("journal.myTriggers"), chevron: true)
                }
                .buttonStyle(PressStyle())
                .accessibilityIdentifier("journal.triggers")
            }
            Note(L10n.tr("stats.footer"))
        }
    }

    private func statement(_ s: StatsSummary) -> String {
        if let before = s.averageBefore, let after = s.averageAfter {
            return L10n.f("stats.statement.change", oneDecimal(before), oneDecimal(after))
        }
        return s.sessions > 0 ? L10n.f("stats.statement.sessions", "\(s.sessions)") : L10n.tr("stats.statement.none")
    }

    /// The same thread at the start and at the end.
    private func change(before: Double, after: Double) -> some View {
        HStack(spacing: Space.m) {
            knot(before, L10n.tr("stats.chart.before"))
            knot(after, L10n.tr("stats.chart.after"))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("stats.chart.label", oneDecimal(before), oneDecimal(after)))
        .accessibilityIdentifier("stats.change")
    }

    private func knot(_ value: Double, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).type(.small)
                Spacer(minLength: Space.xs)
                Text(oneDecimal(value)).type(.digits)
            }
            ThreadGlyph(tangle: value / 10, ground: .feeling(value / 10), width: 6).frame(height: 96)
        }
        .padding(Space.l)
        .background(Color.feeling(value / 10), in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }

    @ViewBuilder
    private var weekdays: some View {
        let bars = weekdayBars
        if let top = bars.max(by: { $0.count < $1.count }), top.count > 0 {
            VStack(alignment: .leading, spacing: Space.m) {
                Text(L10n.f("stats.pattern", top.full)).type(.heading).fixedSize(horizontal: false, vertical: true)
                Chart(bars, id: \.full) { bar in
                    BarMark(x: .value(L10n.tr("stats.chart.when"), bar.short),
                            y: .value(L10n.tr("stats.timesUsed"), bar.count), width: .ratio(0.5))
                        .foregroundStyle(bar.count == top.count ? Color.lab.ink : Color.lab.outline)
                        .cornerRadius(8)
                }
                .chartYAxis(.hidden)
                .chartXAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(Color.lab.ink) } }
                .frame(height: 120)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(bars.map { "\($0.full): \($0.count)" }.joined(separator: ", "))
            }
        }
    }

    /// Calming sessions per weekday, starting with the calendar's first weekday.
    private var weekdayBars: [(short: String, full: String, count: Int)] {
        var calendar = Calendar.current
        calendar.locale = AppLanguage.current.locale
        let now = Date()
        var counts = [Int](repeating: 0, count: 7)
        for session in sessions where range.includes(session.startedAt, now: now) {
            counts[calendar.component(.weekday, from: session.startedAt) - 1] += 1
        }
        let short = calendar.shortStandaloneWeekdaySymbols, full = calendar.standaloneWeekdaySymbols
        return (0..<7).map { offset in
            let index = (calendar.firstWeekday - 1 + offset) % 7
            return (short[index], full[index], counts[index])
        }
    }

    private func empty(_ text: String) -> some View {
        Note(text).padding(Space.l)
    }

    private func stat(_ title: String, _ value: Int, id: String) -> some View {
        Row(title, trailing: { Text("\(value)").type(.digits) })
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(id)
    }

    private func toolText(_ tool: StatsSummary.Tool) -> String {
        var text = L10n.plural("stats.tool.helped", tool.uses, "\(tool.helped)")
        if let before = tool.averageBefore, let after = tool.averageAfter {
            text += " · " + L10n.f("stats.tool.change", oneDecimal(before), oneDecimal(after))
        }
        return text
    }

    private func oneDecimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(AppLanguage.current.locale))
    }
}

/// Triggers in the person's own words. Renaming to an existing name merges the two.
struct TriggersView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TriggerItem.name) private var triggers: [TriggerItem]
    @Query private var entries: [JournalEntry]
    @State private var newName = ""
    @State private var renaming: TriggerItem?
    @State private var renameText = ""

    /// Suggestions only. Once added, a trigger is the user's own words in their language.
    private var ideas: [String] {
        (0..<6).map { L10n.tr("triggers.idea.\($0)") }.filter { idea in !triggers.contains { $0.name == idea } }
    }

    var body: some View {
        Screen(title: L10n.tr("journal.myTriggers")) {
            if triggers.isEmpty {
                Text(L10n.tr("triggers.empty")).type(.body).fixedSize(horizontal: false, vertical: true)
            } else {
                Panel {
                    ForEach(triggers) { trigger in
                        Row(trigger.name, subtitle: detail(for: trigger.name), trailing: {
                            Menu {
                                Button(L10n.tr("triggers.rename")) {
                                    renameText = trigger.name
                                    renaming = trigger
                                }
                                Button(L10n.tr("common.delete"), role: .destructive) {
                                    context.delete(trigger)
                                    try? context.save()
                                }
                            } label: {
                                SolarIcon("menu-dots-bold").foregroundStyle(Color.lab.inkSoft).frame(width: 44, height: 44)
                            }
                            .accessibilityLabel(L10n.f("common.moreFor", trigger.name))
                        })
                    }
                }
            }
            VStack(spacing: Space.m) {
                TextField(L10n.tr("triggers.addPlaceholder"), text: $newName)
                    .labField()
                    .onSubmit { add(newName) }
                    .accessibilityIdentifier("trigger.name")
                Button(L10n.tr("common.add")) { add(newName) }
                    .buttonStyle(MainButtonStyle())
                    .disabled(newName.trimmed.isEmpty)
                    .accessibilityIdentifier("trigger.add")
            }
            if !ideas.isEmpty {
                VStack(alignment: .leading, spacing: Space.m) {
                    Text(L10n.tr("triggers.ideas")).type(.heading).accessibilityAddTraits(.isHeader)
                    Flow { ForEach(ideas, id: \.self) { idea in Chip(title: idea, isSelected: false) { add(idea) } } }
                }
            }
        }
        .alert(L10n.tr("triggers.renameTitle"),
               isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField(L10n.tr("contacts.name"), text: $renameText)
            Button(L10n.tr("common.save"), action: rename)
            Button(L10n.tr("common.cancel"), role: .cancel) { renaming = nil }
        } message: {
            Text(L10n.tr("triggers.renameMessage"))
        }
    }

    private func detail(for name: String) -> String {
        let matching = entries.filter { $0.triggerNames.contains(name) }
        guard let last = matching.map(\.createdAt).max() else { return L10n.tr("triggers.notLogged") }
        let date = last.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(AppLanguage.current.locale))
        return L10n.plural("triggers.logged", matching.count, date)
    }

    private func add(_ raw: String) {
        let name = String(raw.trimmed.prefix(60))
        guard !name.isEmpty, !triggers.contains(where: { $0.name == name }) else { return }
        context.insert(TriggerItem(name: name))
        try? context.save()
        newName = ""
    }

    private func rename() {
        guard let trigger = renaming else { return }
        let newValue = renameText.trimmed, oldValue = trigger.name
        renaming = nil
        guard !newValue.isEmpty, newValue != oldValue else { return }
        for entry in entries where entry.triggerNames.contains(oldValue) {
            entry.triggerNames = Set(entry.triggerNames).subtracting([oldValue]).union([newValue]).sorted()
        }
        if triggers.contains(where: { $0.name == newValue && $0 !== trigger }) {
            context.delete(trigger)
        } else {
            trigger.name = newValue
        }
        try? context.save()
    }
}
