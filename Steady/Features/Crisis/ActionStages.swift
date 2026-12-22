import SwiftUI

// MARK: - Stop

/// STOP: the four lines light up one after another while the thread goes still.
struct StopStage: View {
    let vm: EmergencyViewModel
    @State private var lit = 0
    @State private var showDistance = false
    @Environment(\.isStill) private var isStill

    var body: some View {
        StepLayout(title: L10n.tr("interrupt.line.0")) {
            VStack(alignment: .leading, spacing: Space.m) {
                ForEach(1..<4, id: \.self) { index in
                    Text(L10n.tr("interrupt.line.\(index)"))
                        .type(.instruction)
                        .opacity(isStill || !vm.settings.autoAdvance || lit >= index ? 1 : 0.25)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            ThreadView(tangle: vm.level * 0.92, ground: .feeling(vm.level))
                .frame(minHeight: 160, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: {
            Button(L10n.tr("common.next")) { vm.send(.finished) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("interrupt.next")
            if vm.showsDistanceOption { DistanceButton(isOpen: $showDistance) }
        }
        .task {
            for step in 1..<4 {
                try? await Task.sleep(for: .seconds(1.8 / vm.settings.timeScale))
                if Task.isCancelled { return }
                withAnimation(isStill ? nil : .easeOut(duration: 0.6)) { lit = step }
            }
        }
        .sheet(isPresented: $showDistance) { DistanceSheet(vm: vm) }
        .onChange(of: showDistance) { _, open in if open { vm.holdStop() } }
    }
}

/// "Get some distance": offered when someone provoked this and the feeling is strong [CR].
private struct DistanceButton: View {
    @Binding var isOpen: Bool

    var body: some View {
        Button(L10n.tr("distance.title")) { isOpen = true }
            .buttonStyle(QuietButtonStyle(wide: true))
            .accessibilityIdentifier("distance.open")
    }
}

private struct DistanceSheet: View {
    let vm: EmergencyViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetPage(title: L10n.tr("distance.title")) {
            Text(L10n.tr("distance.text")).type(.body)
            Note(ChooseCopy.breakCaveat)
        } actions: {
            Button(L10n.tr("distance.stepAway")) {
                dismiss()
                vm.send(.getDistance)
            }
            .buttonStyle(MainButtonStyle())
            .accessibilityIdentifier("distance.stepAway")
        }
    }
}

/// Half-height sheet with a title, some text and one action.
struct SheetPage<Content: View, Actions: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                HStack(alignment: .top, spacing: Space.m) {
                    Text(title)
                        .type(.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(Color.lab.ink)
                            .frame(width: 44, height: 44)
                            .background(Color.lab.mist, in: Circle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel(L10n.tr("common.close"))
                    .accessibilityIdentifier("sheet.close")
                }
                content.fixedSize(horizontal: false, vertical: true)
                VStack(spacing: Space.m) { actions }
            }
            .padding(Space.margin)
            .padding(.top, Space.s)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.lab.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Regulate / refocus

struct ExerciseStageView: View {
    let vm: EmergencyViewModel
    @State private var showChange = false
    @State private var showDistance = false

    private var isRegulate: Bool { vm.stage == .regulate }
    private var prefix: String { isRegulate ? "regulate" : "refocus" }

    var body: some View {
        if let runner = vm.runner {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.m) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(runner.exercise.name)
                                .type(.row)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("\(prefix).exercise")
                                .accessibilityValue(vm.settings.testing ? runner.exercise.id.rawValue : "")
                            if vm.state.showBreatheNormally {
                                Text(L10n.tr("regulate.breatheNormally"))
                                    .type(.heading)
                                    .accessibilityIdentifier("regulate.breatheNormallyNotice")
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        ExercisePlayer(runner: runner, level: vm.level)
                        if isRegulate {
                            // Expectation-setting (addendum D1) [CR copy].
                            Text(L10n.tr("regulate.expectation"))
                                .type(.small)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("regulate.expectation")
                        }
                        Spacer(minLength: 0)
                        VStack(spacing: Space.m) {
                            ExerciseMainButton(runner: runner) { vm.send(.finished) }
                            helpers
                            if isRegulate, vm.showsDistanceOption { DistanceButton(isOpen: $showDistance) }
                        }
                    }
                    .frame(maxWidth: 620, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Space.margin)
                    .padding(.vertical, Space.s)
                    .frame(minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .sheet(isPresented: $showChange) { ChangeSheet(vm: vm, prefix: prefix, usesBreath: runner.exercise.usesBreath) }
            .sheet(isPresented: $showDistance) { DistanceSheet(vm: vm) }
            // The exercise waits while a sheet is being read.
            .onChange(of: showChange || showDistance) { _, open in
                if open { runner.pause() } else if !vm.state.isPaused { runner.resume() }
            }
        }
    }

    /// Two quiet ways out that need no reading: it feels worse, or I want something else.
    private var helpers: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s) { helperButtons }
            VStack(spacing: Space.s) { helperButtons }
        }
    }

    @ViewBuilder
    private var helperButtons: some View {
        Button(L10n.tr("exercise.worse.short")) { vm.send(.madeWorse) }
            .buttonStyle(QuietButtonStyle(wide: true))
            .accessibilityLabel(L10n.tr("exercise.makingWorse"))
            .accessibilityIdentifier("\(prefix).madeWorse")
        if isRegulate, vm.runner?.exercise.usesBreath == true {
            Button(L10n.tr("regulate.dizzy.short")) { vm.send(.physicalSymptom) }
                .buttonStyle(QuietButtonStyle(wide: true))
                .accessibilityLabel(L10n.tr("regulate.dizzy"))
                .accessibilityIdentifier("regulate.dizzy")
        }
        Button(L10n.tr("exercise.change")) { showChange = true }
            .buttonStyle(QuietButtonStyle(wide: true))
            .accessibilityIdentifier("\(prefix).change")
    }
}

/// Everything that changes the exercise, in one sheet: symptoms, no breathing, another exercise, skip.
private struct ChangeSheet: View {
    let vm: EmergencyViewModel
    let prefix: String
    let usesBreath: Bool
    @Environment(\.dismiss) private var dismiss

    private func act(_ event: EmergencyEvent) {
        dismiss()
        vm.send(event)
    }

    var body: some View {
        SheetPage(title: L10n.tr("exercise.trySomethingElse")) {
            VStack(spacing: Space.s) {
                if prefix == "regulate", usesBreath {
                    AnswerRow(title: L10n.tr("regulate.notBreathing"), fill: .lab.card,
                              identifier: "regulate.notBreathing") { act(.declinedBreathing) }
                }
                ForEach(vm.switchOptions, id: \.self) { id in
                    let exercise = ExerciseCatalog.exercise(id)
                    AnswerRow(title: exercise.name, subtitle: exercise.purpose, fill: .lab.card,
                              identifier: "\(prefix).alt.\(id.rawValue)") { act(.switchExercise(id)) }
                }
                if prefix == "regulate" {
                    AnswerRow(title: L10n.tr("regulate.dizzy"), fill: .lab.card,
                              identifier: "regulate.dizzy.full") { act(.physicalSymptom) }
                }
            }
        } actions: {
            Button(L10n.tr("stage.skipStep")) { act(.skip) }
                .buttonStyle(TextButtonStyle())
                .accessibilityIdentifier("stage.skip")
        }
    }
}

// MARK: - Choose

struct ChooseStage: View {
    let vm: EmergencyViewModel
    @State private var detail: Detail?
    @Environment(\.openURL) private var openURL

    private enum Detail: Identifiable {
        case plan(PlanSnapshot, Int), takeBreak, pause
        var id: String {
            switch self {
            case .plan(let plan, _): return plan.id.uuidString
            case .takeBreak: return "break"
            case .pause: return "pause"
            }
        }
    }

    private var allowsThinking: Bool {
        ChoiceOption.prosCons.isAllowed(atIntensity: vm.effectiveIntensity, config: vm.flow.config)
    }

    var body: some View {
        StepLayout(title: L10n.tr("choose.title")) {
            VStack(spacing: Space.s) {
                if vm.state.suggestSafetyPlan {
                    AnswerRow(title: L10n.tr("choose.safetyPlan"), subtitle: L10n.tr("choose.safetyPlan.subtitle"),
                              fill: .lab.card, identifier: "choose.safetyPlanCard") { vm.send(.openCrisis) }
                }
                ForEach(Array(vm.orderedPlans.enumerated()), id: \.element.id) { index, plan in
                    AnswerRow(title: plan.text, subtitle: L10n.tr("choose.yourPlan"),
                              identifier: "choose.plan.\(index)") { detail = .plan(plan, index) }
                }
                AnswerRow(title: L10n.tr("choose.break.title"), identifier: "choose.break") { detail = .takeBreak }
                AnswerRow(title: L10n.tr("choose.pause.title"), identifier: "choose.pause") { detail = .pause }
                if let contact = vm.textableContact {
                    AnswerRow(title: L10n.f("choose.textContact", contact.name),
                              subtitle: L10n.tr("choose.textContact.note"), identifier: "choose.textSupport") {
                        if let url = DialURL.sms(contact.phone, body: ChooseCopy.supportText) { openURL(url) }
                        vm.send(.chose(.textSupport))
                    }
                }
                AnswerRow(title: L10n.tr("choose.stop"), identifier: "choose.stop") { vm.send(.chose(.stopSkill)) }
                if allowsThinking {
                    AnswerRow(title: L10n.tr("choose.prosCons"), identifier: "choose.prosCons") {
                        vm.send(.chose(.prosCons))
                    }
                    AnswerRow(title: L10n.tr("choose.opposite"), identifier: "choose.opposite") {
                        vm.send(.chose(.oppositeAction))
                    }
                }
            }
        } actions: {
            Button(L10n.tr("choose.okForNow")) { vm.send(.chose(.okForNow)) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("choose.okForNow")
        }
        .sheet(item: $detail) { sheet($0) }
    }

    private func choose(_ option: ChoiceOption) {
        detail = nil
        vm.send(.chose(option))
    }

    @ViewBuilder
    private func sheet(_ item: Detail) -> some View {
        switch item {
        case .plan(let plan, _):
            SheetPage(title: L10n.tr("choose.yourPlan")) {
                Text(plan.text).type(.instruction)
            } actions: {
                Button(L10n.tr("choose.doPlan")) { choose(.ifThenPlan(plan.id)) }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("choose.doPlan")
            }
        case .takeBreak:
            SheetPage(title: L10n.tr("choose.break.title")) {
                Text(L10n.f("choose.break.youCanSay", ChooseCopy.breakScript)).type(.instruction)
                Text(ChooseCopy.breakCaveat)
                    .type(.small, .lab.inkSoft)
                    .accessibilityIdentifier("choose.timeOutCaveat")
            } actions: {
                Button(L10n.tr("choose.break.button")) { choose(.timeOut) }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("choose.timeOut")
            }
        case .pause:
            SheetPage(title: L10n.tr("choose.pause.title")) {
                Text(L10n.tr("choose.pause.text")).type(.body)
                Text(L10n.tr("choose.calmExamples")).type(.row)
                ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                    Text(L10n.f("common.quoted", message)).type(.body).textSelection(.enabled)
                }
            } actions: {
                Button(L10n.tr("choose.pause.button")) { choose(.pauseBeforeReplying) }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("choose.pauseReply")
            }
        }
    }
}

// MARK: - Feedback

/// Up to three one-tap questions. The number is only asked when it was not given a moment ago.
struct FeedbackStage: View {
    let vm: EmergencyViewModel

    private enum Question { case level, urge, helped }
    private var questions: [Question] { vm.asksFinalLevel ? [.level, .urge, .helped] : [.urge, .helped] }

    var body: some View {
        switch questions[min(vm.page, questions.count - 1)] {
        case .level:
            LevelPage(title: L10n.tr("intensity.question.recheck"),
                      level: vm.level, selection: Bindable(vm).finalIntensity, idPrefix: "feedback.intensity",
                      previous: vm.state.latestIntensity, onTick: vm.tick) {
                EmptyView()
            } onNext: { vm.nextPage() }
        case .urge:
            page(title: L10n.tr("feedback.urgeQuestion")) {
                ForEach(UrgeOutcome.allCases, id: \.self) { outcome in
                    AnswerRow(title: outcome.title, selected: vm.state.urgeOutcome == outcome,
                              identifier: "feedback.urge.\(outcome.rawValue)") {
                        vm.send(.setUrgeOutcome(outcome))
                        vm.nextPage()
                    }
                }
                Button(L10n.tr("common.skip")) {
                    vm.send(.setUrgeOutcome(nil))
                    vm.nextPage()
                }
                .buttonStyle(TextButtonStyle())
                .accessibilityIdentifier("feedback.urge.skip")
            }
        case .helped:
            page(title: L10n.tr("feedback.title")) {
                ForEach([HelpRating.helped, .neutral, .worse], id: \.self) { rating in
                    AnswerRow(title: rating.title, identifier: "feedback.\(rating.rawValue)") {
                        vm.send(.rateSession(rating, finalIntensity: vm.finalIntensity))
                    }
                }
                Button(L10n.tr("common.skip")) { vm.send(.skip) }
                    .buttonStyle(TextButtonStyle())
                    .accessibilityIdentifier("stage.skip")
            }
        }
    }

    private func page<Answers: View>(title: String, @ViewBuilder answers: () -> Answers) -> some View {
        let rows = answers()
        return StepLayout(title: title) {
            ThreadView(tangle: vm.level * 0.92, ground: .feeling(vm.level))
                .frame(minHeight: 140, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: { rows }
    }
}

// MARK: - Something else after "it felt worse"

struct AlternativeStage: View {
    let vm: EmergencyViewModel

    var body: some View {
        StepLayout(title: L10n.tr("alternative.title")) {
            Text(L10n.tr("alternative.subtitle")).type(.body)
        } actions: {
            if vm.state.suggestSafetyPlan {
                AnswerRow(title: L10n.tr("choose.safetyPlan"), fill: .lab.card,
                          identifier: "alternative.safetyPlan") { vm.send(.openCrisis) }
            }
            ForEach(Array(vm.state.alternatives.enumerated()), id: \.element) { index, id in
                let exercise = ExerciseCatalog.exercise(id)
                AnswerRow(title: exercise.name, subtitle: exercise.purpose,
                          identifier: "alternative.option.\(index)", value: id.rawValue) {
                    vm.send(.switchExercise(id))
                }
            }
            Button(L10n.tr("common.stopForNow")) { vm.send(.stopForNow) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("alternative.stop")
        }
    }
}

// MARK: - Done

/// The knot from the start lets go to where the feeling is now.
struct DoneStage: View {
    let vm: EmergencyViewModel
    @State private var tangle: Double?
    @State private var showJournal = false
    @State private var noteSaved = false
    @Environment(\.isStill) private var isStill

    private var before: Int? { vm.state.initialIntensity }
    private var after: Int? { vm.state.latestIntensity }

    var body: some View {
        StepLayout(title: L10n.tr("done.title")) {
            ThreadView(tangle: tangle ?? Double(before ?? after ?? 6) / 10 * 0.92, ground: .feeling(vm.level))
                .frame(minHeight: 200, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
            if let before, let after, before != after {
                Text("\(before) → \(after)")
                    .type(.giant)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityLabel(L10n.f("journal.intensityChange", "\(before)", "\(after)"))
                    .accessibilityIdentifier("done.change")
            }
        } actions: {
            Button(L10n.tr("done.home")) { vm.closeAfterDone() }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("done.home")
            if noteSaved {
                Text(L10n.tr("done.noteSaved")).type(.small).accessibilityIdentifier("done.noteSaved")
            } else if vm.settings.storeHistory && vm.settings.journalPrompt {
                Button(L10n.tr("done.saveNote")) { showJournal = true }
                    .buttonStyle(QuietButtonStyle(wide: true))
                    .accessibilityIdentifier("done.saveNote")
            }
        }
        .task {
            let target = Double(after ?? before ?? 6) / 10 * 0.92
            guard !isStill else { tangle = target; return }
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.easeInOut(duration: 1.8)) { tangle = target }
        }
        .sheet(isPresented: $showJournal) {
            JournalEntryEditor(entry: nil, sessionID: vm.sessionID, presetIntensity: vm.state.initialIntensity,
                               presetAfter: vm.state.latestIntensity) { noteSaved = true }
        }
    }
}
