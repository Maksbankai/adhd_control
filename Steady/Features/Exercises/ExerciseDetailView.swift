import SwiftData
import SwiftUI
import UIKit

struct ExerciseDetailView: View {
    let exerciseID: ExerciseID
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query private var toolkit: [ToolkitItem]
    @Query private var profiles: [UserProfile]
    @State private var showEvidenceInfo = false
    @State private var session: ExerciseSessionModel?
    @State private var showCrisis = false
    @State private var showColdGate = false

    private var exercise: Exercise { ExerciseCatalog.exercise(exerciseID) }

    private var isFavourite: Bool {
        toolkit.contains { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseIDRaw == exerciseID.rawValue }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sectionGap) {
                header

                if !exercise.warnings.isEmpty {
                    Card {
                        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(Color.steady.accentWarmText)
                                .accessibilityHidden(true)
                            Text(L10n.tr("detail.beforeStart"))
                                .textRole(.cardTitle)
                                .foregroundStyle(Color.steady.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        ForEach(exercise.warnings, id: \.self) { warning in
                            Text(L10n.f("common.bullet", warning))
                                .textRole(.warning)
                                .foregroundStyle(Color.steady.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("exercise.warnings")
                }

                Card {
                    HStack(alignment: .top, spacing: Spacing.s) {
                        Text(L10n.f("detail.evidence", exercise.evidence.letter, exercise.evidence.title))
                            .textRole(.cardTitle)
                            .foregroundStyle(Color.steady.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button {
                            showEvidenceInfo.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle")
                                .foregroundStyle(Color.steady.accentStrong)
                                .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
                        }
                        .accessibilityLabel(L10n.tr("detail.whatDoesThisMean"))
                        .accessibilityIdentifier("exercise.evidenceInfo")
                    }
                    Text(exercise.evidenceNote)
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if showEvidenceInfo {
                        Text(exercise.evidence.explanation)
                            .textRole(.body)
                            .foregroundStyle(Color.steady.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if exercise.healthySamplesOnly {
                            Text(L10n.tr("detail.healthySamples"))
                                .textRole(.body)
                                .foregroundStyle(Color.steady.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text(L10n.tr("detail.noInMomentTrials"))
                            .textRole(.metadata)
                            .foregroundStyle(Color.steady.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Card {
                    Text(L10n.tr("detail.steps"))
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: Spacing.s) {
                            Text("\(index + 1).")
                                .textRole(.body)
                                .monospacedDigit()
                                .foregroundStyle(Color.steady.textSecondary)
                            Text(step.text)
                                .textRole(.body)
                                .foregroundStyle(Color.steady.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if !exercise.fits.isEmpty {
                    Text(fitText)
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: Spacing.sm) {
                    Button(L10n.tr("detail.start")) { start() }
                        .buttonStyle(PrimaryButtonStyle())
                        .accessibilityIdentifier("exercise.start")

                    Button {
                        ProfileStore.toggleFavourite(exerciseID, context: context)
                    } label: {
                        Label(isFavourite ? L10n.tr("detail.removeFavourite") : L10n.tr("detail.addFavourite"),
                              systemImage: isFavourite ? "star.slash" : "star")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("exercise.favourite")
                    .accessibilityValue(isFavourite ? "favourite" : "not favourite")
                }
            }
            .padding(Spacing.margin)
        }
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                DangerToolbarItem(identifier: "exercise.inDanger") { showCrisis = true }
            }
        }
        .fullScreenCover(item: $session) { model in
            ExerciseSessionView(model: model)
                .environment(env)
                .modelContainer(env.container)
        }
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen()
                .environment(env)
                .modelContainer(env.container)
        }
        .alert(L10n.tr("cold.alert.title"), isPresented: $showColdGate) {
            Button(L10n.tr("common.understandContinue")) {
                let profile = ProfileStore.current(context)
                profile.coldCautionAccepted = true
                try? context.save()
                launch()
            }
            Button(L10n.tr("cold.alert.skip"), role: .cancel) {}
        } message: {
            Text(L10n.tr("cold.alert.message"))
        }
    }

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    IconTile(systemImage: HomeView.symbol(for: exercise.kind), size: HitTarget.primary)
                    headerText
                }
            } else {
                HStack(alignment: .top, spacing: Spacing.m) {
                    IconTile(systemImage: HomeView.symbol(for: exercise.kind), size: HitTarget.primary)
                    headerText
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.m) { metaLabels }
                VStack(alignment: .leading, spacing: Spacing.xs) { metaLabels }
            }
            .textRole(.metadata)
            .foregroundStyle(Color.steady.textSecondary)
        }
    }

    private var headerText: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(exercise.name)
                .textRole(.sectionTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(exercise.purpose)
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var metaLabels: some View {
        Label(L10n.f("library.about", durationText(exercise.typicalSeconds)), systemImage: "clock")
        Label(exercise.stage.title, systemImage: "circle.dashed")
    }

    private var fitText: String {
        var parts: [String] = []
        if exercise.fits.contains(.adhd) { parts.append(L10n.tr("fit.adhd")) }
        if exercise.fits.contains(.bpd) { parts.append(L10n.tr("fit.bpd")) }
        return L10n.f("detail.oftenSuits", parts.joined(separator: ", "))
    }

    private func start() {
        let profile = ProfileStore.current(context)
        if exercise.traits.contains(.requiresHealthCaution) && !profile.coldCautionAccepted {
            showColdGate = true
            return
        }
        launch()
    }

    private func launch() {
        let profile = ProfileStore.current(context)
        env.applyFeedbackSettings(profile)
        let auto = AutoAdvancePolicy.isEnabled(userSetting: profile.autoAdvance && env.launch.autoAdvanceAllowed,
                                               voiceOverRunning: UIAccessibility.isVoiceOverRunning,
                                               switchControlRunning: UIAccessibility.isSwitchControlRunning)
        let runner = ExerciseRunner(exercise: exercise, variant: profile.preferredVariant,
                                    pace: profile.breathingPace, timeScale: env.launch.timeScale,
                                    autoAdvance: auto, haptics: env.haptics, voice: env.voice)
        session = ExerciseSessionModel(runner: runner, storeHistory: profile.storeHistory,
                                       testing: env.launch.isUITesting, profile: profile.flags,
                                       variant: profile.preferredVariant)
    }
}

/// Stand-alone run of one library exercise, with the same controls and feedback.
@MainActor
@Observable
final class ExerciseSessionModel: Identifiable {
    let id = UUID()
    var runner: ExerciseRunner
    let storeHistory: Bool
    let testing: Bool
    let profile: ProfileFlags
    let variant: DurationVariant
    var phase: Phase = .running
    var alternatives: [ExerciseID] = []

    enum Phase: Equatable { case running, feedback, worse, thanks }

    init(runner: ExerciseRunner, storeHistory: Bool, testing: Bool, profile: ProfileFlags, variant: DurationVariant) {
        self.runner = runner
        self.storeHistory = storeHistory
        self.testing = testing
        self.profile = profile
        self.variant = variant
    }
}

struct ExerciseSessionView: View {
    let model: ExerciseSessionModel
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showCrisis = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.l) {
                    switch model.phase {
                    case .running:
                        ExercisePlayerView(runner: model.runner, titleIdentifier: "library.exercise",
                                           testing: model.testing) {
                            model.runner.stop()
                            model.phase = .feedback
                        }
                    case .feedback:
                        StageHeading(text: L10n.tr("library.feedback.title"), subtitle: L10n.tr("common.optional"))
                        Button(HelpRating.helped.title) { rate(.helped) }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.helped")
                        Button(HelpRating.neutral.title) { rate(.neutral) }
                            .buttonStyle(SecondaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.neutral")
                        Button(HelpRating.worse.title) { rate(.worse) }
                            .buttonStyle(SecondaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.worse")
                    case .worse:
                        StageHeading(text: L10n.tr("alternative.title"),
                                     subtitle: L10n.tr("alternative.subtitle"))
                        ForEach(model.alternatives, id: \.self) { id in
                            Button(ExerciseCatalog.exercise(id).name) { switchTo(id) }
                                .buttonStyle(SecondaryButtonStyle())
                                .accessibilityIdentifier("library.alt.\(id.rawValue)")
                        }
                        Button(L10n.tr("common.stopForNow")) { dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.stop")
                    case .thanks:
                        StageHeading(text: L10n.tr("library.feedback.saved"))
                        Button(L10n.tr("common.close")) { dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.close")
                    }
                }
                .padding(Spacing.margin)
            }
            .background(Color.steady.backgroundPrimary.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("stage.control.exit")) {
                        model.runner.stop()
                        dismiss()
                    }
                    .accessibilityIdentifier("library.exit")
                }
                ToolbarItem(placement: .principal) {
                    if model.phase == .running {
                        Button(model.runner.isPaused ? L10n.tr("stage.control.resume") : L10n.tr("stage.control.pause")) {
                            if model.runner.isPaused { model.runner.resume() } else { model.runner.pause() }
                        }
                        .accessibilityIdentifier("library.pause")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.runner.pause()
                        showCrisis = true
                    } label: {
                        Label(L10n.tr("danger.button"), systemImage: "exclamationmark.triangle.fill")
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(Color.steady.dangerOnSurface)
                    }
                    .accessibilityIdentifier("library.inDanger")
                }
            }
            .fullScreenCover(isPresented: $showCrisis) {
                CrisisScreen()
                    .environment(env)
                .modelContainer(env.container)
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            model.runner.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            model.runner.stop()
        }
    }

    private func rate(_ rating: HelpRating) {
        SessionRecorder.rateLibrary(model.runner.exercise.id, rating, context: context, enabled: model.storeHistory)
        if rating == .worse {
            let ex = model.runner.exercise
            let input = RecommendationInput(stage: ex.stage == .regulate || ex.stage == .refocus ? ex.stage : .regulate,
                                            profile: model.profile, intensity: 7, tag: nil,
                                            variant: model.variant, stats: ProfileStore.feedbackStats(context),
                                            favourites: ProfileStore.favourites(context),
                                            sessionExcluded: [ex.id],
                                            breathingDeclinedThisSession: ex.usesBreath)
            model.alternatives = Array(RecommendationEngine().rankedExercises(input).map(\.id).prefix(2))
            model.phase = .worse
        } else {
            model.phase = .thanks
        }
    }

    private func switchTo(_ id: ExerciseID) {
        let old = model.runner
        old.stop()
        let profile = ProfileStore.current(context)
        let runner = ExerciseRunner(exercise: ExerciseCatalog.exercise(id), variant: model.variant,
                                    pace: profile.breathingPace, timeScale: env.launch.timeScale,
                                    autoAdvance: old.autoAdvance, haptics: env.haptics, voice: env.voice)
        model.runner = runner
        model.phase = .running
        runner.start()
    }
}
