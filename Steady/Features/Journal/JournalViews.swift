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
                    Text("You chose not to store anything. To write notes, turn on \"Keep my history on this device\" in Settings.")
                        .foregroundStyle(Color.textSecondary)
                }
            } else {
                Section {
                    Text("Optional. Write only when you feel calmer. Notes stay on this device.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                    Button {
                        showNew = true
                    } label: {
                        Label("New note", systemImage: "square.and.pencil")
                    }
                    .accessibilityIdentifier("journal.add")
                    NavigationLink {
                        TriggersView()
                    } label: {
                        Label("My triggers", systemImage: "tag")
                    }
                    .accessibilityIdentifier("journal.triggers")
                }
                if entries.isEmpty {
                    Section {
                        Text("No notes yet. That's fine.")
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                ForEach(groupedDays, id: \.self) { day in
                    Section(day.formatted(date: .abbreviated, time: .omitted)) {
                        ForEach(entriesOn(day)) { entry in
                            Button {
                                editing = entry
                            } label: {
                                JournalRow(entry: entry)
                            }
                            .accessibilityIdentifier("journal.entry")
                        }
                        .onDelete { offsets in
                            let list = entriesOn(day)
                            for index in offsets { context.delete(list[index]) }
                            try? context.save()
                        }
                    }
                }
            }
        }
        .navigationTitle("Journal")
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
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                if let intensity = entry.intensity {
                    Text("Intensity \(intensity)")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                if let emotion = entry.emotion, !emotion.isEmpty {
                    Text(emotion)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            if !entry.triggerNames.isEmpty {
                Text(entry.triggerNames.joined(separator: ", "))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
            }
            Text(summary)
                .font(.body)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(2)
        }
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

    static let emotions = ["Angry", "Hurt", "Ashamed", "Scared", "Overwhelmed", "Numb", "Sad", "Frustrated", "Calm"]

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
            Section("What happened? (optional)") {
                TextField("A short note", text: $note, axis: .vertical)
                    .lineLimit(2...5)
                    .accessibilityIdentifier("journal.note")
            }
            Section("Trigger") {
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
                                Text(trigger.name).foregroundStyle(Color.textPrimary)
                                Spacer()
                                if selectedTriggers.contains(trigger.name) {
                                    Image(systemName: "checkmark").foregroundStyle(Color.calmPrimary)
                                }
                            }
                        }
                    }
                }
                TextField("New trigger, in your words", text: $newTrigger)
                    .accessibilityIdentifier("journal.newTrigger")
            }
            Section("Feeling") {
                Picker("Feeling", selection: $emotion) {
                    Text("Not set").tag(String?.none)
                    ForEach(Self.emotions, id: \.self) { e in
                        Text(e).tag(Optional(e))
                    }
                }
                Picker("Intensity", selection: $intensity) {
                    Text("Not set").tag(Int?.none)
                    ForEach(0...10, id: \.self) { value in
                        Text("\(value)").tag(Optional(value))
                    }
                }
            }
            Section("Urge, response and what helped") {
                TextField("The urge was to...", text: $urge, axis: .vertical)
                TextField("What I did", text: $response, axis: .vertical)
                TextField("What helped", text: $helped, axis: .vertical)
                TextField("What didn't help", text: $didNotHelp, axis: .vertical)
            }
            if let entry {
                Section {
                    Button("Delete this note", role: .destructive) {
                        context.delete(entry)
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .navigationTitle(entry == nil ? "Save a note" : "Edit note")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Not now") { dismiss() }
                    .accessibilityIdentifier("journal.cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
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

    static let ideas = ["A message or call", "Feeling ignored", "Criticism", "Noise or crowds", "Tiredness", "Deadlines"]

    var body: some View {
        List {
            Section {
                ForEach(triggers) { trigger in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(trigger.name).font(.body.weight(.semibold))
                        Text(detail(for: trigger.name))
                            .font(.footnote)
                            .foregroundStyle(Color.textSecondary)
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Delete", role: .destructive) {
                            context.delete(trigger)
                            try? context.save()
                        }
                        Button("Rename") {
                            renameText = trigger.name
                            renaming = trigger
                        }
                    }
                }
                if triggers.isEmpty {
                    Text("No triggers yet. Add your own, in your words.")
                        .foregroundStyle(Color.textSecondary)
                }
            } header: {
                Text("My triggers")
            }
            Section {
                TextField("Add a trigger", text: $newName)
                    .accessibilityIdentifier("trigger.name")
                Button("Add") { add(newName) }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("trigger.add")
            }
            Section {
                DisclosureGroup("Ideas (none are selected for you)", isExpanded: $showIdeas) {
                    ForEach(Self.ideas, id: \.self) { idea in
                        Button(idea) { add(idea) }
                    }
                }
            }
        }
        .navigationTitle("Triggers")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Rename trigger", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $renameText)
            Button("Save") { rename() }
            Button("Cancel", role: .cancel) { renaming = nil }
        } message: {
            Text("Renaming to an existing name merges them.")
        }
    }

    private func detail(for name: String) -> String {
        let matching = entries.filter { $0.triggerNames.contains(name) }
        guard let last = matching.map(\.createdAt).max() else { return "Not logged yet" }
        return "Logged \(matching.count) times · last \(last.formatted(date: .abbreviated, time: .omitted))"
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
