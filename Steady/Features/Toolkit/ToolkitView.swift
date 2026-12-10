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
                Text(L10n.tr("toolkit.favourites.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                if favourites.isEmpty {
                    Text(L10n.tr("toolkit.favourites.empty"))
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
                Text(L10n.tr("toolkit.favourites"))
            }

            Section {
                if plans.isEmpty {
                    Text(L10n.tr("toolkit.plans.empty"))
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
                                    .accessibilityLabel(L10n.tr("toolkit.pinned"))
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
                    Label(L10n.tr("toolkit.addPlan"), systemImage: "plus")
                }
                .accessibilityIdentifier("toolkit.addPlan")
            } header: {
                Text(L10n.tr("toolkit.plans"))
            }

            Section {
                Text(L10n.f("common.quoted", ChooseCopy.breakScript))
                    .foregroundStyle(Color.textPrimary)
                Text(ChooseCopy.breakCaveat)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("toolkit.breakScript"))
            }

            Section {
                ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                    Text(L10n.f("common.quoted", message))
                        .textSelection(.enabled)
                }
                Text(L10n.tr("toolkit.messages.note"))
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
            } header: {
                Text(L10n.tr("choose.calmExamples"))
            }

            Section {
                NavigationLink(L10n.tr("safety.trustedPeople")) { TrustedContactsView() }
                NavigationLink(L10n.tr("safety.myPlan")) { SafetyPlanEditor() }
            } header: {
                Text(L10n.tr("toolkit.support"))
            }
        }
        .navigationTitle(L10n.tr("home.dest.toolkit"))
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

    static var templates: [(String, String)] {
        (0..<3).map { (L10n.tr("plan.template.\($0).if"), L10n.tr("plan.template.\($0).then")) }
    }

    var body: some View {
        Form {
            Section(L10n.tr("plan.editor.if")) {
                TextField(L10n.tr("plan.editor.ifPlaceholder"), text: $ifCue, axis: .vertical)
                    .accessibilityIdentifier("plan.if")
            }
            Section(L10n.tr("plan.editor.then")) {
                TextField(L10n.tr("plan.editor.thenPlaceholder"), text: $thenAction, axis: .vertical)
                    .accessibilityIdentifier("plan.then")
            }
            Section(L10n.tr("plan.editor.feelingOptional")) {
                Picker(L10n.tr("plan.editor.feeling"), selection: $tag) {
                    Text(L10n.tr("plan.editor.anyFeeling")).tag(EmotionTag?.none)
                    ForEach(EmotionTag.allCases, id: \.self) { t in
                        Text(t.title).tag(Optional(t))
                    }
                }
                Toggle(L10n.tr("plan.editor.pin"), isOn: $pinned)
            }
            if existing == nil {
                Section(L10n.tr("plan.editor.ideas")) {
                    ForEach(Self.templates.indices, id: \.self) { index in
                        let template = Self.templates[index]
                        Button(L10n.f("plan.text", template.0, template.1)) {
                            ifCue = template.0
                            thenAction = template.1
                        }
                    }
                    Text(L10n.tr("plan.editor.caveat"))
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .navigationTitle(existing == nil ? L10n.tr("plan.editor.new") : L10n.tr("plan.editor.edit"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.tr("common.cancel")) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.tr("common.save")) { save() }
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
