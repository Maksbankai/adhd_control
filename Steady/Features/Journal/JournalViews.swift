import SwiftData
import SwiftUI

struct JournalListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]
    @Query private var profiles: [UserProfile]
    @Query private var sessions: [EmergencySession]
    @State private var editing: JournalEntry?
    @State private var showNew = false

    private var storeHistory: Bool { profiles.first?.storeHistory ?? true }

    private var monthKicker: String {
        Date().formatted(Date.FormatStyle().month(.wide).year().locale(AppLanguage.current.locale))
    }

    private func isFirstOfDay(_ index: Int) -> Bool {
        guard index > 0 else { return true }
        return !Calendar.current.isDate(entries[index].createdAt, inSameDayAs: entries[index - 1].createdAt)
    }

    var body: some View {
        List {
            ScreenHeader(title: L10n.tr("home.dest.journal"), kicker: monthKicker)
                .plainEditorialRow()
            if !storeHistory {
                Text(L10n.tr("journal.notStoring"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .plainEditorialRow()
            } else {
                Text(L10n.tr("journal.intro"))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Spacing.s)
                    .plainEditorialRow()
                if entries.isEmpty {
                    Text(L10n.tr("journal.empty"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, Spacing.m)
                        .plainEditorialRow()
                }
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    Button {
                        editing = entry
                    } label: {
                        JournalRow(entry: entry, showsDate: isFirstOfDay(index),
                                   session: entry.sessionID.flatMap { id in sessions.first { $0.id == id } })
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("journal.entry")
                    .listRowInsets(EdgeInsets(top: 0, leading: Spacing.margin, bottom: 0, trailing: Spacing.margin))
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(Color.steady.textPrimary.opacity(0.12))
                    .swipeActions(edge: .trailing) {
                        Button(L10n.tr("common.delete"), role: .destructive) {
                            context.delete(entry)
                            try? context.save()
                        }
                    }
                }
                Button {
                    showNew = true
                } label: {
                    Text("+ " + L10n.tr("journal.newNote"))
                }
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .accessibilityIdentifier("journal.add")
                .padding(.top, Spacing.l)
                .plainEditorialRow()
                NavigationLink {
                    TriggersView()
                } label: {
                    EditorialRow(title: L10n.tr("journal.myTriggers"), showsChevron: true)
                }
                .accessibilityIdentifier("journal.triggers")
                .listRowInsets(EdgeInsets(top: 0, leading: Spacing.margin, bottom: 0, trailing: Spacing.margin))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .editorialScreen(title: L10n.tr("home.dest.journal"))
        .sheet(item: $editing) { entry in
            NavigationStack {
                JournalEntryEditor(entry: entry, sessionID: entry.sessionID, presetIntensity: nil)
            }
        }
        .sheet(isPresented: $showNew) {
            NavigationStack {
                JournalEntryEditor(entry: nil, sessionID: nil, presetIntensity: nil)
            }
        }
    }
}

private extension View {
    /// A List row without separator, background or extra insets (headers, notes, pills).
    func plainEditorialRow() -> some View {
        self
            .listRowInsets(EdgeInsets(top: 0, leading: Spacing.margin, bottom: 0, trailing: Spacing.margin))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

/// One editorial journal row: day numeral, emotion, time and intensity, one line of text.
struct JournalRow: View {
    let entry: JournalEntry
    var showsDate = true
    /// The Emergency session this entry was written after, if any: supplies "before → after".
    var session: EmergencySession?

    private var before: Int? { entry.intensity ?? session?.initialIntensity }
    private var after: Int? { entry.intensityAfter ?? session?.finalIntensity }

    private var locale: Locale { AppLanguage.current.locale }

    private var timeText: String {
        entry.createdAt.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
    }

    private var title: String {
        if let emotion = entry.emotion, !emotion.isEmpty { return JournalEntryEditor.emotionTitle(emotion) }
        return timeText
    }

    private var hasEmotion: Bool { !(entry.emotion ?? "").isEmpty }

    var body: some View {
        EditorialRow(
            leading: .date(day: showsDate ? entry.createdAt.formatted(Date.FormatStyle().day().locale(locale)) : "",
                           caption: showsDate ? entry.createdAt.formatted(Date.FormatStyle().weekday(.abbreviated).locale(locale)) : ""),
            title: title,
            subtitle: summary,
            meta: hasEmotion ? timeText : nil
        ) {
            if let before, let after {
                Text("\(before) → \(after)")
                    .font(TextRole.pally(.bold, 16, .callout))
                    .monospacedDigit()
                    .foregroundStyle(Color.steady.accentStrong)
                    .accessibilityLabel(L10n.f("journal.intensityChange", "\(before)", "\(after)"))
            } else if let intensity = before ?? after {
                Text("\(intensity)")
                    .font(TextRole.pally(.bold, 16, .callout))
                    .monospacedDigit()
                    .foregroundStyle(Color.steady.accentStrong)
                    .accessibilityLabel(L10n.f("journal.intensity", "\(intensity)"))
            }
        }
        .multilineTextAlignment(.leading)
    }

    private var summary: String? {
        for text in [entry.note, entry.urge, entry.response, entry.helped, entry.didNotHelp] where !text.isEmpty {
            return text
        }
        return nil
    }
}

private extension View {
    /// A plain editorial text field row: air above and below, thin dividers.
    func fieldRow(topDivider: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if topDivider { EditorialDivider() }
            self
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
            EditorialDivider()
        }
    }
}

/// All fields optional; at least one is needed to save.
struct JournalEntryEditor: View {
    let entry: JournalEntry?
    let sessionID: UUID?
    let presetIntensity: Int?
    var onSaved: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TriggerItem.name) private var triggers: [TriggerItem]

    @State private var intensity: Int?
    @State private var intensityAfter: Int?
    @State private var emotion: String?
    @State private var selectedTriggers: Set<String> = []
    @State private var newTrigger = ""
    @State private var urge = ""
    @State private var response = ""
    @State private var helped = ""
    @State private var didNotHelp = ""
    @State private var note = ""
    @State private var loaded = false

    /// Stored as these English words (stable data); shown in the app language.
    static let emotions = ["Angry", "Hurt", "Ashamed", "Scared", "Overwhelmed", "Numb", "Sad", "Frustrated", "Calm"]

    static func emotionTitle(_ stored: String) -> String {
        if let word = FeelingMap.title(stored: stored) { return word }
        guard emotions.contains(stored) else { return stored }
        return L10n.tr("journal.emotion.\(stored.lowercased())")
    }

    init(entry: JournalEntry?, sessionID: UUID?, presetIntensity: Int?, onSaved: (() -> Void)? = nil) {
        self.entry = entry
        self.sessionID = sessionID
        self.presetIntensity = presetIntensity
        self.onSaved = onSaved
    }

    private var canSave: Bool {
        intensity != nil || intensityAfter != nil || emotion != nil || !selectedTriggers.isEmpty
            || !newTrigger.trimmingCharacters(in: .whitespaces).isEmpty
            || ![urge, response, helped, didNotHelp, note].allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private var screenTitle: String {
        entry == nil ? L10n.tr("done.saveNote") : L10n.tr("journal.editNote")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: screenTitle)

                EditorialSectionTitle(title: L10n.tr("journal.whatHappened"))
                TextField(L10n.tr("journal.shortNote"), text: $note, axis: .vertical)
                    .lineLimit(2...5)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow()
                    .accessibilityIdentifier("journal.note")

                EditorialSectionTitle(title: L10n.tr("journal.trigger"))
                EditorialDivider()
                ForEach(triggers) { trigger in
                    Button {
                        if selectedTriggers.contains(trigger.name) {
                            selectedTriggers.remove(trigger.name)
                        } else {
                            selectedTriggers.insert(trigger.name)
                        }
                    } label: {
                        HStack(spacing: Spacing.sm) {
                            Text(trigger.name)
                                .textRole(.body)
                                .foregroundStyle(Color.steady.textPrimary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: Spacing.s)
                            if selectedTriggers.contains(trigger.name) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.steady.accentStrong)
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.vertical, Spacing.s)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selectedTriggers.contains(trigger.name) ? .isSelected : [])
                    EditorialDivider()
                }
                TextField(L10n.tr("journal.newTrigger"), text: $newTrigger)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow(topDivider: false)
                    .accessibilityIdentifier("journal.newTrigger")

                EditorialSectionTitle(title: L10n.tr("plan.editor.feeling"))
                EditorialDivider()
                Picker(L10n.tr("plan.editor.feeling"), selection: $emotion) {
                    Text(L10n.tr("journal.notSet")).tag(String?.none)
                    ForEach(Self.emotions, id: \.self) { e in
                        Text(Self.emotionTitle(e)).tag(Optional(e))
                    }
                    // A word saved from the map of feelings.
                    if let kept = entry?.emotion, !Self.emotions.contains(kept) {
                        Text(Self.emotionTitle(kept)).tag(Optional(kept))
                    }
                }
                .pickerStyle(.menu)
                .textRole(.body)
                .frame(minHeight: HitTarget.minimum)
                EditorialDivider()
                Picker(L10n.tr("library.filter.intensity"), selection: $intensity) {
                    Text(L10n.tr("journal.notSet")).tag(Int?.none)
                    ForEach(0...10, id: \.self) { value in
                        Text("\(value)").tag(Optional(value))
                    }
                }
                .pickerStyle(.menu)
                .textRole(.body)
                .frame(minHeight: HitTarget.minimum)
                EditorialDivider()
                Picker(L10n.tr("journal.intensityAfter"), selection: $intensityAfter) {
                    Text(L10n.tr("journal.notSet")).tag(Int?.none)
                    ForEach(0...10, id: \.self) { value in
                        Text("\(value)").tag(Optional(value))
                    }
                }
                .pickerStyle(.menu)
                .textRole(.body)
                .frame(minHeight: HitTarget.minimum)
                .accessibilityIdentifier("journal.intensityAfter")
                EditorialDivider()

                EditorialSectionTitle(title: L10n.tr("journal.urgeSection"))
                TextField(L10n.tr("journal.urge"), text: $urge, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow()
                TextField(L10n.tr("journal.response"), text: $response, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow(topDivider: false)
                TextField(L10n.tr("journal.helped"), text: $helped, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow(topDivider: false)
                TextField(L10n.tr("journal.didNotHelp"), text: $didNotHelp, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fieldRow(topDivider: false)

                if let entry {
                    Button(L10n.tr("journal.deleteNote"), role: .destructive) {
                        context.delete(entry)
                        try? context.save()
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .padding(.top, Spacing.xl)
                }
            }
            .padding(.horizontal, Spacing.margin)
        }
        .scrollDismissesKeyboard(.interactively)
        .editorialScreen(title: screenTitle)
        .tint(Color.steady.accentStrong)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.tr("common.notNow")) { dismiss() }
                    .accessibilityIdentifier("journal.cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.tr("common.save")) { save() }
                    .disabled(!canSave)
                    .accessibilityIdentifier("journal.save")
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let entry {
            intensity = entry.intensity
            intensityAfter = entry.intensityAfter
            emotion = entry.emotion
            selectedTriggers = Set(entry.triggerNames)
            urge = entry.urge
            response = entry.response
            helped = entry.helped
            didNotHelp = entry.didNotHelp
            note = entry.note
        } else {
            intensity = presetIntensity
        }
    }

    private func save() {
        var names = selectedTriggers
        let typed = newTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty {
            names.insert(typed)
            if !triggers.contains(where: { $0.name.caseInsensitiveCompare(typed) == .orderedSame }) {
                context.insert(TriggerItem(name: String(typed.prefix(60))))
            }
        }
        let target: JournalEntry
        if let entry {
            target = entry
        } else {
            target = JournalEntry(createdAt: Date(), intensity: intensity, sessionID: sessionID)
            context.insert(target)
        }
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
        dismiss()
    }
}

/// User-defined triggers with count and last time. Rename, merge (rename to an existing name), delete.
struct TriggersView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TriggerItem.name) private var triggers: [TriggerItem]
    @Query private var entries: [JournalEntry]
    @State private var newName = ""
    @State private var renaming: TriggerItem?
    @State private var renameText = ""
    @State private var showIdeas = false

    /// Suggestions only. Once added, a trigger is the user's own words in their language.
    static var ideas: [String] { (0..<6).map { L10n.tr("triggers.idea.\($0)") } }

    private var rowInsets: EdgeInsets {
        EdgeInsets(top: 0, leading: Spacing.margin, bottom: 0, trailing: Spacing.margin)
    }

    var body: some View {
        List {
            ScreenHeader(title: L10n.tr("triggers.title"))
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            EditorialSectionTitle(title: L10n.tr("journal.myTriggers"))
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            ForEach(triggers) { trigger in
                EditorialRow(title: trigger.name, subtitle: detail(for: trigger.name))
                    .accessibilityElement(children: .combine)
                    .listRowInsets(rowInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(Color.steady.textPrimary.opacity(0.12))
                    .swipeActions(edge: .trailing) {
                        Button(L10n.tr("common.delete"), role: .destructive) {
                            context.delete(trigger)
                            try? context.save()
                        }
                        Button(L10n.tr("triggers.rename")) {
                            renameText = trigger.name
                            renaming = trigger
                        }
                    }
            }
            if triggers.isEmpty {
                Text(L10n.tr("triggers.empty"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, Spacing.s)
                    .listRowInsets(rowInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            VStack(alignment: .leading, spacing: Spacing.sm) {
                TextField(L10n.tr("triggers.addPlaceholder"), text: $newName)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .frame(minHeight: HitTarget.minimum)
                    .accessibilityIdentifier("trigger.name")
                EditorialDivider()
                Button(L10n.tr("common.add")) { add(newName) }
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("trigger.add")
            }
            .padding(.top, Spacing.l)
            .listRowInsets(rowInsets)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            DisclosureGroup(isExpanded: $showIdeas) {
                ForEach(Self.ideas, id: \.self) { idea in
                    Button {
                        add(idea)
                    } label: {
                        Text(idea)
                            .textRole(.body)
                            .foregroundStyle(Color.steady.accentStrong)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                    }
                }
            } label: {
                Text(L10n.tr("triggers.ideas"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowInsets(rowInsets)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .editorialScreen(title: L10n.tr("triggers.title"))
        .tint(Color.steady.accentStrong)
        .persistentDangerAccess()
        .alert(L10n.tr("triggers.renameTitle"), isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField(L10n.tr("contacts.name"), text: $renameText)
            Button(L10n.tr("common.save")) { rename() }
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
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !triggers.contains(where: { $0.name == name }) else { return }
        context.insert(TriggerItem(name: String(name.prefix(60))))
        try? context.save()
        newName = ""
    }

    private func rename() {
        guard let trigger = renaming else { return }
        let newValue = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        let oldValue = trigger.name
        renaming = nil
        guard !newValue.isEmpty, newValue != oldValue else { return }
        for entry in entries where entry.triggerNames.contains(oldValue) {
            var names = Set(entry.triggerNames)
            names.remove(oldValue)
            names.insert(newValue)
            entry.triggerNames = names.sorted()
        }
        if triggers.contains(where: { $0.name == newValue && $0 !== trigger }) {
            context.delete(trigger)          // merge into the existing one
        } else {
            trigger.name = newValue
        }
        try? context.save()
    }
}
