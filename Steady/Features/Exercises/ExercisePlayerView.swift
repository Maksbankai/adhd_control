import SwiftUI

/// Renders one running exercise. Used in Emergency Mode and in the library player.
struct ExercisePlayerView: View {
    let runner: ExerciseRunner
    var titleIdentifier = "exercise.title"
    var testing = false
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: Spacing.l) {
            Text(runner.exercise.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(titleIdentifier)
                .accessibilityValue(testing ? runner.exercise.id.rawValue : "")

            switch runner.exercise.player {
            case .breathing(let easy):
                BreathingPacerView(runner: runner, easy: easy, testing: testing)
            case .pulse:
                PulseCountingView(runner: runner)
            case .steps:
                StepsView(runner: runner)
            }

            Button {
                onDone()
            } label: {
                Text(runner.isComplete ? "Continue" : "I'm done")
            }
            .buttonStyle(PrimaryButtonStyle(tint: runner.isComplete ? .calmPrimary : .calmSoft,
                                            textColor: runner.isComplete ? .calmPrimaryText : .textPrimary))
            .accessibilityIdentifier("exercise.done")
        }
    }
}

struct BreathingPacerView: View {
    let runner: ExerciseRunner
    let easy: Bool
    let testing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if testing || reduceMotion {
            TimelineView(.periodic(from: Date(), by: 0.5)) { context in
                pacer(at: context.date, staticRing: true)
            }
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: runner.isPaused || runner.isComplete)) { context in
                pacer(at: context.date, staticRing: false)
            }
        }
    }

    @ViewBuilder
    private func pacer(at date: Date, staticRing: Bool) -> some View {
        let t = runner.elapsed(at: date)
        let position = runner.pattern.position(at: t)
        let fill = runner.isComplete ? 0 : runner.pattern.fill(at: t)
        let word = runner.isComplete ? "Well done" : (easy ? "Just breathe" : position.phase.instruction)
        VStack(spacing: Spacing.m) {
            ZStack {
                if staticRing {
                    Circle()
                        .stroke(Color.calmSoft, lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: CGFloat(fill))
                        .stroke(Color.calmPrimary, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                } else {
                    Circle()
                        .fill(Color.calmSoft)
                    Circle()
                        .fill(Color.calmPrimary.opacity(0.6))
                        .scaleEffect(CGFloat(0.6 + 0.4 * fill))
                }
            }
            .frame(width: 220, height: 220)

            Text(word)
                .font(.title.weight(.bold))
                .foregroundStyle(Color.textPrimary)
            Text(runner.supportLine(at: date))
                .font(.title3)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breathing guide")
        .accessibilityValue(runner.isComplete ? "Finished" : position.phase.shortWord)
        .accessibilityIdentifier("pacer")
    }
}

struct PulseCountingView: View {
    let runner: ExerciseRunner

    var body: some View {
        VStack(spacing: Spacing.m) {
            ZStack {
                Circle()
                    .fill(Color.calmSoft)
                    .frame(width: 180, height: 180)
                Text(runner.pulseCount == 0 ? "1" : "\(runner.pulseCount)")
                    .font(.system(size: 64, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color.textPrimary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Pulse count")
            .accessibilityValue("\(max(runner.pulseCount, 1))")
            .accessibilityIdentifier("pulse.count")

            Text(runner.isComplete ? "Good. Let's check in." : "Feel the pulses. Count each one. At 10, start again at 1.")
                .font(.title3)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct StepsView: View {
    let runner: ExerciseRunner

    var body: some View {
        VStack(spacing: Spacing.m) {
            Text("Step \(runner.stepIndex + 1) of \(runner.steps.count)")
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)

            Text(runner.currentStep.text)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("exercise.step")

            if let target = runner.currentStep.count, !runner.isComplete {
                Button {
                    runner.tap()
                } label: {
                    VStack(spacing: 2) {
                        Text("Found one")
                        Text("\(runner.tapCount) of \(target)")
                            .font(.subheadline)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("exercise.tap")
                .accessibilityValue("\(runner.tapCount) of \(target)")

                Button("Skip this one") {
                    runner.next()
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("exercise.next")
            } else if !runner.isComplete {
                Button(runner.isLastStep ? "Finish" : "Next") {
                    runner.next()
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("exercise.next")
            }
        }
    }
}
