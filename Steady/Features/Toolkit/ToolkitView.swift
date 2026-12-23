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

    private func note(_ text: String) -> some View {
        Text(text)
            .textRole(.metadata)
            .foregroundStyle(Color.steady.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.xs)
    }

    private func emptyText(_ text: String) -> some View {
        Text(text)
            .textRole(.body)
            .foregroundStyle(Color.steady.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.s)
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .textRole(.body)
            .foregroundStyle(Color.steady.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.xs)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("toolkit.favourites"))
            note(L10n.tr("toolkit.favourites.note"))
            if favourites.isEmpty {
                emptyText(L10n.tr("toolkit.favourites.empty"))
            }
            let favs = favourites.filter { $0.exerciseID != nil }
            ForEach(Array(favs.enumerated()), id: \.element.persistentModelID) { index, item in
                if let id = item.exerciseID {
                    EditorialDivider()
                    NavigationLink {
                        ExerciseDetailView(exerciseID: id)
                    } label: {
                        ExerciseRow(exercise: ExerciseCatalog.exercise(id), isFavourite: true, number: index + 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("toolkit.favourite.\(id.rawValue)")
                    .contextMenu {
                        Button(L10n.tr("common.delete"), role: .destructive) { remove(item) }
                    }
                    .accessibilityAction(named: Text(L10n.tr("common.delete"))) { remove(item) }
                }
            }
            if !favs.isEmpty { EditorialDivider() }

            EditorialSectionTitle(title: L10n.tr("toolkit.plans"))
            if plans.isEmpty {
                emptyText(L10n.tr("toolkit.plans.empty"))
            }
            ForEach(plans) { plan in
                EditorialDivider()
                Button {
                    editingPlan = plan
                } label: {
                    EditorialRow(title: plan.planText, meta: L10n.tr("toolkit.plan.meta")) {
                        if plan.isPinned {
                            Image(systemName: "pin.fill")
                                .foregroundStyle(Color.steady.accentWarmText)
                                .accessibilityLabel(L10n.tr("toolkit.pinned"))
                        }
                    }
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button(L10n.tr("common.delete"), role: .destructive) { remove(plan) }
                }
                .accessibilityAction(named: Text(L10n.tr("common.delete"))) { remove(plan) }
            }
            if !plans.isEmpty { EditorialDivider() }
            Button {
                showNewPlan = true
            } label: {
                Label(L10n.tr("toolkit.addPlan"), systemImage: "plus")
                    .textRole(.bodyEmphasis)
                    .foregroundStyle(Color.steady.accentStrong)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("toolkit.addPlan")

            EditorialSectionTitle(title: L10n.tr("toolkit.breakScript"))
            paragraph(L10n.f("common.quoted", ChooseCopy.breakScript))
            note(ChooseCopy.breakCaveat)

            EditorialSectionTitle(title: L10n.tr("choose.calmExamples"))
            ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                paragraph(L10n.f("common.quoted", message))
                    .textSelection(.enabled)
            }
            note(L10n.tr("toolkit.messages.note"))

            EditorialSectionTitle(title: L10n.tr("toolkit.support"))
            EditorialDivider()
            NavigationLink {
                TrustedContactsView()
            } label: {
                EditorialRow(title: L10n.tr("safety.trustedPeople"), showsChevron: true)
            }
            .buttonStyle(.plain)
            EditorialDivider()
            NavigationLink {
                SafetyPlanEditor()
            } label: {
                EditorialRow(title: L10n.tr("safety.myPlan"), showsChevron: true)
            }
            .buttonStyle(.plain)
            EditorialDivider()
        }
        .sheet(item: $editingPlan) { plan in
            NavigationStack { PlanEditor(existing: plan) }
        }
        .sheet(isPresented: $showNewPlan) {
            NavigationStack { PlanEditor(existing: nil) }
        }
    }

    private func remove(_ item: ToolkitItem) {
        context.delete(item)
        try? context.save()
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
            Section {
                TextField(L10n.tr("plan.editor.ifPlaceholder"), text: $ifCue, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .frame(minHeight: HitTarget.minimum, alignment: .topLeading)
                    .accessibilityIdentifier("plan.if")
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                SectionHeader(title: L10n.tr("plan.editor.if"))
            }
            Section {
                TextField(L10n.tr("plan.editor.thenPlaceholder"), text: $thenAction, axis: .vertical)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .frame(minHeight: HitTarget.minimum, alignment: .topLeading)
                    .accessibilityIdentifier("plan.then")
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                SectionHeader(title: L10n.tr("plan.editor.then"))
            }
            Section {
                Picker(L10n.tr("plan.editor.feeling"), selection: $tag) {
                    Text(L10n.tr("plan.editor.anyFeeling")).tag(EmotionTag?.none)
                    ForEach(EmotionTag.allCases, id: \.self) { t in
                        Text(t.title).tag(Optional(t))
                    }
                }
                .textRole(.body)
                .tint(Color.steady.accentStrong)
                .listRowBackground(Color.steady.surfacePrimary)
                Toggle(L10n.tr("plan.editor.pin"), isOn: $pinned)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .tint(Color.steady.accentStrong)
                    .listRowBackground(Color.steady.surfacePrimary)
            } header: {
                SectionHeader(title: L10n.tr("plan.editor.feelingOptional"))
            }
            if existing == nil {
                Section {
                    ForEach(Self.templates.indices, id: \.self) { index in
                        let template = Self.templates[index]
                        Button {
                            ifCue = template.0
                            thenAction = template.1
                        } label: {
                            Text(L10n.f("plan.text", template.0, template.1))
                                .textRole(.body)
                                .foregroundStyle(Color.steady.accentStrong)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .listRowBackground(Color.steady.surfacePrimary)
                    }
                    Text(L10n.tr("plan.editor.caveat"))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                } header: {
                    SectionHeader(title: L10n.tr("plan.editor.ideas"))
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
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
