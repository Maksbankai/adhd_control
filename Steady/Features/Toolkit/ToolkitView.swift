import SwiftData
import SwiftUI

struct ToolkitView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ToolkitItem.sortIndex) private var items: [ToolkitItem]
    @State private var editingPlan: ToolkitItem?
    @State private var showNewPlan = false

    private var favourites: [ToolkitItem] { items.filter { $0.kindRaw == ToolkitItem.favouriteKind } }
    private var plans: [ToolkitItem] {
        items.filter { $0.kindRaw == ToolkitItem.planKind }
            .sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned }
                return a.sortIndex < b.sortIndex
            }
    }

    var body: some View {
        List {
            Section {
                Text("Favourites are suggested first in Emergency Mode when they fit how you feel.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                if favourites.isEmpty {
                    Text("No favourites yet. Add them from Exercises.")
                        .foregroundStyle(Color.textSecondary)
                }
                ForEach(favourites) { item in
                    if let id = item.exerciseID {
                        NavigationLink {
                            ExerciseDetailView(exerciseID: id)
                        } label: {
                            ExerciseRow(exercise: ExerciseCatalog.exercise(id), isFavourite: true)
                        }
                        .accessibilityIdentifier("toolkit.favourite.\(id.rawValue)")
                    }
                }
                .onDelete { offsets in
                    let current = favourites
                    for index in offsets { context.delete(current[index]) }
                    try? context.save()
                }
            } header: {
                Text("Favourites")
            }

            Section {
                if plans.isEmpty {
                    Text("Write a plan while you're calm: \"If ___, then I ___.\"")
                        .foregroundStyle(Color.textSecondary)
                }
                ForEach(plans) { plan in
                    Button {
                        editingPlan = plan
                    } label: {
                        HStack {
                            if plan.isPinned {
                                Image(systemName: "pin.fill")
                                    .foregroundStyle(Color.accentWarm)
                                    .accessibilityLabel("Pinned")
                            }
                            Text(plan.planText)
                                .foregroundStyle(Color.textPrimary)
                        }
                    }
                }
                .onDelete { offsets in
                    let current = plans
                    for index in offsets { context.delete(current[index]) }
                    try? context.save()
                }
                Button {
                    showNewPlan = true
                } label: {
                    Label("Add an if-then plan", systemImage: "plus")
                }
                .accessibilityIdentifier("toolkit.addPlan")
            } header: {
                Text("My if-then plans")
            }

            Section {
                Text("\"\(ChooseCopy.breakScript)\"")
                    .foregroundStyle(Color.textPrimary)
                Text(ChooseCopy.breakCaveat)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("Break script")
            }

            Section {
                ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                    Text("\u{201C}\(message)\u{201D}")
                        .textSelection(.enabled)
                }
                Text("You send any message yourself. Wait until you feel calmer if you can.")
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text("Calm message examples")
            }

            Section {
                NavigationLink("Trusted people") { TrustedContactsView() }
                NavigationLink("My safety plan") { SafetyPlanEditor() }
            } header: {
                Text("Support")
            }
        }
        .navigationTitle("Toolkit")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingPlan) { plan in
            NavigationStack { PlanEditor(existing: plan) }
        }
        .sheet(isPresented: $showNewPlan) {
            NavigationStack { PlanEditor(existing: nil) }
        }
    }
}

/// "If ___, then I ___." Neutral templates; nothing is preselected.
struct PlanEditor: View {
    let existing: ToolkitItem?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [ToolkitItem]
    @State private var ifCue = ""
    @State private var thenAction = ""
    @State private var tag: EmotionTag?
    @State private var pinned = false
    @State private var loaded = false

    static let templates: [(String, String)] = [
        ("I feel heat in my face", "breathe out slowly 5 times"),
        ("I want to send a message while upset", "wait 20 minutes before sending"),
        ("I notice my voice getting louder", "say \"I need a break\" and step outside for 10 minutes")
    ]

    var body: some View {
        Form {
            Section("If") {
                TextField("I notice...", text: $ifCue, axis: .vertical)
                    .accessibilityIdentifier("plan.if")
            }
            Section("Then I") {
                TextField("will...", text: $thenAction, axis: .vertical)
                    .accessibilityIdentifier("plan.then")
            }
            Section("Feeling (optional)") {
                Picker("Feeling", selection: $tag) {
                    Text("Any").tag(EmotionTag?.none)
                    ForEach(EmotionTag.allCases, id: \.self) { t in
                        Text(t.title).tag(Optional(t))
                    }
                }
                Toggle("Pin to the top", isOn: $pinned)
            }
            if existing == nil {
                Section("Ideas") {
                    ForEach(Self.templates.indices, id: \.self) { index in
                        let template = Self.templates[index]
                        Button("If \(template.0), then I \(template.1).") {
                            ifCue = template.0
                            thenAction = template.1
                        }
                    }
                    Text("Plans are for calming yourself, not for pressuring anyone.")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .navigationTitle(existing == nil ? "New plan" : "Edit plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(ifCue.trimmingCharacters(in: .whitespaces).isEmpty
                              || thenAction.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("plan.save")
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let existing {
                ifCue = existing.ifCue
                thenAction = existing.thenAction
                tag = existing.emotionTag
                pinned = existing.isPinned
            }
        }
    }

    private func save() {
        let cue = ifCue.trimmingCharacters(in: .whitespacesAndNewlines)
        let action = thenAction.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing {
            existing.ifCue = cue
            existing.thenAction = action
            existing.emotionTag = tag
            existing.isPinned = pinned
            existing.title = cue
        } else {
            let count = items.filter { $0.kindRaw == ToolkitItem.planKind }.count
            context.insert(ToolkitItem(kind: ToolkitItem.planKind, title: cue, ifCue: cue, thenAction: action,
                                       emotionTag: tag, isPinned: pinned, sortIndex: count))
        }
        try? context.save()
        dismiss()
    }
}
