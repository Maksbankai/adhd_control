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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text(exercise.purpose)
                    .font(.title3)
                    .foregroundStyle(Color.textPrimary)

                HStack(spacing: Spacing.m) {
                    Label("About \(durationText(exercise.typicalSeconds))", systemImage: "clock")
                    Label(exercise.stage.title, systemImage: "circle.dashed")
                }
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)

                if !exercise.warnings.isEmpty {
                    Card {
                        Label("Before you start", systemImage: "exclamationmark.circle")
                            .font(.headline)
                            .foregroundStyle(Color.textPrimary)
                        ForEach(exercise.warnings, id: \.self) { warning in
                            Text("• \(warning)")
                                .font(.callout)
                                .foregroundStyle(Color.textPrimary)
                        }
                    }
                    .accessibilityIdentifier("exercise.warnings")
                }

                Card {
                    HStack {
                        Text("Evidence: \(exercise.evidence.letter), \(exercise.evidence.title)")
                            .font(.headline)
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Button {
                            showEvidenceInfo.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle")
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("What does this mean?")
                        .accessibilityIdentifier("exercise.evidenceInfo")
                    }
                    Text(exercise.evidenceNote)
                        .font(.callout)
                        .foregroundStyle(Color.textPrimary)
                    if showEvidenceInfo {
                        Text(exercise.evidence.explanation)
                            .font(.callout)
                            .foregroundStyle(Color.textSecondary)
                        if exercise.healthySamplesOnly {
                            Text("Studied mostly in people without ADHD or BPD.")
                                .font(.callout)
                                .foregroundStyle(Color.textSecondary)
                        }
                        Text("No technique here has been tested as an in-the-moment tool in ADHD or BPD.")
                            .font(.footnote)
                            .foregroundStyle(Color.textSecondary)
                    }
                }

                Card {
                    Text("Steps")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: Spacing.s) {
                            Text("\(index + 1).")
                                .font(.body.monospacedDigit())
                                .foregroundStyle(Color.textSecondary)
                            Text(step.text)
                                .font(.body)
                                .foregroundStyle(Color.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if !exercise.fits.isEmpty {
                    Text(fitText)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }

                Button("Start") { start() }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("exercise.start")

                Button {
                    ProfileStore.toggleFavourite(exerciseID, context: context)
                } label: {
                    Label(isFavourite ? "Remove from Toolkit" : "Add to Toolkit",
                          systemImage: isFavourite ? "star.slash" : "star")
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("exercise.favourite")
                .accessibilityValue(isFavourite ? "favourite" : "not favourite")
            }
            .padding(Spacing.margin)
        }
        .background(Color.bgBase.ignoresSafeArea())
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCrisis = true
                } label: {
                    Label("I'm in danger", systemImage: "exclamationmark.triangle.fill")
                        .labelStyle(.titleAndIcon)
                        .foregroundStyle(Color.dangerBg)
                }
                .accessibilityIdentifier("exercise.inDanger")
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
        .alert("Cold can affect your heart", isPresented: $showColdGate) {
            Button("I understand, continue") {
                let profile = ProfileStore.current(context)
                profile.coldCautionAccepted = true
                try? context.save()
                launch()
            }
            Button("Skip this", role: .cancel) {}
        } message: {
            Text("Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. Not sure? Skip it or ask your doctor.")
        }
    }

    private var fitText: String {
        var parts: [String] = []
        if exercise.fits.contains(.adhd) { parts.append("ADHD-friendly") }
        if exercise.fits.contains(.bpd) { parts.append("BPD-friendly") }
        return "Often suits: " + parts.joined(separator: ", ")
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
                        StageHeading(text: "Did that help?", subtitle: "Optional.")
                        Button("Helped") { rate(.helped) }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.helped")
                        Button("No change") { rate(.neutral) }
                            .buttonStyle(SecondaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.neutral")
                        Button("Made it worse") { rate(.worse) }
                            .buttonStyle(SecondaryButtonStyle())
                            .accessibilityIdentifier("library.feedback.worse")
                    case .worse:
                        StageHeading(text: "Thanks for telling me. That didn't work for you.",
                                     subtitle: "Let's try something different.")
                        ForEach(model.alternatives, id: \.self) { id in
                            Button(ExerciseCatalog.exercise(id).name) { switchTo(id) }
                                .buttonStyle(SecondaryButtonStyle())
                                .accessibilityIdentifier("library.alt.\(id.rawValue)")
                        }
                        Button("Stop for now") { dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.stop")
                    case .thanks:
                        StageHeading(text: "Thanks. That's saved on this device.")
                        Button("Close") { dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityIdentifier("library.close")
                    }
                }
                .padding(Spacing.margin)
            }
            .background(Color.bgBase.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Exit") {
                        model.runner.stop()
                        dismiss()
                    }
                    .accessibilityIdentifier("library.exit")
                }
                ToolbarItem(placement: .principal) {
                    if model.phase == .running {
                        Button(model.runner.isPaused ? "Resume" : "Pause") {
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
                        Label("I'm in danger", systemImage: "exclamationmark.triangle.fill")
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(Color.dangerBg)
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
