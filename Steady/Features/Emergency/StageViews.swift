import SwiftUI

/// Stage heading: one instruction per screen, announced as a header.
struct StageHeading: View {
    let text: String
    var subtitle: String? = nil
    /// Identifier on the heading text itself (not the container, so it is not copied onto children).
    var identifier: String? = nil

    var body: some View {
        VStack(spacing: Spacing.s) {
            Text(text)
                .textRole(.stepInstruction)
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 560)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(identifier ?? "")
            if let subtitle {
                Text(subtitle)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Danger check

struct DangerCheckView: View {
    let onAnswer: (DangerAnswer) -> Void

    var body: some View {
        VStack(spacing: Spacing.l) {
            Text(L10n.tr("danger.intro"))
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            StageHeading(text: L10n.tr("danger.question"), identifier: "danger.question")
            VStack(spacing: Spacing.m) {
                Button(L10n.tr("danger.yes")) { onAnswer(.yes) }
                    .buttonStyle(PrimaryButtonStyle(tint: Color.steady.danger, textColor: Color.steady.onDanger))
                    .accessibilityIdentifier("danger.yes")
                Button(L10n.tr("danger.no")) { onAnswer(.no) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("danger.no")
                Button(L10n.tr("danger.notSure")) { onAnswer(.notSure) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("danger.notSure")
            }
        }
    }
}

// MARK: - Intensity

struct IntensityStageView: View {
    @Bindable var vm: EmergencyViewModel
    let purpose: IntensityPurpose

    var body: some View {
        VStack(spacing: Spacing.l) {
            StageHeading(text: purpose == .initial ? L10n.tr("intensity.question.initial") : L10n.tr("intensity.question.recheck"))
            IntensityPicker(selection: $vm.selectedIntensity, idPrefix: "intensity",
                            previous: purpose == .recheck ? vm.state.latestIntensity : nil)

            if purpose == .initial {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(L10n.tr("intensity.tagQuestion"))
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                    FlowRows(items: EmotionTag.allCases, perRow: 3) { tag in
                        ChipButton(title: tag.title, isSelected: vm.selectedTag == tag,
                                   identifier: "tag.\(tag.rawValue)") {
                            vm.selectedTag = (vm.selectedTag == tag) ? nil : tag
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(L10n.tr("intensity.provokedQuestion"))
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    AdaptiveRow {
                        ChipButton(title: L10n.tr("common.yes"), isSelected: vm.state.provoked == true,
                                   identifier: "provoked.yes") {
                            vm.send(.setProvoked(vm.state.provoked == true ? nil : true))
                        }
                        ChipButton(title: L10n.tr("common.no"), isSelected: vm.state.provoked == false,
                                   identifier: "provoked.no") {
                            vm.send(.setProvoked(vm.state.provoked == false ? nil : false))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(L10n.tr("intensity.howLong"))
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                    AdaptiveRow {
                        ForEach(DurationVariant.allCases, id: \.self) { variant in
                            ChipButton(title: variant.title, isSelected: vm.state.variant == variant,
                                       identifier: "duration.\(variant.rawValue)") {
                                vm.send(.setVariant(variant))
                            }
                        }
                    }
                    Text(vm.state.variant.subtitle)
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button(vm.selectedIntensity == nil ? L10n.tr("intensity.continueWithout") : L10n.tr("common.continue")) {
                vm.send(.rated(vm.selectedIntensity, tag: vm.selectedTag))
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("intensity.continue")
        }
    }
}

// MARK: - Interrupt

struct InterruptView: View {
    var showDistance = false
    var onDistance: () -> Void = {}
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: Spacing.l) {
            Image(systemName: "hand.raised.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.steady.accentStrong)
                .accessibilityHidden(true)
            StageHeading(text: L10n.tr("interrupt.title"), subtitle: L10n.tr("interrupt.subtitle"))
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text(L10n.tr("interrupt.line.0"))
                Text(L10n.tr("interrupt.line.1"))
                Text(L10n.tr("interrupt.line.2"))
                Text(L10n.tr("interrupt.line.3"))
            }
            .textRole(.body)
            .foregroundStyle(Color.steady.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            if showDistance {
                DistanceCard(onStepAway: onDistance)
            }

            Button(L10n.tr("common.next"), action: onNext)
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("interrupt.next")
        }
    }
}

// MARK: - Get some distance

/// Offered next to breathing when someone provoked this and intensity is high [CR].
struct DistanceCard: View {
    let onStepAway: () -> Void

    var body: some View {
        Card {
            Text(L10n.tr("distance.title"))
                .textRole(.cardTitle)
                .foregroundStyle(Color.steady.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("distance.text"))
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(ChooseCopy.breakCaveat)
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(L10n.tr("distance.stepAway"), action: onStepAway)
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("distance.stepAway")
        }
        // .contain first, so the card's identifier is not copied onto the button.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("distance.card")
    }
}

// MARK: - Keep going after Quick

struct KeepGoingView: View {
    let onKeepGoing: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        VStack(spacing: Spacing.l) {
            StageHeading(text: L10n.tr("keepGoing.title"),
                         subtitle: L10n.tr("keepGoing.subtitle"))
            Button(L10n.tr("keepGoing.yes"), action: onKeepGoing)
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("keepGoing.yes")
            Button(L10n.tr("common.notNow"), action: onNotNow)
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("keepGoing.no")
        }
    }
}

// MARK: - Regulate / Refocus

struct ExerciseStageView: View {
    let vm: EmergencyViewModel
    @State private var showAlternatives = false

    private var isRegulate: Bool { vm.stage == .regulate }
    private var prefix: String { isRegulate ? "regulate" : "refocus" }

    var body: some View {
        VStack(spacing: Spacing.l) {
            Text(isRegulate ? L10n.tr("regulate.header") : L10n.tr("refocus.header"))
                .textRole(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Color.steady.textSecondary)

            if isRegulate {
                // Expectation-setting (addendum D1) [CR copy].
                Text(EmergencyCopy.expectation)
                    .textRole(.metadata)
                    .foregroundStyle(Color.steady.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("regulate.expectation")
            }

            if vm.state.showBreatheNormally {
                Text(L10n.tr("regulate.breatheNormally"))
                    .textRole(.sectionTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(Spacing.m)
                    .frame(maxWidth: .infinity)
                    .background(Color.steady.accentSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .accessibilityIdentifier("regulate.breatheNormallyNotice")
            }

            if let runner = vm.runner {
                ExercisePlayerView(runner: runner, titleIdentifier: "\(prefix).exercise",
                                   testing: vm.settings.testing) {
                    vm.send(.finished)
                }
            }

            if isRegulate && vm.showsDistanceOption {
                DistanceCard { vm.send(.getDistance) }
            }

            VStack(spacing: Spacing.s) {
                if isRegulate, let runner = vm.runner, runner.exercise.usesBreath {
                    Button(L10n.tr("regulate.notBreathing")) { vm.send(.declinedBreathing) }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("regulate.notBreathing")
                }
                if isRegulate {
                    Button(L10n.tr("regulate.dizzy")) { vm.send(.physicalSymptom) }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("regulate.dizzy")
                }
                Button(L10n.tr("exercise.makingWorse")) { vm.send(.madeWorse) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("\(prefix).madeWorse")

                let options = vm.switchOptions
                if !options.isEmpty {
                    Button(showAlternatives ? L10n.tr("exercise.hideOptions") : L10n.tr("exercise.trySomethingElse")) {
                        showAlternatives.toggle()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("\(prefix).switch")

                    if showAlternatives {
                        ForEach(options, id: \.self) { id in
                            let ex = ExerciseCatalog.exercise(id)
                            Button {
                                showAlternatives = false
                                vm.send(.switchExercise(id))
                            } label: {
                                VStack(alignment: .leading, spacing: Spacing.xxs) {
                                    Text(ex.name).textRole(.bodyEmphasis)
                                    Text(ex.purpose).textRole(.metadata)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .accessibilityIdentifier("\(prefix).alt.\(id.rawValue)")
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Understand

struct UnderstandView: View {
    let mode: UnderstandMode
    let onDone: (String?) -> Void

    @State private var page = 0
    @State private var label: String?
    @State private var urge: String?
    @State private var need: String?
    @State private var facts = ""
    @State private var story = ""
    @State private var reframe: Int?

    // Stable keys: they form the accessibility identifiers and the String Catalog keys
    // ("understand.word.<key>"). The English word is what gets recorded.
    static let words = ["angry", "hurt", "ashamed", "scared", "overwhelmed", "numb", "sad", "frustrated", "notsure"]
    static let urges = ["shout", "leave", "hide", "sendamessage", "somethingelse", "nourge"]
    static let needs = ["space", "rest", "support", "tobeheard", "tofeelsafe", "notsure"]
    static var reframes: [String] { (0..<4).map { L10n.tr("understand.reframe.\($0)") } }

    static func word(_ key: String, _ lang: AppLanguage? = nil) -> String { L10n.tr("understand.word.\(key)", lang) }
    static func urge(_ key: String) -> String { L10n.tr("understand.urge.\(key)") }
    static func need(_ key: String) -> String { L10n.tr("understand.need.\(key)") }

    private var allowedHeading: String {
        guard let label, label != "notsure" else { return L10n.tr("understand.allowedAny") }
        return L10n.f("understand.allowed", Self.word(label))
    }

    private var lastPage: Int { mode == .labelAndReframe ? 4 : 3 }

    var body: some View {
        VStack(spacing: Spacing.l) {
            switch page {
            case 0:
                StageHeading(text: L10n.tr("understand.wordQuestion"))
                FlowRows(items: Self.words, perRow: 2) { word in
                    ChipButton(title: Self.word(word), isSelected: label == word,
                               identifier: "understand.label.\(word)") {
                        label = word
                        page = 1
                    }
                }
            case 1:
                StageHeading(text: allowedHeading,
                             subtitle: L10n.tr("understand.hardToCarry"))
                Text(L10n.tr("understand.urgeQuestion"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                FlowRows(items: Self.urges, perRow: 2) { item in
                    ChipButton(title: Self.urge(item), isSelected: urge == item,
                               identifier: "understand.urge.\(item)") {
                        urge = item
                    }
                }
                nextButton
            case 2:
                StageHeading(text: L10n.tr("understand.needQuestion"))
                FlowRows(items: Self.needs, perRow: 2) { item in
                    ChipButton(title: Self.need(item), isSelected: need == item,
                               identifier: "understand.need.\(item)") {
                        need = item
                    }
                }
                nextButton
            case 3 where mode == .labelAndReframe:
                StageHeading(text: L10n.tr("understand.factsTitle"),
                             subtitle: L10n.tr("understand.factsSubtitle"))
                TextField(L10n.tr("understand.factsPlaceholder"), text: $facts, axis: .vertical)
                    .steadyField()
                    .lineLimit(1...3)
                    .accessibilityIdentifier("understand.facts")
                TextField(L10n.tr("understand.storyPlaceholder"), text: $story, axis: .vertical)
                    .steadyField()
                    .lineLimit(1...3)
                    .accessibilityIdentifier("understand.story")
                Text(L10n.tr("understand.pickLine"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                ForEach(Array(Self.reframes.enumerated()), id: \.offset) { index, line in
                    Button {
                        reframe = index
                    } label: {
                        Text(line)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                            .stroke(reframe == index ? Color.steady.accentStrong : Color.clear, lineWidth: 2)
                    )
                    .accessibilityAddTraits(reframe == index ? .isSelected : [])
                    .accessibilityIdentifier("understand.reframe.\(index)")
                }
                nextButton
            default:
                StageHeading(text: L10n.tr("understand.thanks"))
                Button(L10n.tr("common.continue")) { onDone(label.map { Self.word($0, .en) }) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("understand.done")
            }
        }
    }

    private var nextButton: some View {
        Button(L10n.tr("common.next")) { page = min(page + 1, lastPage) }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("understand.next")
    }
}

// MARK: - Choose

struct ChooseView: View {
    let vm: EmergencyViewModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: Spacing.m) {
            StageHeading(text: L10n.tr("choose.title"))

            if vm.state.suggestSafetyPlan {
                Button {
                    vm.send(.openCrisis)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(L10n.tr("choose.safetyPlan"))
                            .textRole(.cardTitle)
                        Text(L10n.tr("choose.safetyPlan.subtitle"))
                            .textRole(.metadata)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("choose.safetyPlanCard")
            }

            ForEach(Array(vm.orderedPlans.enumerated()), id: \.element.id) { index, plan in
                Card {
                    Text(L10n.tr("choose.yourPlan"))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                    Text(plan.text)
                        .textRole(.bodyEmphasis)
                        .foregroundStyle(Color.steady.textPrimary)
                    Button(L10n.tr("choose.doPlan")) { vm.send(.chose(.ifThenPlan(plan.id))) }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("choose.plan.\(index)")
                }
            }

            Card {
                Text(L10n.tr("choose.break.title"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                Text(L10n.f("choose.break.youCanSay", ChooseCopy.breakScript))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                Text(ChooseCopy.breakCaveat)
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .accessibilityIdentifier("choose.timeOutCaveat")
                Button(L10n.tr("choose.break.button")) { vm.send(.chose(.timeOut)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.timeOut")
            }

            Card {
                Text(L10n.tr("choose.pause.title"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                Text(L10n.tr("choose.pause.text"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                Text(L10n.tr("choose.calmExamples"))
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                    Text(L10n.f("common.quoted", message))
                        .textRole(.secondary)
                        .foregroundStyle(Color.steady.textPrimary)
                        .textSelection(.enabled)
                }
                Button(L10n.tr("choose.pause.button")) { vm.send(.chose(.pauseBeforeReplying)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.pauseReply")
            }

            if let contact = vm.textableContact {
                Button {
                    if let url = DialURL.sms(contact.phone, body: ChooseCopy.supportText) {
                        openURL(url)
                    }
                    vm.send(.chose(.textSupport))
                } label: {
                    VStack(spacing: Spacing.xxs) {
                        Text(L10n.f("choose.textContact", contact.name))
                        Text(L10n.tr("choose.textContact.note"))
                            .textRole(.metadata)
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityLabel(L10n.f("choose.textContact", contact.name))
                .accessibilityIdentifier("choose.textSupport")
            }

            Button(L10n.tr("choose.stop")) { vm.send(.chose(.stopSkill)) }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("choose.stop")

            if ChoiceOption.prosCons.isAllowed(atIntensity: vm.effectiveIntensity, config: vm.flow.config) {
                Button(L10n.tr("choose.prosCons")) { vm.send(.chose(.prosCons)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.prosCons")
                Button(L10n.tr("choose.opposite")) { vm.send(.chose(.oppositeAction)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.opposite")
            }

            Button(L10n.tr("choose.okForNow")) { vm.send(.chose(.okForNow)) }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("choose.okForNow")
        }
    }
}

// MARK: - Feedback

struct FeedbackView: View {
    @Bindable var vm: EmergencyViewModel

    var body: some View {
        VStack(spacing: Spacing.l) {
            StageHeading(text: L10n.tr("feedback.title"), subtitle: L10n.tr("feedback.subtitle"))
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text(L10n.tr("feedback.whereNow"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                IntensityPicker(selection: $vm.finalIntensity, idPrefix: "feedback.intensity",
                                previous: vm.state.initialIntensity)
            }
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text(L10n.tr("feedback.urgeQuestion"))
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                AdaptiveRow {
                    ForEach(UrgeOutcome.allCases, id: \.self) { outcome in
                        ChipButton(title: outcome.title, isSelected: vm.state.urgeOutcome == outcome,
                                   identifier: "feedback.urge.\(outcome.rawValue)") {
                            vm.send(.setUrgeOutcome(vm.state.urgeOutcome == outcome ? nil : outcome))
                        }
                    }
                    ChipButton(title: L10n.tr("common.skip"), isSelected: false, identifier: "feedback.urge.skip") {
                        vm.send(.setUrgeOutcome(nil))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: Spacing.m) {
                Button(HelpRating.helped.title) { vm.send(.rateSession(.helped, finalIntensity: vm.finalIntensity)) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("feedback.helped")
                Button(HelpRating.neutral.title) { vm.send(.rateSession(.neutral, finalIntensity: vm.finalIntensity)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("feedback.neutral")
                Button(HelpRating.worse.title) { vm.send(.rateSession(.worse, finalIntensity: vm.finalIntensity)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("feedback.worse")
            }
        }
    }
}

// MARK: - Alternative after "Made it worse"

struct AlternativeView: View {
    let vm: EmergencyViewModel

    var body: some View {
        VStack(spacing: Spacing.l) {
            StageHeading(text: L10n.tr("alternative.title"),
                         subtitle: L10n.tr("alternative.subtitle"))
            if vm.state.suggestSafetyPlan {
                Button(L10n.tr("choose.safetyPlan")) { vm.send(.openCrisis) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("alternative.safetyPlan")
            }
            ForEach(Array(vm.state.alternatives.enumerated()), id: \.element) { index, id in
                let ex = ExerciseCatalog.exercise(id)
                Button {
                    vm.send(.switchExercise(id))
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(ex.name).textRole(.bodyEmphasis)
                        Text(ex.purpose).textRole(.metadata)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("alternative.option.\(index)")
                .accessibilityValue(id.rawValue)
            }
            Button(L10n.tr("common.stopForNow")) { vm.send(.stopForNow) }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("alternative.stop")
        }
    }
}

// MARK: - Done

struct DoneView: View {
    let vm: EmergencyViewModel
    @Environment(AppEnvironment.self) private var env
    @State private var showJournal = false
    @State private var noteSaved = false
    @State private var showCrisis = false

    var body: some View {
        VStack(spacing: Spacing.l) {
            Image(systemName: "checkmark.circle")
                .font(.largeTitle)
                .foregroundStyle(Color.steady.accentStrong)
                .accessibilityHidden(true)
            StageHeading(text: L10n.tr("done.title"),
                         subtitle: L10n.tr("done.subtitle"))
            InDangerButton(identifier: "done.inDanger") { showCrisis = true }
            Button(L10n.tr("done.home")) { vm.closeAfterDone() }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("done.home")
            if vm.settings.storeHistory && vm.settings.journalPrompt && !noteSaved {
                Button(L10n.tr("done.saveNote")) { showJournal = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("done.saveNote")
            }
            if noteSaved {
                Text(L10n.tr("done.noteSaved"))
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .accessibilityIdentifier("done.noteSaved")
            }
        }
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen()
                .environment(env)
                .modelContainer(env.container)
        }
        .sheet(isPresented: $showJournal) {
            NavigationStack {
                JournalEntryEditor(entry: nil, sessionID: vm.sessionID,
                                   presetIntensity: vm.state.latestIntensity) {
                    noteSaved = true
                }
            }
        }
    }
}

/// Short Emergency Mode copy. [CR] wording.
enum EmergencyCopy {
    /// Calming was weaker in provoked participants (addendum 2026-12-10, D1).
    static var expectation: String { L10n.tr("regulate.expectation") }
}

/// Horizontal row of chips that stacks vertically at accessibility text sizes.
struct AdaptiveRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ViewBuilder var content: Content

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
            : AnyLayout(HStackLayout(spacing: Spacing.s))
        layout { content }
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
