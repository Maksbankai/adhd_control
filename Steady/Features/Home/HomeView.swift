import SwiftData
import SwiftUI

/// Home tab, Phase 7.5 cleanup: one question, one big action, two rows, nothing else competing.
/// The SOS pill sits top right like on every other screen. No stats, streaks or counters.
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
                    topBar

                    if let warning = env.storeWarning {
                        Card {
                            Text(warning)
                                .textRole(.warning)
                                .foregroundStyle(Color.steady.textPrimary)
                        }
                    }

                    question

                    HeroCard(title: L10n.tr("home.emergency.title"),
                             subtitle: L10n.tr("home.emergency.subtitle"),
                             identifier: "home.emergency",
                             actionTitle: L10n.tr("home.emergency.start")) {
                        startEmergency()
                    }
                    .accessibilityLabel(L10n.tr("home.emergency.label"))
                    .accessibilityHint(L10n.tr("home.emergency.hint"))
                    .accessibilitySortPriority(10)

                    if showNudge { nudge }

                    VStack(spacing: Spacing.sm) {
                        HomeRow(title: L10n.tr("home.safety.title"),
                                subtitle: L10n.tr(planIsFilled ? "home.safety.filled" : "home.safety.empty"),
                                systemImage: "shield.lefthalf.filled",
                                actionTitle: L10n.tr("home.row.open"),
                                identifier: "home.safety") {
                            env.router.homePath.append(.safety)
                        }

                        let exercise = ExerciseCatalog.exercise(suggestedExercise)
                        HomeRow(title: exercise.name,
                                subtitle: L10n.f(hasFavourite ? "home.favourite.meta" : "home.tryThis.meta",
                                                 durationText(exercise.typicalSeconds)),
                                systemImage: Self.symbol(for: exercise.kind),
                                actionTitle: L10n.tr("home.row.start"),
                                identifier: "home.suggestion") {
                            env.router.navigate(.exercise(suggestedExercise))
                        }
                    }

                    Button(L10n.tr("home.browseExercises")) {
                        env.router.showLibrary()
                    }
                    .buttonStyle(TertiaryButtonStyle())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("home.exercises")
                }
                .padding(.horizontal, Spacing.margin)
                .padding(.top, Spacing.s)
                .padding(.bottom, Spacing.xl)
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

    private var topBar: some View {
        HStack {
            Text("Steady")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(Color.steady.accentStrong)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            DangerToolbarItem(identifier: "home.inDanger") {
                env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
            }
            .accessibilitySortPriority(9)
        }
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(L10n.tr(greetingKey))
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textSecondary)
            Text(L10n.tr("home.question"))
                .textRole(.screenTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Spacing.m)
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

    // MARK: - Data

    /// A favourite if there is one, otherwise slow-exhale breathing, the default first calming step.
    private var suggestedExercise: ExerciseID {
        toolkit.first { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseID != nil }?.exerciseID
            ?? .breathSlowExhale
    }

    private var hasFavourite: Bool {
        toolkit.contains { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseID != nil }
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

/// One quiet Home row: icon tile, what it is, when to use it, and a verb saying what tapping does.
private struct HomeRow: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let actionTitle: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(Color.steady.accentStrong)
                    .frame(width: HitTarget.minimum, height: HitTarget.minimum)
                    .background(Color.steady.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                    Text(subtitle)
                        .textRole(.secondary)
                        .foregroundStyle(Color.steady.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Spacing.s)
                Text(actionTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.steady.accentStrong)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .steadySurface(Color.steady.surfacePrimary, radius: Radius.card, stroke: Color.steady.border)
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(actionTitle)
        .accessibilityIdentifier(identifier)
    }
}
