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
                Text(runner.isComplete ? L10n.tr("common.continue") : L10n.tr("exercise.imDone"))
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
        let word = runner.isComplete ? L10n.tr("pacer.wellDone") : (easy ? L10n.tr("pacer.justBreathe") : position.phase.instruction)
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
        .accessibilityLabel(L10n.tr("pacer.label"))
        .accessibilityValue(runner.isComplete ? L10n.tr("pacer.finished") : position.phase.shortWord)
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
            .accessibilityLabel(L10n.tr("pulse.label"))
            .accessibilityValue("\(max(runner.pulseCount, 1))")
            .accessibilityIdentifier("pulse.count")

            Text(runner.isComplete ? L10n.tr("pulse.done") : L10n.tr("pulse.instruction"))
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
            Text(L10n.f("progress.step", "\(runner.stepIndex + 1)", "\(runner.steps.count)"))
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
                        Text(L10n.tr("exercise.foundOne"))
                        Text(L10n.f("exercise.tapCount", "\(runner.tapCount)", "\(target)"))
                            .font(.subheadline)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("exercise.tap")
                .accessibilityValue(L10n.f("exercise.tapCount", "\(runner.tapCount)", "\(target)"))

                Button(L10n.tr("exercise.skipOne")) {
                    runner.next()
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("exercise.next")
            } else if !runner.isComplete {
                Button(runner.isLastStep ? L10n.tr("exercise.finish") : L10n.tr("common.next")) {
                    runner.next()
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("exercise.next")
            }
        }
    }
}
