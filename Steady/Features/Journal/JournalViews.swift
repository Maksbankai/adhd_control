import SwiftData
import SwiftUI

struct JournalListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]
    @Query private var profiles: [UserProfile]
    @State private var editing: JournalEntry?
    @State private var showNew = false

    private var storeHistory: Bool { profiles.first?.storeHistory ?? true }

    var body: some View {
        List {
            if !storeHistory {
                Section {
                    Text(L10n.tr("journal.notStoring"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                }
            } else {
                Section {
                    Text(L10n.tr("journal.intro"))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                    Button {
                        showNew = true
                    } label: {
                        Label(L10n.tr("journal.newNote"), systemImage: "square.and.pencil")
                            .textRole(.bodyEmphasis)
                            .foregroundStyle(Color.steady.accentStrong)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: HitTarget.minimum, alignment: .leading)
                    }
                    .accessibilityIdentifier("journal.add")
                    .listRowBackground(Color.steady.surfacePrimary)
                    NavigationLink {
                        TriggersView()
                    } label: {
                        Label(L10n.tr("journal.myTriggers"), systemImage: "tag")
                            .textRole(.body)
                            .foregroundStyle(Color.steady.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: HitTarget.minimum, alignment: .leading)
                    }
                    .accessibilityIdentifier("journal.triggers")
                    .listRowBackground(Color.steady.surfacePrimary)
                }
                if entries.isEmpty {
                    Section {
                        Text(L10n.tr("journal.empty"))
                            .textRole(.body)
                            .foregroundStyle(Color.steady.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .listRowBackground(Color.steady.surfacePrimary)
                    }
                }
                ForEach(groupedDays, id: \.self) { day in
                    Section {
                        ForEach(entriesOn(day)) { entry in
                            Button {
                                editing = entry
                            } label: {
                                JournalRow(entry: entry)
                            }
                            .accessibilityIdentifier("journal.entry")
                            .listRowBackground(Color.steady.surfacePrimary)
                        }
                        .onDelete { offsets in
                            let list = entriesOn(day)
                            for index in offsets { context.delete(list[index]) }
                            try? context.save()
                        }
                    } header: {
                        Text(day.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted)
                                            .locale(AppLanguage.current.locale)))
                            .textRole(.secondary)
                            .foregroundStyle(Color.steady.textSecondary)
                            .textCase(nil)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(L10n.tr("home.dest.journal"))
        .navigationBarTitleDisplayMode(.inline)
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

    private var groupedDays: [Date] {
        let calendar = Calendar.current
        var seen = Set<Date>()
        var days: [Date] = []
        for entry in entries {
            let day = calendar.startOfDay(for: entry.createdAt)
            if !seen.contains(day) {
                seen.insert(day)
                days.append(day)
            }
        }
        return days
    }

    private func entriesOn(_ day: Date) -> [JournalEntry] {
        let calendar = Calendar.current
        return entries.filter { calendar.isDate($0.createdAt, inSameDayAs: day) }
    }
}

struct JournalRow: View {
    let entry: JournalEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text(entry.createdAt.formatted(Date.FormatStyle(date: .omitted, time: .shortened)
                                                .locale(AppLanguage.current.locale)))
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                if let intensity = entry.intensity {
                    Text("\(intensity)")
                        .textRole(.metadata)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.steady.accentStrong)
                        .padding(.horizontal, Spacing.s)
                        .padding(.vertical, Spacing.xxs)
                        .background(Color.steady.accentSoft, in: Capsule())
                        .accessibilityLabel(L10n.f("journal.intensity", "\(intensity)"))
                }
                if let emotion = entry.emotion, !emotion.isEmpty {
                    Text(JournalEntryEditor.emotionTitle(emotion))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !entry.triggerNames.isEmpty {
                Text(entry.triggerNames.joined(separator: ", "))
                    .textRole(.secondary)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(summary)
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
        .multilineTextAlignment(.leading)
    }

    private var summary: String {
        for text in [entry.note, entry.urge, entry.response, entry.helped, entry.didNotHelp] where !text.isEmpty {
            return text
        }
        return " "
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
        intensity != nil || emotion != nil || !selectedTriggers.isEmpty
            || !newTrigger.trimmingCharacters(in: .whitespaces).isEmpty
            || ![urge, response, helped, didNotHelp, note].allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var body: some View {
        Form {
            Section {
                TextField(L10n.tr("journal.shortNote"), text: $note, axis: .vertical)
                    .lineLimit(2...5)
                    .accessibilityIdentifier("journal.note")
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("journal.whatHappened"))
            }
            Section {
                if !triggers.isEmpty {
                    ForEach(triggers) { trigger in
                        Button {
                            if selectedTriggers.contains(trigger.name) {
                                selectedTriggers.remove(trigger.name)
                            } else {
                                selectedTriggers.insert(trigger.name)
                            }
                        } label: {
                            HStack {
                                Text(trigger.name)
                                    .textRole(.body)
                                    .foregroundStyle(Color.steady.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                if selectedTriggers.contains(trigger.name) {
                                    Image(systemName: "checkmark").foregroundStyle(Color.steady.accentStrong)
                                }
                            }
                            .frame(minHeight: HitTarget.minimum)
                        }
                        .listRowBackground(Color.steady.surfacePrimary)
                    }
                }
                TextField(L10n.tr("journal.newTrigger"), text: $newTrigger)
                    .accessibilityIdentifier("journal.newTrigger")
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("journal.trigger"))
            }
            Section {
                Picker(L10n.tr("plan.editor.feeling"), selection: $emotion) {
                    Text(L10n.tr("journal.notSet")).tag(String?.none)
                    ForEach(Self.emotions, id: \.self) { e in
                        Text(Self.emotionTitle(e)).tag(Optional(e))
                    }
                }
                .listRowBackground(Color.steady.surfacePrimary)
                Picker(L10n.tr("library.filter.intensity"), selection: $intensity) {
                    Text(L10n.tr("journal.notSet")).tag(Int?.none)
                    ForEach(0...10, id: \.self) { value in
                        Text("\(value)").tag(Optional(value))
                    }
                }
                .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("plan.editor.feeling"))
            }
            Section {
                TextField(L10n.tr("journal.urge"), text: $urge, axis: .vertical)
                    .listRowBackground(Color.steady.surfacePrimary)
                TextField(L10n.tr("journal.response"), text: $response, axis: .vertical)
                    .listRowBackground(Color.steady.surfacePrimary)
                TextField(L10n.tr("journal.helped"), text: $helped, axis: .vertical)
                    .listRowBackground(Color.steady.surfacePrimary)
                TextField(L10n.tr("journal.didNotHelp"), text: $didNotHelp, axis: .vertical)
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                sectionHeader(L10n.tr("journal.urgeSection"))
            }
            if let entry {
                Section {
                    Button(L10n.tr("journal.deleteNote"), role: .destructive) {
                        context.delete(entry)
                        try? context.save()
                        dismiss()
                    }
                    .frame(minHeight: HitTarget.minimum)
                    .listRowBackground(Color.steady.surfacePrimary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .tint(Color.steady.accentStrong)
        .navigationTitle(entry == nil ? L10n.tr("done.saveNote") : L10n.tr("journal.editNote"))
        .navigationBarTitleDisplayMode(.inline)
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

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .textRole(.secondary)
            .fontWeight(.semibold)
            .foregroundStyle(Color.steady.textSecondary)
            .textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let entry {
            intensity = entry.intensity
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

    var body: some View {
        List {
            Section {
                ForEach(triggers) { trigger in
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(trigger.name)
                            .textRole(.bodyEmphasis)
                            .foregroundStyle(Color.steady.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(detail(for: trigger.name))
                            .textRole(.metadata)
                            .foregroundStyle(Color.steady.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                    .listRowBackground(Color.steady.surfacePrimary)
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
                        .listRowBackground(Color.steady.surfacePrimary)
                }
            } header: {
                Text(L10n.tr("journal.myTriggers"))
                    .textRole(.secondary)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.steady.textSecondary)
                    .textCase(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                TextField(L10n.tr("triggers.addPlaceholder"), text: $newName)
                    .accessibilityIdentifier("trigger.name")
                    .listRowBackground(Color.steady.surfacePrimary)
                Button(L10n.tr("common.add")) { add(newName) }
                    .buttonStyle(TertiaryButtonStyle())
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("trigger.add")
                    .listRowBackground(Color.steady.surfacePrimary)
            }
            Section {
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
                .listRowBackground(Color.steady.surfacePrimary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .tint(Color.steady.accentStrong)
        .navigationTitle(L10n.tr("triggers.title"))
        .persistentDangerAccess()
        .navigationBarTitleDisplayMode(.inline)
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
