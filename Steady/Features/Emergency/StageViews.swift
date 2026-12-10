import SwiftUI

/// Stage heading: one instruction per screen, announced as a header.
struct StageHeading: View {
    let text: String
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: Spacing.s) {
            Text(text)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(Color.textSecondary)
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
            Text("Pause. You opened this. That's a first step.")
                .font(.title3)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            StageHeading(text: "Are you or anyone else in danger right now?")
            VStack(spacing: Spacing.m) {
                Button("Yes") { onAnswer(.yes) }
                    .buttonStyle(PrimaryButtonStyle(tint: .dangerBg, textColor: .dangerText))
                    .accessibilityIdentifier("danger.yes")
                Button("No") { onAnswer(.no) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("danger.no")
                Button("Not sure") { onAnswer(.notSure) }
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
            StageHeading(text: purpose == .initial ? "How strong is this right now?" : "Where are you now?")
            IntensityPicker(selection: $vm.selectedIntensity, idPrefix: "intensity",
                            previous: purpose == .recheck ? vm.state.latestIntensity : nil)

            if purpose == .initial {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text("What is closest? (optional)")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    FlowRows(items: EmotionTag.allCases, perRow: 3) { tag in
                        ChipButton(title: tag.title, isSelected: vm.selectedTag == tag,
                                   identifier: "tag.\(tag.rawValue)") {
                            vm.selectedTag = (vm.selectedTag == tag) ? nil : tag
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text("Did someone provoke this, or is it about a person? (optional)")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: Spacing.s) {
                        ChipButton(title: "Yes", isSelected: vm.state.provoked == true,
                                   identifier: "provoked.yes") {
                            vm.send(.setProvoked(vm.state.provoked == true ? nil : true))
                        }
                        ChipButton(title: "No", isSelected: vm.state.provoked == false,
                                   identifier: "provoked.no") {
                            vm.send(.setProvoked(vm.state.provoked == false ? nil : false))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text("How long?")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    HStack(spacing: Spacing.s) {
                        ForEach(DurationVariant.allCases, id: \.self) { variant in
                            ChipButton(title: variant.title, isSelected: vm.state.variant == variant,
                                       identifier: "duration.\(variant.rawValue)") {
                                vm.send(.setVariant(variant))
                            }
                        }
                    }
                    Text(vm.state.variant.subtitle)
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button(vm.selectedIntensity == nil ? "Continue without a number" : "Continue") {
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
                .font(.system(size: 56))
                .foregroundStyle(Color.calmPrimary)
                .accessibilityHidden(true)
            StageHeading(text: "Stop. Step back.", subtitle: "Don't act yet. Take one slow breath out.")
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Stop. Don't react yet.")
                Text("Take a step back.")
                Text("Notice what is around you.")
                Text("Then choose with care.")
            }
            .font(.title3)
            .foregroundStyle(Color.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            if showDistance {
                DistanceCard(onStepAway: onDistance)
            }

            Button("Next", action: onNext)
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
            Text("Get some distance")
                .font(.headline)
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("If you can, leave the room or step away for a few minutes. Take your phone. Breathe out slowly as you go.")
                .font(.body)
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(ChooseCopy.breakCaveat)
                .font(.callout)
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("I'm stepping away", action: onStepAway)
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
            StageHeading(text: "That was a first step.",
                         subtitle: "Calming often takes a few minutes. Want to keep going?")
            Button("Keep going (about 5 min)", action: onKeepGoing)
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("keepGoing.yes")
            Button("Not now", action: onNotNow)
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
            Text(isRegulate ? "Calm the body first" : "Getting through the peak")
                .font(.headline)
                .foregroundStyle(Color.textSecondary)

            if isRegulate {
                // Expectation-setting (addendum D1) [CR copy].
                Text(EmergencyCopy.expectation)
                    .font(.footnote)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("regulate.expectation")
            }

            if vm.state.showBreatheNormally {
                Text("Breathe normally. You're okay to stop.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(Spacing.m)
                    .frame(maxWidth: .infinity)
                    .background(Color.calmSoft, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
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
                    Button("I don't want to focus on breathing") { vm.send(.declinedBreathing) }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("regulate.notBreathing")
                }
                if isRegulate {
                    Button("I feel dizzy, tingly or have chest pain") { vm.send(.physicalSymptom) }
                        .buttonStyle(SecondaryButtonStyle())
                        .accessibilityIdentifier("regulate.dizzy")
                }
                Button("This is making it worse") { vm.send(.madeWorse) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("\(prefix).madeWorse")

                let options = vm.switchOptions
                if !options.isEmpty {
                    Button(showAlternatives ? "Hide other options" : "Try something else") {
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
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ex.name).font(.body.weight(.semibold))
                                    Text(ex.purpose).font(.footnote)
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

    static let words = ["Angry", "Hurt", "Ashamed", "Scared", "Overwhelmed", "Numb", "Sad", "Frustrated", "Not sure"]
    static let urges = ["Shout", "Leave", "Hide", "Send a message", "Something else", "No urge"]
    static let needs = ["Space", "Rest", "Support", "To be heard", "To feel safe", "Not sure"]
    static let reframes = [
        "This feels big because it matters to me.",
        "This feeling will change, even if it doesn't feel that way.",
        "Someone else might see this differently.",
        "Two things can be true at once."
    ]

    private var lastPage: Int { mode == .labelAndReframe ? 4 : 3 }

    var body: some View {
        VStack(spacing: Spacing.l) {
            switch page {
            case 0:
                StageHeading(text: "Which word fits best right now?")
                FlowRows(items: Self.words, perRow: 2) { word in
                    ChipButton(title: word, isSelected: label == word,
                               identifier: "understand.label.\(Self.identifier(word))") {
                        label = word
                        page = 1
                    }
                }
            case 1:
                StageHeading(text: label.map { "\($0) is allowed here." } ?? "Whatever you feel is allowed here.",
                             subtitle: "Feelings like this are hard to carry. You're getting through it.")
                Text("What does the urge want you to do?")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                FlowRows(items: Self.urges, perRow: 2) { item in
                    ChipButton(title: item, isSelected: urge == item,
                               identifier: "understand.urge.\(Self.identifier(item))") {
                        urge = item
                    }
                }
                nextButton
            case 2:
                StageHeading(text: "What do you need right now?")
                FlowRows(items: Self.needs, perRow: 2) { item in
                    ChipButton(title: item, isSelected: need == item,
                               identifier: "understand.need.\(Self.identifier(item))") {
                        need = item
                    }
                }
                nextButton
            case 3 where mode == .labelAndReframe:
                StageHeading(text: "Facts or story?",
                             subtitle: "Facts are what a camera would see. The story is what your mind adds. A few words is enough. No need to go over details. Both are optional.")
                TextField("A few words: what a camera would see", text: $facts, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...3)
                    .accessibilityIdentifier("understand.facts")
                TextField("What my mind is telling me", text: $story, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...3)
                    .accessibilityIdentifier("understand.story")
                Text("Pick the line that feels most true. Or skip.")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                ForEach(Array(Self.reframes.enumerated()), id: \.offset) { index, line in
                    Button {
                        reframe = index
                    } label: {
                        Text(line)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .stroke(reframe == index ? Color.calmPrimary : Color.clear, lineWidth: 2)
                    )
                    .accessibilityAddTraits(reframe == index ? .isSelected : [])
                    .accessibilityIdentifier("understand.reframe.\(index)")
                }
                nextButton
            default:
                StageHeading(text: "Thanks. Let's choose your next step.")
                Button("Continue") { onDone(label) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("understand.done")
            }
        }
    }

    private var nextButton: some View {
        Button("Next") { page = min(page + 1, lastPage) }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("understand.next")
    }

    static func identifier(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: " ", with: "")
    }
}

// MARK: - Choose

struct ChooseView: View {
    let vm: EmergencyViewModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: Spacing.m) {
            StageHeading(text: "What is one safe next step?")

            if vm.state.suggestSafetyPlan {
                Button {
                    vm.send(.openCrisis)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your safety plan and people you trust")
                            .font(.headline)
                        Text("Still feeling it strongly? That's okay. Support is here.")
                            .font(.footnote)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("choose.safetyPlanCard")
            }

            ForEach(Array(vm.orderedPlans.enumerated()), id: \.element.id) { index, plan in
                Card {
                    Text("Your plan")
                        .font(.footnote)
                        .foregroundStyle(Color.textSecondary)
                    Text(plan.text)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.textPrimary)
                    Button("Do my plan") { vm.send(.chose(.ifThenPlan(plan.id))) }
                        .buttonStyle(PrimaryButtonStyle())
                        .accessibilityIdentifier("choose.plan.\(index)")
                }
            }

            Card {
                Text("Take a break")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                Text("You can say: \"\(ChooseCopy.breakScript)\"")
                    .font(.body)
                    .foregroundStyle(Color.textPrimary)
                Text(ChooseCopy.breakCaveat)
                    .font(.callout)
                    .foregroundStyle(Color.textSecondary)
                    .accessibilityIdentifier("choose.timeOutCaveat")
                Button("I'll take a break") { vm.send(.chose(.timeOut)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.timeOut")
            }

            Card {
                Text("Pause before replying")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                Text("You don't have to answer right now. If you write something, don't send it yet.")
                    .font(.body)
                    .foregroundStyle(Color.textPrimary)
                Text("Calm message examples")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.textSecondary)
                ForEach(ChooseCopy.calmMessages, id: \.self) { message in
                    Text("\u{201C}\(message)\u{201D}")
                        .font(.callout)
                        .foregroundStyle(Color.textPrimary)
                        .textSelection(.enabled)
                }
                Button("I'll wait before replying") { vm.send(.chose(.pauseBeforeReplying)) }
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
                    VStack(spacing: 2) {
                        Text("Text \(contact.name)")
                        Text("Messages opens. You press Send.")
                            .font(.footnote)
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityLabel("Text \(contact.name)")
                .accessibilityIdentifier("choose.textSupport")
            }

            Button("Stop, step back, then choose") { vm.send(.chose(.stopSkill)) }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("choose.stop")

            if ChoiceOption.prosCons.isAllowed(atIntensity: vm.effectiveIntensity, config: vm.flow.config) {
                Button("Two-sided pros and cons") { vm.send(.chose(.prosCons)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.prosCons")
                Button("Do the opposite of the urge, if it's safe and kind to you") { vm.send(.chose(.oppositeAction)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("choose.opposite")
            }

            Button("I'm OK for now") { vm.send(.chose(.okForNow)) }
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
            StageHeading(text: "Did this help?", subtitle: "Optional. Your answer only changes what this app suggests to you.")
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Where are you now? (optional)")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                IntensityPicker(selection: $vm.finalIntensity, idPrefix: "feedback.intensity",
                                previous: vm.state.initialIntensity)
            }
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Did you avoid doing the thing you felt the urge to do? (optional)")
                    .font(.headline)
                    .foregroundStyle(Color.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Spacing.s) {
                    ForEach(UrgeOutcome.allCases, id: \.self) { outcome in
                        ChipButton(title: outcome.title, isSelected: vm.state.urgeOutcome == outcome,
                                   identifier: "feedback.urge.\(outcome.rawValue)") {
                            vm.send(.setUrgeOutcome(vm.state.urgeOutcome == outcome ? nil : outcome))
                        }
                    }
                    ChipButton(title: "Skip", isSelected: false, identifier: "feedback.urge.skip") {
                        vm.send(.setUrgeOutcome(nil))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: Spacing.m) {
                Button("Helped") { vm.send(.rateSession(.helped, finalIntensity: vm.finalIntensity)) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("feedback.helped")
                Button("No change") { vm.send(.rateSession(.neutral, finalIntensity: vm.finalIntensity)) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("feedback.neutral")
                Button("Made it worse") { vm.send(.rateSession(.worse, finalIntensity: vm.finalIntensity)) }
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
            StageHeading(text: "Thanks for telling me. That didn't work for you.",
                         subtitle: "Let's try something different.")
            if vm.state.suggestSafetyPlan {
                Button("Your safety plan and people you trust") { vm.send(.openCrisis) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("alternative.safetyPlan")
            }
            ForEach(Array(vm.state.alternatives.enumerated()), id: \.element) { index, id in
                let ex = ExerciseCatalog.exercise(id)
                Button {
                    vm.send(.switchExercise(id))
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ex.name).font(.body.weight(.semibold))
                        Text(ex.purpose).font(.footnote)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("alternative.option.\(index)")
                .accessibilityValue(id.rawValue)
            }
            Button("Stop for now") { vm.send(.stopForNow) }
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
                .font(.system(size: 52))
                .foregroundStyle(Color.calmPrimary)
                .accessibilityHidden(true)
            StageHeading(text: "You made it through this. That took effort.",
                         subtitle: "Support is always one tap away.")
            InDangerButton(identifier: "done.inDanger") { showCrisis = true }
            Button("Back to Home") { vm.closeAfterDone() }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("done.home")
            if vm.settings.storeHistory && vm.settings.journalPrompt && !noteSaved {
                Button("Save a note") { showJournal = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("done.saveNote")
            }
            if noteSaved {
                Text("Note saved on this device.")
                    .font(.callout)
                    .foregroundStyle(Color.textSecondary)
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
    static let expectation = "In the heat of the moment, calming can feel weaker. That's normal. Keep going, or get some distance."
}
