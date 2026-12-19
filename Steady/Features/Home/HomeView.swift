import SwiftData
import SwiftUI

/// Home tab (docs/redesign/01-design-specification.md section 8): one dominant Emergency card,
/// the danger action, the safety plan, the person's own toolkit and one calm-time suggestion.
/// No stats, streaks or counters.
struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @Query private var plans: [CrisisPlan]
    @Query(sort: \ToolkitItem.sortIndex) private var toolkit: [ToolkitItem]
    @State private var nudgeDismissed = false

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.homePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    header

                    if let warning = env.storeWarning {
                        Card {
                            Text(warning)
                                .textRole(.warning)
                                .foregroundStyle(Color.steady.textPrimary)
                        }
                    }

                    VStack(spacing: Spacing.sm) {
                        HeroCard(title: L10n.tr("home.emergency.title"),
                                 subtitle: L10n.tr("home.emergency.subtitle"),
                                 identifier: "home.emergency") {
                            startEmergency()
                        }
                        .accessibilityLabel(L10n.tr("home.emergency.label"))
                        .accessibilityHint(L10n.tr("home.emergency.hint"))
                        .accessibilitySortPriority(10)

                        InDangerButton(identifier: "home.inDanger", style: .outline) {
                            env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                        }
                        .accessibilitySortPriority(9)
                    }

                    if showNudge { nudge }

                    SafetyPlanCard(title: L10n.tr("home.safety.title"),
                                   status: L10n.tr(planIsFilled ? "home.safety.filled" : "home.safety.empty"),
                                   identifier: "home.safety") {
                        env.router.homePath.append(.safety)
                    }

                    toolkitSection

                    suggestionSection
                }
                .padding(.horizontal, Spacing.margin)
                .padding(.vertical, Spacing.m)
            }
            .background(Color.steady.backgroundPrimary.ignoresSafeArea())
            .navigationTitle("Steady")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .safety: SafetyView()
                }
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Steady")
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.steady.accentStrong)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr(greetingKey))
                .textRole(.screenTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Spacing.s)
        .accessibilityElement(children: .combine)
    }

    private var nudge: some View {
        Card {
            Text(L10n.tr("home.nudge.text"))
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.s) { nudgeButtons }
                VStack(spacing: Spacing.s) { nudgeButtons }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.nudge")
    }

    @ViewBuilder
    private var nudgeButtons: some View {
        Button(L10n.tr("home.nudge.open")) { env.router.homePath.append(.safety) }
            .buttonStyle(SecondaryButtonStyle())
        Button(L10n.tr("common.notNow")) { nudgeDismissed = true }
            .buttonStyle(TertiaryButtonStyle())
    }

    private var toolkitSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(title: L10n.tr("home.toolkit.title"))
                Button(L10n.tr("home.toolkit.all")) {
                    env.router.toolkitSegment = .mine
                    env.router.toolkitPath = []
                    env.router.selectedTab = .toolkit
                }
                .buttonStyle(TertiaryButtonStyle())
                .accessibilityIdentifier("home.toolkit")
            }

            if quickItems.isEmpty {
                Text(L10n.tr("home.toolkit.empty"))
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Spacing.sm) {
                        ForEach(quickItems) { item in
                            ToolkitTile(title: item.title, systemImage: item.symbol,
                                        identifier: "home.quick.\(item.id)") {
                                open(item)
                            }
                            .frame(width: 168)
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("home.quickRow")
            }
        }
    }

    private var suggestionSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: L10n.tr("home.suggestion.title"))
            let exercise = ExerciseCatalog.exercise(suggestedExercise)
            ExerciseCard(title: exercise.name,
                         metadata: L10n.f("library.about", durationText(exercise.typicalSeconds)),
                         systemImage: Self.symbol(for: exercise.kind),
                         identifier: "home.suggestion") {
                env.router.navigate(.exercise(suggestedExercise))
            }

            Button {
                env.router.showLibrary()
            } label: {
                NavigationRow(title: L10n.tr("home.browseExercises"),
                              systemImage: "list.bullet.rectangle", showsChevron: true)
                    .padding(.horizontal, Spacing.cardPadding)
                    .steadySurface(Color.steady.surfacePrimary, radius: Radius.card,
                                   stroke: Color.steady.border)
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("home.exercises")
        }
    }

    // MARK: - Data

    private struct QuickItem: Identifiable {
        let id: String
        let title: String
        let symbol: String
        let exercise: ExerciseID?
    }

    /// Up to four of the person's own items: favourites first, then pinned if-then plans.
    private var quickItems: [QuickItem] {
        var items: [QuickItem] = []
        for item in toolkit where item.kindRaw == ToolkitItem.favouriteKind {
            guard let id = item.exerciseID else { continue }
            let exercise = ExerciseCatalog.exercise(id)
            items.append(QuickItem(id: "fav.\(id.rawValue)", title: exercise.name,
                                   symbol: Self.symbol(for: exercise.kind), exercise: id))
        }
        let plans = toolkit.filter { $0.kindRaw == ToolkitItem.planKind }
            .sorted { a, b in a.isPinned != b.isPinned ? a.isPinned : a.sortIndex < b.sortIndex }
        for plan in plans {
            let title = plan.title.isEmpty ? plan.ifCue : plan.title
            guard !title.isEmpty else { continue }
            items.append(QuickItem(id: "plan.\(plan.id.uuidString)", title: title,
                                   symbol: "arrow.triangle.branch", exercise: nil))
        }
        return Array(items.prefix(4))
    }

    /// A favourite if there is one, otherwise slow-exhale breathing, the default first calming step.
    private var suggestedExercise: ExerciseID {
        toolkit.first { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseID != nil }?.exerciseID
            ?? .breathSlowExhale
    }

    private var greetingKey: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "home.greeting.morning"
        case 12..<18: return "home.greeting.afternoon"
        case 18..<23: return "home.greeting.evening"
        default: return "home.greeting.night"
        }
    }

    private var showNudge: Bool {
        guard !nudgeDismissed else { return false }
        let summaries = sessions.prefix(50).map {
            SafetyNudgePolicy.SessionSummary(startedAt: $0.startedAt, dangerAnswer: $0.dangerAnswer,
                                             finalIntensity: $0.finalIntensity)
        }
        return SafetyNudgePolicy.shouldNudge(Array(summaries), now: Date())
    }

    private var planIsFilled: Bool {
        guard let plan = plans.first else { return false }
        return [plan.warningSigns, plan.copingSteps, plan.distractions, plan.peopleToAsk,
                plan.professionals, plan.saferSpace, plan.reasonsToKeepGoing]
            .contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private func open(_ item: QuickItem) {
        if let id = item.exercise {
            env.router.navigate(.exercise(id))
        } else {
            env.router.toolkitSegment = .mine
            env.router.toolkitPath = []
            env.router.selectedTab = .toolkit
        }
    }

    private func startEmergency() {
        env.router.present(.emergency(EmergencyViewModel.make(context: context, env: env)))
    }

    static func symbol(for kind: ExerciseKind) -> String {
        switch kind {
        case .breathing: return "wind"
        case .body: return "figure.mind.and.body"
        case .attention: return "eye"
        case .grounding: return "leaf"
        case .thinking: return "text.bubble"
        case .actionPlan: return "arrow.triangle.branch"
        }
    }
}
