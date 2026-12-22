import SwiftData
import SwiftUI
import UIKit

/// Exercises of one kind, or all of them with search. Filters live in one menu.
struct ExerciseListView: View {
    @State private var filter: LibraryFilter
    private let stage: ExerciseStage?

    init(stage: ExerciseStage?) {
        self.stage = stage
        _filter = State(initialValue: LibraryFilter(stage: stage))
    }

    private var results: [Exercise] { ExerciseCatalog.all.filter { filter.matches($0) } }

    var body: some View {
        Screen(title: stage?.title ?? L10n.tr("tools.allExercises")) {
            if stage == nil {
                HStack(spacing: Space.s) {
                    TextField(L10n.tr("library.search"), text: $filter.search)
                        .labField()
                        .submitLabel(.search)
                        .accessibilityIdentifier("library.search")
                    filterMenu
                }
                if filter.activeCount > 0 || !filter.search.isEmpty {
                    Note(L10n.plural("library.count", results.count))
                }
            }
            if results.isEmpty {
                Text(L10n.tr("library.noResults")).type(.body)
            } else {
                Panel {
                    ForEach(results) { exercise in
                        NavigationLink(value: ToolsRoute.exercise(exercise.id)) {
                            Row(exercise.name, subtitle: "\(durationText(exercise.typicalSeconds)) · \(exercise.purpose)",
                                leading: { if stage == nil { KnotTile(level: exercise.stage.level, size: 44) } })
                        }
                        .buttonStyle(PressStyle())
                        .accessibilityIdentifier("library.row.\(exercise.id.rawValue)")
                    }
                }
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            picker(L10n.tr("library.filter.intensity"), $filter.band, IntensityBand.allCases, \.title)
            picker(L10n.tr("library.filter.duration"), $filter.duration, DurationVariant.allCases, \.title)
            picker(L10n.tr("library.filter.type"), $filter.kind, ExerciseKind.allCases, \.title)
            picker(L10n.tr("library.filter.suits"), $filter.suits, FitTag.allCases, \.title)
            if filter.activeCount > 0 {
                Button(L10n.tr("library.clearFilters")) { filter = LibraryFilter(stage: stage, search: filter.search) }
            }
        } label: {
            HStack(spacing: Space.xs) {
                SolarIcon("tuning-2-linear", size: 22)
                if filter.activeCount > 0 { Text("\(filter.activeCount)").type(.small, .lab.onInk) }
            }
            .foregroundStyle(filter.activeCount > 0 ? Color.lab.onInk : Color.lab.ink)
            .padding(.horizontal, Space.m)
            .frame(minWidth: 52, minHeight: 52)
            .background(filter.activeCount > 0 ? Color.lab.ink : Color.lab.mist, in: Capsule())
        }
        .accessibilityLabel(L10n.tr("library.filters"))
        .accessibilityValue(filter.activeCount > 0 ? "\(filter.activeCount)" : "")
        .accessibilityIdentifier("library.filters")
    }

    private func picker<T: Hashable>(_ title: String, _ selection: Binding<T?>, _ values: [T],
                                     _ name: KeyPath<T, String>) -> some View {
        Picker(title, selection: selection) {
            Text(L10n.tr("library.filter.any")).tag(T?.none)
            ForEach(values, id: \.self) { Text($0[keyPath: name]).tag(Optional($0)) }
        }
        .pickerStyle(.menu)
    }
}

extension FitTag {
    var title: String { L10n.tr("fit.\(rawValue)") }
}

/// What it is for and a start button. Warnings are always visible; the rest unfolds on request.
struct ExerciseDetailView: View {
    let exerciseID: ExerciseID
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query private var toolkit: [ToolkitItem]
    @State private var session: ExerciseSessionModel?
    @State private var showColdGate = false
    @State private var showSteps = false
    @State private var showEvidence = false

    private var exercise: Exercise { ExerciseCatalog.exercise(exerciseID) }

    private var isFavourite: Bool {
        toolkit.contains { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseIDRaw == exerciseID.rawValue }
    }

    var body: some View {
        Screen(title: exercise.name) {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(exercise.purpose).type(.body)
                Text(L10n.f("library.about", durationText(exercise.typicalSeconds))).type(.small, .lab.inkSoft)
            }
            .fixedSize(horizontal: false, vertical: true)
            ThreadView(tangle: max(0.12, exercise.stage.level), ground: .feeling(exercise.stage.level), length: 1050)
                .frame(height: 170)
                .background(Color.feeling(exercise.stage.level))
                .clipShape(RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
            if !exercise.warnings.isEmpty {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text(L10n.tr("detail.beforeStart")).type(.row).accessibilityAddTraits(.isHeader)
                    ForEach(exercise.warnings, id: \.self) { Text($0).type(.body) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(Space.l)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay {
                    RoundedRectangle(cornerRadius: Corner.card, style: .continuous)
                        .strokeBorder(Color.lab.outline, lineWidth: 2)
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("exercise.warnings")
            }
            VStack(spacing: Space.m) {
                Button(L10n.tr("detail.start"), action: start)
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("exercise.start")
                Button { ProfileStore.toggleFavourite(exerciseID, context: context) } label: {
                    HStack(spacing: Space.s) {
                        SolarIcon(isFavourite ? "star-bold" : "star-linear", size: 20)
                        Text(L10n.tr(isFavourite ? "detail.removeFavourite" : "detail.addFavourite"))
                    }
                }
                .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.card))
                .accessibilityIdentifier("exercise.favourite")
                .accessibilityValue(isFavourite ? "favourite" : "not favourite")
            }
            Panel {
                unfoldRow(L10n.tr("detail.steps"), isOpen: $showSteps, id: "exercise.steps")
                if showSteps {
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        Row(step.text, leading: {
                            Text("\(index + 1)").type(.digits, .lab.inkSoft).frame(minWidth: 28)
                        })
                    }
                }
                unfoldRow(L10n.tr("detail.howSure"), isOpen: $showEvidence, id: "exercise.evidenceInfo")
                if showEvidence { evidence }
            }
        }
        .fullScreenCover(item: $session) { model in
            ExerciseSessionView(model: model).environment(env).modelContainer(env.container)
        }
        .alert(L10n.tr("cold.alert.title"), isPresented: $showColdGate) {
            Button(L10n.tr("common.understandContinue")) {
                ProfileStore.current(context).coldCautionAccepted = true
                try? context.save()
                launch()
            }
            Button(L10n.tr("cold.alert.skip"), role: .cancel) {}
        } message: {
            Text(L10n.tr("cold.alert.message"))
        }
    }

    private func unfoldRow(_ title: String, isOpen: Binding<Bool>, id: String) -> some View {
        Button { isOpen.wrappedValue.toggle() } label: {
            Row(title, trailing: {
                SolarIcon("alt-arrow-down-linear", size: 18)
                    .foregroundStyle(Color.lab.inkSoft)
                    .rotationEffect(.degrees(isOpen.wrappedValue ? 180 : 0))
            })
        }
        .buttonStyle(PressStyle())
        .accessibilityValue(L10n.tr(isOpen.wrappedValue ? "common.expanded" : "common.collapsed"))
        .accessibilityIdentifier(id)
    }

    private var evidence: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(L10n.f("detail.evidence", exercise.evidence.letter, exercise.evidence.title)).type(.row)
            Text(exercise.evidenceNote).type(.body)
            Text(exercise.evidence.explanation).type(.body)
            if exercise.healthySamplesOnly { Text(L10n.tr("detail.healthySamples")).type(.body) }
            Text(L10n.tr("detail.noInMomentTrials")).type(.small, .lab.inkSoft)
            if !exercise.fits.isEmpty {
                Text(L10n.f("detail.oftenSuits", FitTag.allCases.filter(exercise.fits.contains).map(\.title)
                    .joined(separator: ", "))).type(.small, .lab.inkSoft)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func start() {
        if exercise.traits.contains(.requiresHealthCaution) && !ProfileStore.current(context).coldCautionAccepted {
            showColdGate = true
        } else {
            launch()
        }
    }

    private func launch() {
        let profile = ProfileStore.current(context)
        env.applyFeedbackSettings(profile)
        session = ExerciseSessionModel(exerciseID: exerciseID, profile: profile, env: env)
    }
}

/// Stand-alone run of one exercise, with the same player as the guided path.
@MainActor
@Observable
final class ExerciseSessionModel: Identifiable {
    enum Phase: Equatable { case running, feedback, worse }

    let id = UUID()
    private(set) var runner: ExerciseRunner
    var phase: Phase = .running
    private(set) var alternatives: [ExerciseID] = []
    let testing: Bool
    private let storeHistory: Bool
    private let profile: ProfileFlags
    private let variant: DurationVariant
    private let makeRunner: (ExerciseID) -> ExerciseRunner

    init(exerciseID: ExerciseID, profile: UserProfile, env: AppEnvironment) {
        storeHistory = profile.storeHistory
        testing = env.launch.isUITesting
        self.profile = profile.flags
        variant = profile.preferredVariant
        let variant = profile.preferredVariant, pace = profile.breathingPace
        let auto = AutoAdvancePolicy.isEnabled(userSetting: profile.autoAdvance && env.launch.autoAdvanceAllowed,
                                               voiceOverRunning: UIAccessibility.isVoiceOverRunning,
                                               switchControlRunning: UIAccessibility.isSwitchControlRunning)
        makeRunner = { id in
            ExerciseRunner(exercise: ExerciseCatalog.exercise(id), variant: variant, pace: pace,
                           timeScale: env.launch.timeScale, autoAdvance: auto, haptics: env.haptics,
                           voice: env.voice, sound: env.sound)
        }
        runner = makeRunner(exerciseID)
    }

    func finish() {
        runner.stop()
        phase = .feedback
    }

    func rate(_ rating: HelpRating, context: ModelContext) {
        let exercise = runner.exercise
        SessionRecorder.rateLibrary(exercise.id, rating, context: context, enabled: storeHistory)
        guard rating == .worse else { return }
        let stage: ExerciseStage = exercise.stage == .refocus ? .refocus : .regulate
        let input = RecommendationInput(stage: stage, profile: profile, intensity: 7, tag: nil, variant: variant,
                                        stats: ProfileStore.feedbackStats(context),
                                        favourites: ProfileStore.favourites(context),
                                        sessionExcluded: [exercise.id],
                                        breathingDeclinedThisSession: exercise.usesBreath)
        alternatives = Array(RecommendationEngine().rankedExercises(input).map(\.id).prefix(2))
        phase = .worse
    }

    func change(to id: ExerciseID) {
        runner.stop()
        runner = makeRunner(id)
        phase = .running
        runner.start()
    }
}

struct ExerciseSessionView: View {
    let model: ExerciseSessionModel
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showCrisis = false

    private var level: Double { model.phase == .running ? model.runner.exercise.stage.level : 0.3 }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                Button {
                    model.runner.stop()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(Color.lab.ink)
                        .frame(width: 48, height: 48)
                        .background(Color.veil, in: Circle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(L10n.tr("common.close"))
                .accessibilityIdentifier("library.exit")
                if model.phase == .running {
                    let paused = model.runner.isPaused
                    RoundIconButton(icon: paused ? "play-bold" : "pause-bold",
                                    label: L10n.tr(paused ? "stage.control.resume" : "stage.control.pause"),
                                    identifier: "library.pause") {
                        if paused { model.runner.resume() } else { model.runner.pause() }
                    }
                }
                Spacer()
                SOSButton(identifier: "library.inDanger", size: 52) {
                    model.runner.pause()
                    showCrisis = true
                }
            }
            .padding(.horizontal, Space.l)
            .padding(.vertical, Space.s)
            switch model.phase {
            case .running: running
            case .feedback: feedback
            case .worse: worse
            }
        }
        .background(Color.feeling(level).ignoresSafeArea())
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen().environment(env).modelContainer(env.container)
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

    private var running: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.m) {
                    Text(model.runner.exercise.name)
                        .type(.row)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("library.exercise")
                        .accessibilityValue(model.testing ? model.runner.exercise.id.rawValue : "")
                    ExercisePlayer(runner: model.runner, level: level)
                    ExerciseMainButton(runner: model.runner) { model.finish() }
                }
                .frame(maxWidth: 620, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Space.margin)
                .padding(.vertical, Space.s)
                .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var feedback: some View {
        StepLayout(title: L10n.tr("library.feedback.title")) {
            ThreadView(tangle: 0.3, ground: .feeling(level))
                .frame(minHeight: 160, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: {
            ForEach([HelpRating.helped, .neutral, .worse], id: \.self) { rating in
                AnswerRow(title: rating.title, identifier: "library.feedback.\(rating.rawValue)") {
                    model.rate(rating, context: context)
                    if rating != .worse { dismiss() }
                }
            }
            Button(L10n.tr("common.skip")) { dismiss() }
                .buttonStyle(TextButtonStyle())
                .accessibilityIdentifier("library.feedback.skip")
        }
    }

    private var worse: some View {
        StepLayout(title: L10n.tr("alternative.title")) {
            Text(L10n.tr("alternative.subtitle")).type(.body).fixedSize(horizontal: false, vertical: true)
        } actions: {
            ForEach(model.alternatives, id: \.self) { id in
                let exercise = ExerciseCatalog.exercise(id)
                AnswerRow(title: exercise.name, subtitle: exercise.purpose, identifier: "library.alt.\(id.rawValue)") {
                    model.change(to: id)
                }
            }
            Button(L10n.tr("common.stopForNow")) { dismiss() }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("library.stop")
        }
    }
}
