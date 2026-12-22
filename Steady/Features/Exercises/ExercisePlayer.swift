import SwiftUI

/// The moving middle of an exercise: a wave for breathing, beads for counting, knots for steps.
/// Shared by the guided path and the exercise library.
struct ExercisePlayer: View {
    let runner: ExerciseRunner
    /// Level 0...1 of the field behind the thread.
    let level: Double

    var body: some View {
        switch runner.exercise.player {
        case .breathing(let easy): BreathPlayer(runner: runner, easy: easy)
        case .pulse: PulsePlayer(runner: runner)
        case .steps: StepsPlayer(runner: runner, level: level)
        }
    }
}

/// Main button of an exercise. Steps move on with it; timed exercises can end with it at any moment.
struct ExerciseMainButton: View {
    let runner: ExerciseRunner
    let onDone: () -> Void

    var body: some View {
        if case .steps = runner.exercise.player, !runner.isComplete, !(runner.isLastStep && runner.currentStep.count == nil) {
            if let target = runner.currentStep.count {
                Button { runner.tap() } label: {
                    Text("\(L10n.tr("exercise.foundOne")) · \(L10n.f("exercise.tapCount", "\(runner.tapCount)", "\(target)"))")
                }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("exercise.tap")
            } else {
                Button(L10n.tr("common.next")) { runner.next() }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("exercise.next")
            }
        } else {
            Button(L10n.tr(runner.isComplete ? "common.continue" : "exercise.imDone"), action: onDone)
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("exercise.done")
        }
    }
}

// MARK: - Breathing

/// A dot rides the thread: up on the in-breath, down on the longer out-breath. The part ahead is
/// already visible, so the next turn never comes as a surprise.
private struct BreathPlayer: View {
    let runner: ExerciseRunner
    let easy: Bool
    @Environment(\.isStill) private var isStill

    var body: some View {
        TimelineView(.animation(minimumInterval: isStill ? 0.5 : 1 / 60, paused: runner.isPaused || runner.isComplete)) { context in
            let time = runner.elapsed(at: context.date)
            let phase = runner.pattern.position(at: time).phase
            VStack(alignment: .leading, spacing: 0) {
                Text(word(phase))
                    .type(.giant)
                    .contentTransition(.opacity)
                    .fixedSize(horizontal: false, vertical: true)
                wave(time)
                    .frame(minHeight: 230, maxHeight: .infinity)
                    .padding(.horizontal, -Space.margin)
                Text(runner.supportLine(at: context.date))
                    .type(.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 50, alignment: .topLeading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.tr("pacer.label"))
            .accessibilityValue(runner.isComplete ? L10n.tr("pacer.finished") : phase.shortWord)
            .accessibilityIdentifier("pacer")
        }
    }

    private func word(_ phase: BreathingPattern.Phase) -> String {
        if runner.isComplete { return L10n.tr("pacer.wellDone") }
        return easy ? L10n.tr("pacer.justBreathe") : phase.instruction
    }

    /// With reduced motion the wave stands still and the dot steps along one breath.
    private func wave(_ time: Double) -> some View {
        let pattern = runner.pattern
        return Canvas { context, size in
            let cycle = pattern.cycleLength
            let speed: CGFloat = isStill ? size.width / cycle : size.width / 9.4
            let dotX = isStill ? size.width * time.truncatingRemainder(dividingBy: cycle) / cycle : size.width * 0.33
            let origin = isStill ? (time / cycle).rounded(.down) * cycle : time - dotX / speed
            let top: CGFloat = 46, bottom = size.height - 46
            func y(_ t: Double) -> CGFloat { bottom - (bottom - top) * pattern.easedFill(at: t) }

            var past = Path(), ahead = Path()
            for x in stride(from: -12, through: size.width + 12, by: 2) {
                let point = CGPoint(x: x, y: y(origin + x / speed))
                if x <= dotX { if past.isEmpty { past.move(to: point) } else { past.addLine(to: point) } }
                if x >= dotX - 2 { if ahead.isEmpty { ahead.move(to: point) } else { ahead.addLine(to: point) } }
            }
            let style = StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
            context.stroke(ahead, with: .color(.lab.ink.opacity(0.22)), style: style)
            context.stroke(past, with: .color(.lab.ink), style: style)

            let radius = 24 + 14 * pattern.easedFill(at: time)
            let center = CGPoint(x: dotX, y: y(time))
            func circle(_ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            context.fill(circle(radius), with: .color(.lab.ink))
            context.fill(circle(radius * 0.42), with: .color(.lab.onInk))
        }
    }
}

// MARK: - Pulse counting

/// Ten beads on the thread. Each pulse slides the next one across.
private struct PulsePlayer: View {
    let runner: ExerciseRunner
    private var count: Int { max(1, runner.pulseCount) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("\(count)")
                .font(.custom("Chillax-Semibold", size: 120, relativeTo: .largeTitle))
                .foregroundStyle(Color.lab.ink)
                .contentTransition(.numericText(value: Double(count)))
                .calmAnimation(.snappy(duration: 0.25), value: count)
                .accessibilityLabel(L10n.tr("pulse.label"))
                .accessibilityValue("\(count)")
                .accessibilityIdentifier("pulse.count")
            Beads(total: 10, done: count)
                .frame(minHeight: 110, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
            Text(L10n.tr(runner.isComplete ? "pulse.done" : "pulse.instruction"))
                .type(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Beads threaded on a line: counted ones are pushed to the left.
struct Beads: View {
    let total: Int
    let done: Int

    var body: some View {
        GeometryReader { geometry in
            let size = min(42, (geometry.size.width - 2 * Space.margin) / (CGFloat(total) + 1.4) - 2)
            let step = size + 2
            let middle = geometry.size.height / 2
            Capsule().fill(Color.lab.ink).frame(width: geometry.size.width + 40, height: 8)
                .position(x: geometry.size.width / 2, y: middle)
            ForEach(0..<total, id: \.self) { index in
                let counted = index < done
                Circle()
                    .fill(counted ? Color.lab.ink : Color.lab.onInk)
                    .overlay { Circle().strokeBorder(Color.lab.ink, lineWidth: 4) }
                    .frame(width: size, height: size)
                    .position(x: counted
                              ? Space.margin + size / 2 + CGFloat(index) * step
                              : geometry.size.width - Space.margin - size / 2 - CGFloat(total - 1 - index) * step,
                              y: middle)
            }
        }
        .calmAnimation(.spring(response: 0.35, dampingFraction: 0.75), value: done)
        .accessibilityHidden(true)
    }
}

// MARK: - Steps

/// One instruction at a time. The knot loosens with every step; counting steps show beads instead.
private struct StepsPlayer: View {
    let runner: ExerciseRunner
    let level: Double

    private var share: Double {
        guard runner.steps.count > 1 else { return 0 }
        return runner.isComplete ? 1 : Double(runner.stepIndex) / Double(runner.steps.count - 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(L10n.f("progress.step", "\(runner.stepIndex + 1)", "\(runner.steps.count)"))
                .type(.small)
            Text(runner.currentStep.text)
                .type(.instruction)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
                .id(runner.stepIndex)
                .transition(.push(from: .trailing))
                .accessibilityIdentifier("exercise.step")
            Group {
                if let target = runner.currentStep.count, !runner.isComplete {
                    Beads(total: target, done: runner.tapCount)
                        .contentShape(Rectangle())
                        .onTapGesture { runner.tap() }
                } else {
                    ThreadView(tangle: 0.12 + 0.76 * (1 - share), ground: .feeling(level))
                        .calmAnimation(Motion.untangle, value: share)
                }
            }
            .frame(minHeight: 200, maxHeight: .infinity)
            .padding(.horizontal, -Space.margin)
        }
        .calmAnimation(value: runner.stepIndex)
    }
}
