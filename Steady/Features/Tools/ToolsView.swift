import SwiftData
import SwiftUI

/// Things prepared for later: the safety plan, people, own plans and every exercise.
struct ToolsView: View {
    @Environment(AppEnvironment.self) private var env
    @Query(sort: \ToolkitItem.sortIndex) private var items: [ToolkitItem]
    @State private var planSheet: PlanSheet?

    private enum PlanSheet: Identifiable {
        case new, edit(ToolkitItem)
        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let item): return item.id.uuidString
            }
        }
    }

    private var favourites: [Exercise] {
        items.filter { $0.kindRaw == ToolkitItem.favouriteKind }.compactMap(\.exerciseID).map(ExerciseCatalog.exercise)
    }

    private var plans: [ToolkitItem] {
        let all = items.filter { $0.kindRaw == ToolkitItem.planKind }
        return all.filter(\.isPinned) + all.filter { !$0.isPinned }
    }

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.toolsPath) {
            Screen(title: L10n.tr("tab.tools"), isRoot: true) {
                VStack(spacing: Space.m) {
                    safetyPlan
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Space.m) { smallTiles }.frame(minWidth: 320)
                        VStack(spacing: Space.m) { smallTiles }
                    }
                }
                exercises
                myPlans
                NavigationLink(value: ToolsRoute.words) {
                    Panel { Row(L10n.tr("tools.words"), subtitle: L10n.tr("tools.words.note"), chevron: true) }
                }
                .buttonStyle(PressStyle())
                .accessibilityIdentifier("tools.words")
            }
            .navigationDestination(for: ToolsRoute.self) { route in
                switch route {
                case .safetyPlan: SafetyPlanView()
                case .people: TrustedPeopleView()
                case .library(let stage): ExerciseListView(stage: stage)
                case .exercise(let id): ExerciseDetailView(exerciseID: id)
                case .words: WordsView()
                }
            }
            .sheet(item: $planSheet) { sheet in
                switch sheet {
                case .new: PlanEditor(existing: nil)
                case .edit(let plan): PlanEditor(existing: plan)
                }
            }
        }
    }

    // MARK: Safety

    private var safetyPlan: some View {
        NavigationLink(value: ToolsRoute.safetyPlan) {
            HStack(spacing: Space.l) {
                SolarIcon("shield-check-bold", size: 34)
                Text(L10n.tr("safety.myPlan").softHyphenated).accessibilityLabel(L10n.tr("safety.myPlan"))
                    .type(.heading, .lab.onInk)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                SolarIcon("alt-arrow-right-linear", size: 20)
            }
            .foregroundStyle(Color.lab.onInk)
            .padding(Space.xl)
            .frame(minHeight: 96)
            .background(Color.lab.ink, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("tools.safetyPlan")
    }

    @ViewBuilder
    private var smallTiles: some View {
        NavigationLink(value: ToolsRoute.people) {
            smallTile("users-group-rounded-linear", L10n.tr("tools.people"))
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("tools.people")
        Button { env.router.present(.letGo) } label: {
            smallTile("pen-new-square-linear", L10n.tr("letGo.title"))
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("tools.letGo")
    }

    private func smallTile(_ icon: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SolarIcon(icon, size: 28)
            Text(title).type(.row).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.lab.ink)
        .padding(Space.l)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(Color.lab.card, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }

    // MARK: Exercises

    /// Ordered by how tangled things are: from a tight knot to a loose thread.
    private var exercises: some View {
        Panel(L10n.tr("tools.exercises")) {
            ForEach(favourites) { exercise in
                NavigationLink(value: ToolsRoute.exercise(exercise.id)) {
                    Row(exercise.name, subtitle: durationText(exercise.typicalSeconds), leading: {
                        SolarIcon("star-bold", size: 24).frame(width: 52).foregroundStyle(Color.lab.ink)
                    })
                }
                .buttonStyle(PressStyle())
                .accessibilityIdentifier("toolkit.favourite.\(exercise.id.rawValue)")
            }
            ForEach(ExerciseStage.allCases, id: \.self) { stage in
                NavigationLink(value: ToolsRoute.library(stage)) {
                    Row(stage.title, chevron: true, leading: { KnotTile(level: stage.level) })
                }
                .buttonStyle(PressStyle())
                .accessibilityIdentifier("tools.stage.\(stage.rawValue)")
            }
            NavigationLink(value: ToolsRoute.library(nil)) {
                Row(L10n.tr("tools.allExercises"), chevron: true, leading: {
                    SolarIcon("magnifier-linear", size: 26).frame(width: 52).foregroundStyle(Color.lab.ink)
                })
            }
            .buttonStyle(PressStyle())
            .accessibilityIdentifier("tools.library")
        }
    }

    // MARK: If-then plans

    private var myPlans: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Panel(L10n.tr("toolkit.plans")) {
                if plans.isEmpty {
                    Row(L10n.tr("toolkit.plans.empty"))
                }
                ForEach(plans) { plan in
                    Button { planSheet = .edit(plan) } label: {
                        Row(plan.planText, trailing: {
                            if plan.isPinned {
                                SolarIcon("pin-bold", size: 20)
                                    .foregroundStyle(Color.lab.ink)
                                    .accessibilityHidden(false)
                                    .accessibilityLabel(L10n.tr("toolkit.pinned"))
                            }
                        })
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("toolkit.plan")
                }
            }
            Button(L10n.tr("toolkit.addPlan")) { planSheet = .new }
                .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.card))
                .accessibilityIdentifier("toolkit.addPlan")
        }
    }
}

/// Ready sentences for a hard moment. Long press or the button copies one.
struct WordsView: View {
    @State private var copied: String?

    var body: some View {
        Screen(title: L10n.tr("tools.words")) {
            Panel(L10n.tr("toolkit.breakScript"), note: ChooseCopy.breakCaveat) { line(ChooseCopy.breakScript) }
            Panel(L10n.tr("choose.calmExamples"), note: L10n.tr("toolkit.messages.note")) {
                ForEach(ChooseCopy.calmMessages, id: \.self) { line($0) }
            }
        }
    }

    private func line(_ text: String) -> some View {
        Button {
            UIPasteboard.general.string = text
            copied = text
            AccessibilityNotification.Announcement(L10n.tr("tools.copied")).post()
        } label: {
            Row(text, subtitle: copied == text ? L10n.tr("tools.copied") : nil, trailing: {
                SolarIcon("copy-linear", size: 22).foregroundStyle(Color.lab.inkSoft)
            })
        }
        .buttonStyle(PressStyle())
        .accessibilityHint(L10n.tr("tools.copy"))
    }
}

/// "If ___, then I ___." Neutral templates; nothing is preselected.
struct PlanEditor: View {
    let existing: ToolkitItem?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [ToolkitItem]
    @State private var ifCue: String
    @State private var thenAction: String
    @State private var tag: EmotionTag?
    @State private var pinned: Bool

    init(existing: ToolkitItem?) {
        self.existing = existing
        _ifCue = State(initialValue: existing?.ifCue ?? "")
        _thenAction = State(initialValue: existing?.thenAction ?? "")
        _tag = State(initialValue: existing?.emotionTag)
        _pinned = State(initialValue: existing?.isPinned ?? false)
    }

    private static var templates: [(cue: String, action: String)] {
        (0..<3).map { (L10n.tr("plan.template.\($0).if"), L10n.tr("plan.template.\($0).then")) }
    }

    var body: some View {
        EditorSheet(title: L10n.tr(existing == nil ? "plan.editor.new" : "plan.editor.edit"),
                    canSave: !ifCue.trimmed.isEmpty && !thenAction.trimmed.isEmpty,
                    saveIdentifier: "plan.save", onSave: save) {
            field(L10n.tr("plan.editor.if"), prompt: L10n.tr("plan.editor.ifPlaceholder"), text: $ifCue, id: "plan.if")
            field(L10n.tr("plan.editor.then"), prompt: L10n.tr("plan.editor.thenPlaceholder"), text: $thenAction,
                  id: "plan.then")
            if existing == nil {
                VStack(alignment: .leading, spacing: Space.m) {
                    Panel(L10n.tr("plan.editor.ideas"), note: L10n.tr("plan.editor.caveat")) {
                        ForEach(Self.templates.indices, id: \.self) { index in
                            let template = Self.templates[index]
                            Button {
                                ifCue = template.cue
                                thenAction = template.action
                            } label: {
                                Row(L10n.f("plan.text", template.cue, template.action))
                            }
                            .buttonStyle(PressStyle())
                            .accessibilityIdentifier("plan.idea.\(index)")
                        }
                    }
                }
            }
            VStack(alignment: .leading, spacing: Space.m) {
                Text(L10n.tr("plan.editor.feelingOptional")).type(.heading).accessibilityAddTraits(.isHeader)
                Flow {
                    ForEach(EmotionTag.allCases, id: \.self) { item in
                        Chip(title: item.title, isSelected: tag == item, identifier: "plan.tag.\(item.rawValue)") {
                            tag = tag == item ? nil : item
                        }
                    }
                }
            }
            Panel { SwitchRow(L10n.tr("plan.editor.pin"), isOn: $pinned) }
            if let existing {
                Button(L10n.tr("common.delete"), role: .destructive) {
                    context.delete(existing)
                    try? context.save()
                    dismiss()
                }
                .buttonStyle(TextButtonStyle())
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("plan.delete")
            }
        }
    }

    private func field(_ title: String, prompt: String, text: Binding<String>, id: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title).type(.heading).accessibilityAddTraits(.isHeader)
            TextField(prompt, text: text, axis: .vertical).lineLimit(2...6).labField().accessibilityIdentifier(id)
        }
    }

    private func save() -> Bool {
        let plan: ToolkitItem
        if let existing {
            plan = existing
        } else {
            plan = ToolkitItem(kind: ToolkitItem.planKind,
                               sortIndex: items.filter { $0.kindRaw == ToolkitItem.planKind }.count)
            context.insert(plan)
        }
        plan.ifCue = ifCue.trimmed
        plan.thenAction = thenAction.trimmed
        plan.title = plan.ifCue
        plan.emotionTag = tag
        plan.isPinned = pinned
        try? context.save()
        return true
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
