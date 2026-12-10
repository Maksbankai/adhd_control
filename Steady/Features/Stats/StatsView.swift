import Charts
import SwiftData
import SwiftUI

enum StatsRange: String, CaseIterable, Identifiable {
    case week, month, all
    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "7 days"
        case .month: return "30 days"
        case .all: return "All"
        }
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

    var body: some View {
        let s = summary
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Picker("Range", selection: $range) {
                    ForEach(StatsRange.allCases) { r in
                        Text(r.title).tag(r)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("stats.range")

                Card {
                    Text("Emergency Mode")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    statRow("Times used", "\(s.sessions)", id: "stats.sessions")
                    statRow("Finished", "\(s.completed)", id: "stats.completed")
                    statRow("Stopped early", "\(s.stoppedEarly)", id: "stats.stoppedEarly")
                    statRow("Opened support numbers", "\(s.supportOpened)", id: "stats.support")
                    Text("Stopping early is fine. Using it at all is the point.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }

                Card {
                    Text("Intensity before and after")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    if let before = s.averageBefore, let after = s.averageAfter {
                        Chart {
                            BarMark(x: .value("When", "Before"), y: .value("Average", before))
                                .foregroundStyle(Color.calmPrimary)
                            BarMark(x: .value("When", "After"), y: .value("Average", after))
                                .foregroundStyle(Color.accentWarm)
                        }
                        .chartYScale(domain: 0.0...10.0)
                        .frame(height: 180)
                        .accessibilityLabel("Average intensity before \(oneDecimal(before)), after \(oneDecimal(after))")
                        Text("On average your rating went from \(oneDecimal(before)) to \(oneDecimal(after)).")
                            .font(.callout)
                            .foregroundStyle(Color.textPrimary)
                    } else {
                        Text("Shows up after a session where you gave a rating at the start and the end.")
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    }
                }

                Card {
                    Text("Did you avoid acting on the urge?")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    if s.urgeAnswered == 0 {
                        Text("Shows up after you answer this optional question at the end of a session.")
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    } else {
                        statRow("Yes", "\(s.urgeAvoided)", id: "stats.urge.yes")
                        statRow("Partly", "\(s.urgePartly)", id: "stats.urge.partly")
                        statRow("No", "\(s.urgeActedOn)", id: "stats.urge.no")
                    }
                    Text("How you rate a feeling is one signal. What you did is another.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }

                Card {
                    Text("What helped you")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    if s.tools.isEmpty {
                        Text("Tools appear here after 3 or more ratings.")
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    }
                    ForEach(s.tools) { tool in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ExerciseCatalog.exercise(tool.id).name)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Color.textPrimary)
                            Text(toolText(tool))
                                .font(.footnote)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                Card {
                    Text("Common triggers")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    if s.triggers.isEmpty {
                        Text("Triggers you add to journal notes appear here.")
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                    }
                    ForEach(Array(s.triggers.prefix(8).enumerated()), id: \.offset) { _, item in
                        statRow(item.name, "\(item.count)", id: "stats.trigger")
                    }
                }

                Text("These numbers come only from what you entered. They are not an assessment.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(Spacing.margin)
        }
        .background(Color.bgBase.ignoresSafeArea())
        .navigationTitle("Stats")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statRow(_ title: String, _ value: String, id: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Text(value)
                .font(.body.monospacedDigit().weight(.semibold))
                .foregroundStyle(Color.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    private func toolText(_ tool: StatsSummary.Tool) -> String {
        var text = "Helped \(tool.helped) of \(tool.uses) times"
        if let before = tool.averageBefore, let after = tool.averageAfter {
            text += " · rating went from \(oneDecimal(before)) to \(oneDecimal(after)) on average"
        }
        return text
    }

    private func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}
