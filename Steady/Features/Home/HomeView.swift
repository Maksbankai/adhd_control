import SwiftData
import SwiftUI

/// Start tab, Steady 3 (spec §4.1): one question, the pearl on its orbit, one big action.
/// Tap the pearl for a random mini activity; drag it onto a button to open that button.
/// The SOS pill sits top right like on every other screen. No stats, streaks or counters.
struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @Query private var plans: [CrisisPlan]
    @Query(sort: \ToolkitItem.sortIndex) private var toolkit: [ToolkitItem]
    @State private var nudgeDismissed = false

    @State private var phase: OrbitPhase = .idle
    /// "Write and let go" is open.
    @State private var releaseOpen = false
    @State private var pearlCenter: CGPoint = .zero
    @State private var screenWidth: CGFloat = 393
    /// A target being opened: which one and where it sits on screen (the flood grows from there).
    @State private var launch: Launch?
    @Query private var profiles: [UserProfile]
    @Query(sort: \ReturnItem.dueAt) private var waiting: [ReturnItem]
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.homePath) {
            // No ScrollView for the orbit: a scroll view's pan steals the pearl drag, and switching layouts
            // mid-drag made the pearl jump. Large text / VoiceOver uses the scrolling list instead.
            ZStack {
                Group {
                    if useFallback {
                        ScrollView { content }
                    } else {
                        content.frame(maxHeight: .infinity, alignment: .top)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
                .onChange(of: useFallback, initial: true) { _, list in if list { env.router.homePearl = nil } }
                .onChange(of: orbitRadius) { _, radius in
                    if let place = env.router.homePearl {
                        env.router.homePearl = PearlPlace(center: place.center, size: radius)
                    }
                }

                if releaseOpen {
                    PearlReleaseView(hapticsOn: profiles.first?.hapticsEnabled ?? true) {
                        setRelease(open: false)
                    }
                    .transition(calmMotion ? .opacity : .pearlReveal(center: pearlCenter, startDiameter: orbitRadius))
                    .zIndex(2)
                }

                if let launch, targets.indices.contains(launch.index) {
                    OrbitLaunchFlood(target: targets[launch.index], center: launch.center)
                        .zIndex(3)
                }
            }
            .toolbar(releaseOpen ? .hidden : .visible, for: .tabBar)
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
        VStack(alignment: .leading, spacing: useFallback ? Spacing.l : 0) {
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
                // First in the list: at the largest text sizes the end of it is under the tab bar.
                emergencyButton
                OrbitListFallback(targets: targets) { env.openMini(.draw) }
                if showNudge { nudge } else if somethingWaits { waitingLink }
            } else {
                Spacer(minLength: Spacing.s)
                OrbitView(targets: targets, phase: $phase, radius: orbitRadius, pearlSize: orbitRadius,
                          scattered: releaseOpen || env.router.mini != nil,
                          swells: releaseOpen,
                          onPearlTap: { env.openMini(.draw, origin: pearlCenter, size: orbitRadius) },
                          onPearlCenter: {
                              pearlCenter = $0
                              env.router.homePearl = PearlPlace(center: $0, size: orbitRadius)
                          },
                          launchingIndex: launch?.index,
                          onLaunch: { activate($0, at: $1) })
                    .frame(maxWidth: .infinity)
                    // The orbit is wider than the text column; without this it pushes every margin out.
                    .padding(.horizontal, -Spacing.margin)
                Spacer(minLength: Spacing.s)
                Group {
                    if showNudge && phase == .idle {
                        nudge
                    } else if somethingWaits && phase == .idle {
                        waitingLink
                    } else {
                        hint
                    }
                }
                // The same height for all of them: the pearl above must not move when one takes another's place.
                .frame(minHeight: HitTarget.minimum)
                .padding(.bottom, Spacing.sm)
                emergencyButton
            }
        }
        .padding(.horizontal, Spacing.margin)
        .padding(.top, Spacing.s)
        .padding(.bottom, useFallback ? Spacing.xl : Spacing.s)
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
                // One line, always: a title that wraps while dragging would move the orbit under the finger.
                .lineLimit(1)
                .minimumScaleFactor(0.6)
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
            .lineLimit(2, reservesSpace: true)
            .frame(maxWidth: .infinity)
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

    /// A letter or a task whose time has come. A quiet line, never a badge.
    private var somethingWaits: Bool { waiting.contains { $0.gameID != nil && $0.isDue() } }

    private var waitingLink: some View {
        Button(L10n.tr("home.waiting")) {
            let due = waiting.filter { $0.gameID != nil && $0.isDue() }
            env.open(due.count == 1 ? .waitingItem(due[0].id) : .waiting)
        }
        .font(TextRole.nunito(.bold, 15, .subheadline))
        .foregroundStyle(Color.steady.accentStrong)
        .frame(maxWidth: .infinity, minHeight: HitTarget.minimum)
        .accessibilityIdentifier("home.waiting")
    }

    // MARK: - Orbit

    /// Orbit as big as the screen allows: targets (66 pt + label) must stay inside the width.
    private var orbitRadius: CGFloat { min(150, max(112, (screenWidth - 100) / 2)) }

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
                        preview: L10n.tr("home.target.plan.preview"),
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
            OrbitTarget(id: "release", icon: "feather", title: L10n.tr("home.target.release"),
                        preview: L10n.tr("home.target.release"),
                        detail: L10n.tr("pearl.release.hint"),
                        accessibilityIdentifier: "home.release") {
                setRelease(open: true)
            },
        ]
    }

    private struct Launch: Equatable {
        let index: Int
        let center: CGPoint
    }

    /// Plays the target's transition (pearl dives in, the honey flood grows from the button, the icon does its
    /// gesture), then opens it. The flood is cleared without animation once the next screen covers Home.
    /// Reduce Motion / sensory mode: opens at once.
    private func activate(_ index: Int, at point: CGPoint) {
        let list = targets
        guard list.indices.contains(index), launch == nil else { return }
        if calmMotion {
            list[index].action()
            return
        }
        launch = Launch(index: index, center: point)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(650))
            list[index].action()
            try? await Task.sleep(for: .milliseconds(800))
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { launch = nil }
        }
    }

    private var calmMotion: Bool { reduceMotion || (profiles.first?.sensoryMode ?? false) }

    private func setRelease(open: Bool) {
        withAnimation(calmMotion ? .easeInOut(duration: 0.2) : .easeInOut(duration: open ? 0.75 : 0.6)) { releaseOpen = open }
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
