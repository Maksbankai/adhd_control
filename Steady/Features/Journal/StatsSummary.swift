import Foundation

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
