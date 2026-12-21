import SwiftData
import SwiftUI

/// Start tab, Steady 3 (spec §4.1, revised 2026-12-21): one question, the pearl, four buttons, one big action.
/// Tap the pearl for full-screen breathing; drag it onto a button to open that button.
/// The SOS pill sits top right like on every other screen. No stats, streaks or counters.
struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @Query private var plans: [CrisisPlan]
    @Query(sort: \ToolkitItem.sortIndex) private var toolkit: [ToolkitItem]
    @State private var nudgeDismissed = false

    @State private var phase: OrbitPhase = .idle
    @State private var pearlOpen = false
    @Namespace private var pearlSpace
    @Query private var profiles: [UserProfile]
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.homePath) {
            // No ScrollView when everything fits: a scroll view's pan steals the pearl drag.
            ZStack {
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView { content }
                }
                .frame(maxHeight: .infinity, alignment: .top)

                if pearlOpen {
                    PearlBreathView(namespace: pearlSpace, pattern: breathPattern,
                                    hapticsOn: profiles.first?.hapticsEnabled ?? true) {
                        setPearl(open: false)
                    }
                    .transition(.opacity)
                    .zIndex(2)
                }
            }
            .toolbar(pearlOpen ? .hidden : .visible, for: .tabBar)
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

    private var content: some View {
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

            if useFallback {
                OrbitListFallback(targets: targets) { setPearl(open: true) }
            } else {
                PearlDock(targets: targets, phase: $phase, pearlNamespace: pearlSpace,
                          pearlHidden: pearlOpen) {
                    setPearl(open: true)
                }
            }

            if showNudge && phase == .idle { nudge } else if !useFallback { hint }

            emergencyButton
        }
        .padding(.horizontal, Spacing.margin)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.xl)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: - Sections

    private var topBar: some View {
        HStack {
            Text("Steady")
                .font(TextRole.pally(.bold, 19, .title3))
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
                .font(TextRole.nunito(.medium, 17, .body))
                .foregroundStyle(Color.steady.textSecondary)
            Text(title)
                .textRole(.homeTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .calmAnimation(Motion.standard, value: title)
        }
        .padding(.top, Spacing.m)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var hint: some View {
        Text(L10n.tr(hintKey))
            .font(TextRole.nunito(.medium, 15, .subheadline))
            .foregroundStyle(Color.steady.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            .calmAnimation(Motion.standard, value: hintKey)
            .accessibilityHidden(true)
    }

    private var emergencyButton: some View {
        Button(action: startEmergency) {
            HStack(spacing: Spacing.s) {
                Text(L10n.tr("home.emergency.title"))
                Image.solar("arrow-right-linear")
                    .resizable()
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(PillButtonStyle(kind: .primary))
        .accessibilityLabel(L10n.tr("home.emergency.label"))
        .accessibilityHint(L10n.tr("home.emergency.hint"))
        .accessibilityIdentifier("home.emergency")
        .accessibilitySortPriority(10)
    }

    private var nudge: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.s) { nudgeButtons }
            VStack(alignment: .leading, spacing: Spacing.xs) { nudgeButtons }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.nudge")
    }

    @ViewBuilder
    private var nudgeButtons: some View {
        Button(L10n.tr("home.nudge.link")) { env.router.homePath.append(.safety) }
            .font(TextRole.nunito(.bold, 15, .subheadline))
            .foregroundStyle(Color.steady.accentStrong)
            .frame(minHeight: HitTarget.minimum)
        Button(L10n.tr("common.notNow")) { nudgeDismissed = true }
            .font(TextRole.nunito(.medium, 15, .subheadline))
            .foregroundStyle(Color.steady.textSecondary)
            .frame(minHeight: HitTarget.minimum)
    }

    // MARK: - Orbit

    private var useFallback: Bool { voiceOver || typeSize >= .accessibility1 }

    private var targets: [OrbitTarget] {
        let exercise = ExerciseCatalog.exercise(suggestedExercise)
        return [
            OrbitTarget(id: "breath", icon: "wind", title: L10n.tr("home.target.breath"),
                        preview: L10n.f("home.target.breath.preview", durationText(exercise.typicalSeconds)),
                        detail: exercise.name,
                        accessibilityIdentifier: "home.suggestion") {
                env.router.navigate(.exercise(suggestedExercise))
            },
            OrbitTarget(id: "checkin", icon: "smile-circle", title: L10n.tr("home.target.checkin"),
                        preview: L10n.tr("home.target.checkin.preview"),
                        detail: L10n.tr("home.tile.checkin"),
                        accessibilityIdentifier: "home.checkin") {
                // S3-4 replaces this with the check-in wheel sheet.
                env.router.navigate(.tab(.journal))
            },
            OrbitTarget(id: "plan", icon: "shield-check", title: L10n.tr("home.target.plan"),
                        preview: L10n.tr("home.safety.title"),
                        detail: L10n.tr(planIsFilled ? "home.tile.plan.filled" : "home.tile.plan.empty"),
                        accessibilityIdentifier: "home.safety") {
                env.router.homePath.append(.safety)
            },
            OrbitTarget(id: "toolkit", icon: "widget-4", title: L10n.tr("home.target.toolkit"),
                        preview: L10n.tr("home.target.toolkit"),
                        detail: L10n.tr("home.browseExercises"),
                        accessibilityIdentifier: "home.exercises") {
                env.router.showLibrary()
            },
        ]
    }

    private var breathPattern: BreathingPattern {
        let pace = profiles.first?.breathingPace ?? .medium
        return BreathingPattern(inhale: pace.inhale, exhale: pace.exhale, cycles: 6)
    }

    private func setPearl(open: Bool) {
        let calm = reduceMotion || (profiles.first?.sensoryMode ?? false)
        withAnimation(calm ? nil : .spring(response: 0.6, dampingFraction: 0.9)) { pearlOpen = open }
    }

    private var title: String {
        switch phase {
        case .hot(let i) where targets.indices.contains(i): return targets[i].preview
        default: return L10n.tr("home.question")
        }
    }

    private var hintKey: String {
        switch phase {
        case .hot: return "home.orbit.release"
        default: return "home.orbit.hint"
        }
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
