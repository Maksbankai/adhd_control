import Charts
import SwiftData
import SwiftUI

enum StatsRange: String, CaseIterable, Identifiable {
    case week, month, all
    var id: String { rawValue }

    var title: String {
        L10n.tr("stats.range.\(rawValue)")
    }

    func includes(_ date: Date, now: Date) -> Bool {
        switch self {
        case .week: return now.timeIntervalSince(date) <= 7 * 86_400
        case .month: return now.timeIntervalSince(date) <= 30 * 86_400
        case .all: return true
        }
    }
}

/// Pure summary of what the user entered. No scores, no streaks, no judgement.
struct StatsSummary: Equatable {
    struct Tool: Equatable, Identifiable {
        var id: ExerciseID
        var uses: Int
        var helped: Int
        var averageBefore: Double?
        var averageAfter: Double?
    }

    var sessions = 0
    var completed = 0
    var stoppedEarly = 0
    var supportOpened = 0
    var averageBefore: Double?
    var averageAfter: Double?
    /// Answers to "Did you avoid doing the thing you felt the urge to do?"
    var urgeAvoided = 0
    var urgePartly = 0
    var urgeActedOn = 0
    var urgeAnswered: Int { urgeAvoided + urgePartly + urgeActedOn }
    var tools: [Tool] = []
    var triggers: [(name: String, count: Int)] = []

    static func == (a: StatsSummary, b: StatsSummary) -> Bool {
        a.sessions == b.sessions && a.completed == b.completed && a.stoppedEarly == b.stoppedEarly
            && a.supportOpened == b.supportOpened && a.tools == b.tools
            && a.urgeAvoided == b.urgeAvoided && a.urgePartly == b.urgePartly && a.urgeActedOn == b.urgeActedOn
            && a.triggers.map(\.name) == b.triggers.map(\.name)
    }

    static func make(sessions: [EmergencySession], feedback: [ExerciseFeedback], journal: [JournalEntry],
                     range: StatsRange, now: Date) -> StatsSummary {
        var s = StatsSummary()
        let inRange = sessions.filter { range.includes($0.startedAt, now: now) }
        s.sessions = inRange.count
        s.completed = inRange.filter { $0.outcome == .completed }.count
        s.stoppedEarly = inRange.filter { $0.outcome == .exited || $0.outcome == .abandoned }.count
        s.supportOpened = inRange.filter { $0.crisisShown }.count
        s.urgeAvoided = inRange.filter { $0.urgeOutcome == .yes }.count
        s.urgePartly = inRange.filter { $0.urgeOutcome == .partly }.count
        s.urgeActedOn = inRange.filter { $0.urgeOutcome == .no }.count
        let paired = inRange.compactMap { session -> (Int, Int)? in
            guard let before = session.initialIntensity, let after = session.finalIntensity else { return nil }
            return (before, after)
        }
        if !paired.isEmpty {
            s.averageBefore = Double(paired.map(\.0).reduce(0, +)) / Double(paired.count)
            s.averageAfter = Double(paired.map(\.1).reduce(0, +)) / Double(paired.count)
        }

        let ratings = feedback.filter { range.includes($0.ratedAt, now: now) }
        let grouped = Dictionary(grouping: ratings.compactMap { f -> (ExerciseID, ExerciseFeedback)? in
            guard let id = f.exerciseID else { return nil }
            return (id, f)
        }, by: { $0.0 })
        var tools: [Tool] = []
        for (id, pairs) in grouped where pairs.count >= 3 {
            let items = pairs.map(\.1)
            let both = items.filter { $0.intensityBefore != nil && $0.intensityAfter != nil }
            var tool = Tool(id: id, uses: items.count, helped: items.filter { $0.rating == .helped }.count)
            if !both.isEmpty {
                tool.averageBefore = Double(both.compactMap(\.intensityBefore).reduce(0, +)) / Double(both.count)
                tool.averageAfter = Double(both.compactMap(\.intensityAfter).reduce(0, +)) / Double(both.count)
            }
            tools.append(tool)
        }
        s.tools = tools.sorted { a, b in
            if a.helped != b.helped { return a.helped > b.helped }
            return ExerciseCatalog.exercise(a.id).catalogIndex < ExerciseCatalog.exercise(b.id).catalogIndex
        }

        var counts: [String: Int] = [:]
        for entry in journal where range.includes(entry.createdAt, now: now) {
            for name in entry.triggerNames { counts[name, default: 0] += 1 }
        }
        s.triggers = counts.map { (name: $0.key, count: $0.value) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.name < $1.name }
        return s
    }
}

struct StatsView: View {
    @Query private var sessions: [EmergencySession]
    @Query private var feedback: [ExerciseFeedback]
    @Query private var journal: [JournalEntry]
    @State private var range: StatsRange = .month

    private var summary: StatsSummary {
        StatsSummary.make(sessions: sessions, feedback: feedback, journal: journal, range: range, now: Date())
    }

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = AppLanguage.current.locale
        return calendar
    }

    /// Emergency sessions per weekday in the selected range, in the calendar's weekday order.
    private var weekdayBars: [(label: String, full: String, count: Int)] {
        let now = Date()
        let inRange = sessions.filter { range.includes($0.startedAt, now: now) }
        var counts = [Int](repeating: 0, count: 7)
        for session in inRange { counts[calendar.component(.weekday, from: session.startedAt) - 1] += 1 }
        let short = calendar.shortStandaloneWeekdaySymbols
        let full = calendar.standaloneWeekdaySymbols
        return (0..<7).map { offset in
            let index = (calendar.firstWeekday - 1 + offset) % 7
            return (label: short[index], full: full[index], count: counts[index])
        }
    }

    private var kicker: String { L10n.tr("stats.kicker.\(range.rawValue)") }

    var body: some View {
        let s = summary
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: L10n.tr("tab.insights"), kicker: kicker)

                SegmentedPill(options: StatsRange.allCases.map { (value: $0, title: $0.title) },
                              selection: $range, identifier: "stats.range")
                    .padding(.bottom, Spacing.l)

                statement(s)
                weekdaySection

                EditorialSectionTitle(title: L10n.tr("stats.emergencyMode"))
                EditorialDivider()
                statRow(L10n.tr("stats.timesUsed"), "\(s.sessions)", id: "stats.sessions")
                statRow(L10n.tr("stats.finished"), "\(s.completed)", id: "stats.completed")
                statRow(L10n.tr("stats.stoppedEarly"), "\(s.stoppedEarly)", id: "stats.stoppedEarly")
                statRow(L10n.tr("stats.supportOpened"), "\(s.supportOpened)", id: "stats.support")
                note(L10n.tr("stats.stoppingEarlyFine"))

                EditorialSectionTitle(title: L10n.tr("stats.beforeAfter"))
                if let before = s.averageBefore, let after = s.averageAfter {
                    beforeAfterChart(before: before, after: after)
                } else {
                    note(L10n.tr("stats.beforeAfter.empty"))
                }

                EditorialSectionTitle(title: L10n.tr("stats.urge.title"))
                if s.urgeAnswered == 0 {
                    note(L10n.tr("stats.urge.empty"))
                } else {
                    EditorialDivider()
                    statRow(UrgeOutcome.yes.title, "\(s.urgeAvoided)", id: "stats.urge.yes")
                    statRow(UrgeOutcome.partly.title, "\(s.urgePartly)", id: "stats.urge.partly")
                    statRow(UrgeOutcome.no.title, "\(s.urgeActedOn)", id: "stats.urge.no")
                }
                note(L10n.tr("stats.urge.note"))

                EditorialSectionTitle(title: L10n.tr("stats.whatHelped"))
                if s.tools.isEmpty {
                    note(L10n.tr("stats.whatHelped.empty"))
                } else {
                    EditorialDivider()
                }
                ForEach(s.tools) { tool in
                    EditorialRow(title: ExerciseCatalog.exercise(tool.id).name, subtitle: toolText(tool))
                        .accessibilityElement(children: .combine)
                    EditorialDivider()
                }

                EditorialSectionTitle(title: L10n.tr("stats.triggers"))
                if s.triggers.isEmpty {
                    note(L10n.tr("stats.triggers.empty"))
                } else {
                    EditorialDivider()
                }
                ForEach(Array(s.triggers.prefix(8).enumerated()), id: \.offset) { _, item in
                    statRow(item.name, "\(item.count)", id: "stats.trigger")
                }

                Text(L10n.tr("stats.footer"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.l)
            }
            .padding(.horizontal, Spacing.margin)
        }
        .editorialScreen(title: L10n.tr("tab.insights"))
    }

    // MARK: - Pieces

    /// One sentence; the key number carries an accent underline.
    @ViewBuilder
    private func statement(_ s: StatsSummary) -> some View {
        let parts = statementParts(s)
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let key = parts.key, let range = parts.text.range(of: key, options: .backwards) {
                let before = String(parts.text[..<range.lowerBound])
                let after = String(parts.text[range.upperBound...])
                Text("\(before)\(Text(key).underline(true, color: Color.steady.accentFill))\(after)")
                    .textRole(.statement)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(parts.text)
                    .textRole(.statement)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Spacing.m)
        .accessibilityElement(children: .combine)
    }

    private func statementParts(_ s: StatsSummary) -> (text: String, key: String?) {
        if let before = s.averageBefore, let after = s.averageAfter {
            let b = oneDecimal(before), a = oneDecimal(after)
            return (L10n.f("stats.statement.change", b, a), a)
        }
        if s.sessions > 0 {
            let n = "\(s.sessions)"
            return (L10n.f("stats.statement.sessions", n), n)
        }
        return (L10n.tr("stats.statement.none"), nil)
    }

    @ViewBuilder
    private var weekdaySection: some View {
        let bars = weekdayBars
        if let top = bars.max(by: { $0.count < $1.count }), top.count > 0 {
            let pattern = L10n.f("stats.pattern", top.full)
            Chart {
                ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                    BarMark(x: .value(L10n.tr("stats.chart.when"), bar.label),
                            y: .value(L10n.tr("stats.chart.average"), bar.count))
                        .foregroundStyle(Color.steady.accentFill)
                        .cornerRadius(4)
                }
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().foregroundStyle(Color.steady.textSecondary)
                }
            }
            .frame(height: 120)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(bars.map { "\($0.full): \($0.count)" }.joined(separator: ", "))
            Text(pattern)
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.s)
        }
    }

    private func beforeAfterChart(before: Double, after: Double) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Chart {
                BarMark(x: .value(L10n.tr("stats.chart.when"), L10n.tr("stats.chart.before")),
                        y: .value(L10n.tr("stats.chart.average"), before))
                    .foregroundStyle(Color.steady.accentPrimary)
                    .cornerRadius(4)
                BarMark(x: .value(L10n.tr("stats.chart.when"), L10n.tr("stats.chart.after")),
                        y: .value(L10n.tr("stats.chart.average"), after))
                    .foregroundStyle(Color.steady.accentFill)
                    .cornerRadius(4)
            }
            .chartYScale(domain: 0.0...10.0)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().foregroundStyle(Color.steady.textSecondary)
                }
            }
            .chartYAxis {
                AxisMarks(values: [0, 5, 10]) { _ in
                    AxisGridLine().foregroundStyle(Color.steady.textPrimary.opacity(0.12))
                    AxisValueLabel().foregroundStyle(Color.steady.textSecondary)
                }
            }
            .frame(height: 160)
            .accessibilityLabel(L10n.f("stats.chart.label", oneDecimal(before), oneDecimal(after)))
            Text(L10n.f("stats.averageChange", oneDecimal(before), oneDecimal(after)))
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Spacing.xs)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .textRole(.metadata)
            .foregroundStyle(Color.steady.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.sm)
    }

    private func statRow(_ title: String, _ value: String, id: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                Text(title)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(value)
                    .font(TextRole.pally(.bold, 20, .title3))
                    .monospacedDigit()
                    .foregroundStyle(Color.steady.accentStrong)
            }
            .padding(.vertical, Spacing.sm)
            .frame(minHeight: HitTarget.minimum)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(id)
            EditorialDivider()
        }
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
