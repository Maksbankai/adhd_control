import SwiftData
import SwiftUI

/// What happened, and what repeats. Both live in one place because one grows out of the other.
struct JournalView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        @Bindable var router = env.router
        NavigationStack {
            Screen(title: L10n.tr("tab.journal"), isRoot: true) {
                SegmentBar(options: JournalSegment.allCases.map {
                    (value: $0, title: L10n.tr("journal.segment.\($0.rawValue)"), id: "journal.segment.\($0.rawValue)")
                }, selection: $router.journalSegment)
                switch router.journalSegment {
                case .entries: JournalEntriesSection()
                case .patterns: PatternsSection()
                }
            }
        }
    }
}

private struct JournalEntriesSection: View {
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]
    @Query private var profiles: [UserProfile]
    @Query private var sessions: [EmergencySession]
    @State private var sheet: EditorTarget?

    private enum EditorTarget: Identifiable {
        case new, edit(JournalEntry)
        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let entry): return entry.id.uuidString
            }
        }
    }

    private var days: [(day: Date, entries: [JournalEntry])] {
        let groups = Dictionary(grouping: entries) { Calendar.current.startOfDay(for: $0.createdAt) }
        return groups.keys.sorted(by: >).map { ($0, groups[$0] ?? []) }
    }

    var body: some View {
        if profiles.first?.storeHistory == false {
            Text(L10n.tr("journal.notStoring")).type(.body).fixedSize(horizontal: false, vertical: true)
        } else {
            WeekThreads(sessions: sessions, entries: entries)
            Button(L10n.tr("journal.newNote")) { sheet = .new }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("journal.add")
                .sheet(item: $sheet) { target in
                    switch target {
                    case .new: JournalEntryEditor(entry: nil, sessionID: nil, presetIntensity: nil)
                    case .edit(let entry):
                        JournalEntryEditor(entry: entry, sessionID: entry.sessionID, presetIntensity: nil)
                    }
                }
            if entries.isEmpty {
                Text(L10n.tr("journal.empty")).type(.body).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(days, id: \.day) { day in
                Panel(dayTitle(day.day)) {
                    ForEach(day.entries) { entry in
                        Button { sheet = .edit(entry) } label: { row(entry) }
                            .buttonStyle(PressStyle())
                            .accessibilityIdentifier("journal.entry")
                    }
                }
            }
        }
    }

    private func dayTitle(_ day: Date) -> String {
        day.formatted(Date.FormatStyle().weekday(.wide).day().month(.wide).locale(AppLanguage.current.locale))
            .capitalizedFirst
    }

    private func row(_ entry: JournalEntry) -> some View {
        let session = entry.sessionID.flatMap { id in sessions.first { $0.id == id } }
        let before = entry.intensity ?? session?.initialIntensity
        let after = entry.intensityAfter ?? session?.finalIntensity
        let texts = [entry.note, entry.urge, entry.response, entry.helped, entry.didNotHelp].filter { !$0.isEmpty }
        let feeling = entry.emotion.flatMap { $0.isEmpty ? nil : JournalEntryEditor.emotionTitle($0) }
        let time = entry.createdAt.formatted(Date.FormatStyle(date: .omitted, time: .shortened)
            .locale(AppLanguage.current.locale))
        return Row(feeling ?? texts.first ?? time,
                   subtitle: feeling == nil ? (texts.isEmpty ? nil : time) : ([time] + texts.prefix(1)).joined(separator: " · "),
                   leading: { if let level = before ?? after { KnotTile(level: Double(level) / 10) } },
                   trailing: {
            if let before, let after, before != after {
                Text("\(before) → \(after)")
                    .type(.row)
                    .accessibilityLabel(L10n.f("journal.intensityChange", "\(before)", "\(after)"))
            } else if let level = before ?? after {
                Text("\(level)").type(.row).accessibilityLabel(L10n.f("journal.intensity", "\(level)"))
            }
        })
    }
}

/// The last seven days as seven small threads: tight on a hard day, loose on an easier one,
/// an empty ring when nothing was written down. No totals, no streaks.
private struct WeekThreads: View {
    let sessions: [EmergencySession]
    let entries: [JournalEntry]
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Day: Identifiable {
        let id: Date
        let level: Int?
    }

    private var days: [Day] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { back in
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { return nil }
            let values = sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: day) }.compactMap(\.initialIntensity)
                + entries.filter { calendar.isDate($0.createdAt, inSameDayAs: day) }.compactMap(\.intensity)
            return Day(id: day, level: values.max())
        }
    }

    var body: some View {
        HStack(spacing: Space.xs) {
            ForEach(days) { day in
                VStack(spacing: Space.xs) {
                    Group {
                        if let level = day.level {
                            GeometryReader { KnotTile(level: Double(level) / 10, size: $0.size.width) }
                        } else {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.lab.outline.opacity(0.6), lineWidth: 1.5)
                        }
                    }
                    .aspectRatio(1, contentMode: .fit)
                    if !typeSize.isAccessibilitySize {
                        Text(weekday(day.id, wide: false)).type(.small).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(weekday(day.id, wide: true))
                .accessibilityValue(day.level.map { L10n.f("journal.intensity", "\($0)") } ?? L10n.tr("journal.noEntry"))
            }
        }
    }

    private func weekday(_ date: Date, wide: Bool) -> String {
        date.formatted(Date.FormatStyle().weekday(wide ? .wide : .abbreviated).locale(AppLanguage.current.locale))
            .replacingOccurrences(of: ".", with: "")
    }
}

extension String {
    var capitalizedFirst: String { self.prefix(1).uppercased() + self.dropFirst() }
}

// MARK: - Editor

/// All fields optional; at least one is needed to save. Rarely used fields unfold.
struct JournalEntryEditor: View {
    let entry: JournalEntry?
    let sessionID: UUID?
    private let onSaved: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TriggerItem.name) private var triggers: [TriggerItem]

    @State private var intensity: Int?
    @State private var intensityAfter: Int?
    @State private var emotion: String?
    @State private var selectedTriggers: Set<String>
    @State private var newTrigger = ""
    @State private var urge: String
    @State private var response: String
    @State private var helped: String
    @State private var didNotHelp: String
    @State private var note: String
    @State private var showMore: Bool

    /// Stored as these English words (stable data); shown in the app language.
    static let emotions = ["Angry", "Hurt", "Ashamed", "Scared", "Overwhelmed", "Numb", "Sad", "Frustrated", "Calm"]

    static func emotionTitle(_ stored: String) -> String {
        guard emotions.contains(stored) else { return stored }
        return L10n.tr("journal.emotion.\(stored.lowercased())")
    }

    init(entry: JournalEntry?, sessionID: UUID?, presetIntensity: Int?, presetAfter: Int? = nil,
         onSaved: (() -> Void)? = nil) {
        self.entry = entry
        self.sessionID = sessionID
        self.onSaved = onSaved
        _intensity = State(initialValue: entry == nil ? presetIntensity : entry?.intensity)
        _intensityAfter = State(initialValue: entry == nil ? presetAfter : entry?.intensityAfter)
        _emotion = State(initialValue: entry?.emotion)
        _selectedTriggers = State(initialValue: Set(entry?.triggerNames ?? []))
        _urge = State(initialValue: entry?.urge ?? "")
        _response = State(initialValue: entry?.response ?? "")
        _helped = State(initialValue: entry?.helped ?? "")
        _didNotHelp = State(initialValue: entry?.didNotHelp ?? "")
        _note = State(initialValue: entry?.note ?? "")
        _showMore = State(initialValue: entry.map {
            ![$0.urge, $0.response, $0.helped, $0.didNotHelp].allSatisfy(\.isEmpty)
        } ?? false)
    }

    private var canSave: Bool {
        intensity != nil || intensityAfter != nil || emotion != nil || !selectedTriggers.isEmpty
            || ![newTrigger, urge, response, helped, didNotHelp, note].allSatisfy { $0.trimmed.isEmpty }
    }

    /// Known triggers plus names an older note still uses.
    private var triggerNames: [String] {
        let known = triggers.map(\.name)
        return known + selectedTriggers.filter { !known.contains($0) }.sorted()
    }

    var body: some View {
        EditorSheet(title: L10n.tr(entry == nil ? "done.saveNote" : "journal.editNote"),
                    canSave: canSave, saveIdentifier: "journal.save", onSave: save) {
            section(L10n.tr("journal.whatHappened")) {
                TextField(L10n.tr("journal.shortNote"), text: $note, axis: .vertical)
                    .lineLimit(3...8)
                    .labField()
                    .accessibilityIdentifier("journal.note")
            }
            section(L10n.tr("plan.editor.feeling")) {
                Flow {
                    ForEach(Self.emotions, id: \.self) { item in
                        Chip(title: Self.emotionTitle(item), isSelected: emotion == item,
                             identifier: "journal.emotion.\(item.lowercased())") {
                            emotion = emotion == item ? nil : item
                        }
                    }
                }
            }
            Panel(L10n.tr("library.filter.intensity")) {
                levelRow(L10n.tr("journal.intensityBefore"), $intensity, id: "journal.intensityBefore")
                levelRow(L10n.tr("journal.intensityAfter"), $intensityAfter, id: "journal.intensityAfter")
            }
            section(L10n.tr("journal.trigger")) {
                if !triggerNames.isEmpty {
                    Flow {
                        ForEach(triggerNames, id: \.self) { name in
                            Chip(title: name, isSelected: selectedTriggers.contains(name)) {
                                selectedTriggers.formSymmetricDifference([name])
                            }
                        }
                    }
                }
                TextField(L10n.tr("journal.newTrigger"), text: $newTrigger)
                    .labField()
                    .accessibilityIdentifier("journal.newTrigger")
            }
            if showMore {
                section(L10n.tr("journal.urgeSection")) {
                    TextField(L10n.tr("journal.urge"), text: $urge, axis: .vertical).labField()
                    TextField(L10n.tr("journal.response"), text: $response, axis: .vertical).labField()
                    TextField(L10n.tr("journal.helped"), text: $helped, axis: .vertical).labField()
                    TextField(L10n.tr("journal.didNotHelp"), text: $didNotHelp, axis: .vertical).labField()
                }
            } else {
                Button(L10n.tr("journal.more")) { showMore = true }
                    .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.card))
                    .accessibilityIdentifier("journal.more")
            }
            if let entry {
                Button(L10n.tr("journal.deleteNote"), role: .destructive) {
                    context.delete(entry)
                    try? context.save()
                    dismiss()
                }
                .buttonStyle(TextButtonStyle())
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("journal.delete")
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(title).type(.heading).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func levelRow(_ title: String, _ value: Binding<Int?>, id: String) -> some View {
        ChoiceRow(title: title, selection: value,
                  options: [(nil, L10n.tr("journal.notSet"))] + (0...10).map { (Optional($0), "\($0)") }, id: id)
    }

    private func save() -> Bool {
        var names = selectedTriggers
        let typed = String(newTrigger.trimmed.prefix(60))
        if !typed.isEmpty {
            if let known = triggers.first(where: { $0.name.caseInsensitiveCompare(typed) == .orderedSame }) {
                names.insert(known.name)
            } else {
                names.insert(typed)
                context.insert(TriggerItem(name: typed))
            }
        }
        let target = entry ?? JournalEntry(createdAt: Date(), sessionID: sessionID)
        if entry == nil { context.insert(target) }
        target.intensity = intensity
        target.intensityAfter = intensityAfter
        target.emotion = emotion
        target.triggerNames = names.sorted()
        target.urge = String(urge.prefix(500))
        target.response = String(response.prefix(500))
        target.helped = String(helped.prefix(500))
        target.didNotHelp = String(didNotHelp.prefix(500))
        target.note = String(note.prefix(500))
        try? context.save()
        onSaved?()
        return true
    }
}

/// A row with a menu of values. The current value sits under the title when the text is large.
struct ChoiceRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, title: String)]
    var id = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let current = options.first { $0.value == selection }?.title ?? ""
        let stacks = typeSize.isAccessibilitySize || current.count > 12
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { Text($0.title).tag($0.value) }
            }
        } label: {
            Row(title, subtitle: stacks ? current : nil, trailing: {
                if !stacks { Text(current).type(.row, .lab.inkSoft) }
                SolarIcon("alt-arrow-down-linear", size: 18).foregroundStyle(Color.lab.inkSoft)
            })
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(current)
        .accessibilityIdentifier(id)
    }
}
