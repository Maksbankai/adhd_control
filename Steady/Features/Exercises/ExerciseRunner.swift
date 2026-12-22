import Foundation
import Observation

/// Plays one exercise: step index, tap counts, the pacer clock and haptic/voice cues.
/// Shared by Emergency Mode and the stand-alone library player.
@MainActor
@Observable
final class ExerciseRunner {
    let exercise: Exercise
    let variant: DurationVariant
    let pattern: BreathingPattern
    let timeScale: Double
    let autoAdvance: Bool

    private(set) var stepIndex = 0
    private(set) var tapCount = 0
    private(set) var isPaused = false
    private(set) var isComplete = false
    private(set) var isRunning = false
    private(set) var clock: PacerClock
    private(set) var pulseCount = 0

    private let haptics: any HapticsPlaying
    private let voice: any VoiceGuiding
    private let sound: any SoundPlaying
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lastPhaseKey = ""
    @ObservationIgnored private var lastPulse = -1
    @ObservationIgnored var onComplete: (() -> Void)?

    init(exercise: Exercise, variant: DurationVariant, pace: BreathingPace, timeScale: Double,
         autoAdvance: Bool, haptics: any HapticsPlaying, voice: any VoiceGuiding, sound: any SoundPlaying) {
        self.exercise = exercise
        self.variant = variant
        self.pattern = BreathingPattern(pace: pace, variant: variant)
        self.timeScale = max(0.01, timeScale)
        self.autoAdvance = autoAdvance
        self.haptics = haptics
        self.voice = voice
        self.sound = sound
        self.clock = PacerClock(startedAt: Date(), timeScale: max(0.01, timeScale))
    }

    var steps: [ExerciseStep] { exercise.steps }

    var currentStep: ExerciseStep {
        let all = steps
        guard !all.isEmpty else { return ExerciseStep(text: "") }
        return all[min(stepIndex, all.count - 1)]
    }

    var isLastStep: Bool { stepIndex >= steps.count - 1 }

    /// Seconds of exercise time for timed players.
    var totalSeconds: Double {
        switch exercise.player {
        case .breathing: return pattern.totalDuration
        case .pulse: return Double(variant.pulseSeconds)
        case .steps: return 0
        }
    }

    func elapsed(at date: Date) -> Double { clock.elapsed(at: date) }

    /// 0 = lungs empty, 1 = full, eased so the dot slows down at the turning points.
    func breath(at elapsed: Double) -> Double {
        guard elapsed > 0, elapsed < pattern.totalDuration else { return 0 }
        return (1 - cos(.pi * pattern.fill(at: elapsed))) / 2
    }

    /// Supportive line under the breathing pacer.
    func supportLine(at date: Date) -> String {
        let all = steps
        guard all.count > 2 else { return currentStep.text }
        if isComplete { return all[all.count - 1].text }
        let cycle = pattern.position(at: elapsed(at: date)).cycle
        return all[min(cycle, all.count - 2)].text
    }

    // MARK: - Control

    func start() {
        guard !isRunning, !isComplete else { return }
        isRunning = true
        isPaused = false
        clock = PacerClock(startedAt: Date(), timeScale: timeScale)
        stepIndex = 0
        tapCount = 0
        lastPhaseKey = ""
        lastPulse = -1
        if case .steps = exercise.player { voice.say(currentStep.text) }
        runLoop()
    }

    func pause() {
        guard isRunning, !isPaused else { return }
        isPaused = true
        clock.pause(at: Date())
        task?.cancel()
        task = nil
        haptics.stop()
        voice.stop()
        sound.stop()
    }

    func resume() {
        guard isRunning, isPaused else { return }
        isPaused = false
        clock.resume(at: Date())
        lastPhaseKey = ""
        runLoop()
    }

    func stop() {
        task?.cancel()
        task = nil
        isRunning = false
        haptics.stop()
        voice.stop()
        sound.stop()
    }

    /// Steps player: go to the next instruction, or complete after the last one.
    func next() {
        guard !isComplete else { return }
        if isLastStep {
            markComplete()
            return
        }
        stepIndex += 1
        tapCount = 0
        voice.say(currentStep.text)
        runLoop()
    }

    /// Counting step: one tap per item found.
    func tap() {
        guard !isComplete, !isPaused else { return }
        haptics.play(.tap)
        tapCount += 1
        if let target = currentStep.count, tapCount >= target {
            next()
        }
    }

    func markComplete() {
        guard !isComplete else { return }
        isComplete = true
        task?.cancel()
        task = nil
        haptics.stop()
        voice.stop()
        sound.stop()
        onComplete?()
    }

    // MARK: - Loop

    private func runLoop() {
        task?.cancel()
        guard isRunning, !isPaused, !isComplete else { return }
        switch exercise.player {
        case .breathing:
            task = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    if self.tickBreathing() { return }
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
            }
        case .pulse:
            task = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    if self.tickPulse() { return }
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
            }
        case .steps:
            guard autoAdvance, let seconds = currentStep.seconds, currentStep.count == nil else { return }
            let delay = UInt64(max(0.5, seconds / timeScale) * 1_000_000_000)
            let indexAtStart = stepIndex
            task = Task { [weak self] in
                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled, let self else { return }
                if self.stepIndex == indexAtStart && !self.isPaused { self.next() }
            }
        }
    }

    /// Returns true when finished.
    private func tickBreathing() -> Bool {
        let t = elapsed(at: Date())
        if pattern.isFinished(at: t) {
            markComplete()
            return true
        }
        let pos = pattern.position(at: t)
        let key = "\(pos.cycle)-\(pos.phase.rawValue)"
        if key != lastPhaseKey {
            lastPhaseKey = key
            let length = pattern.phases.first(where: { $0.phase == pos.phase })?.length ?? 4
            let remaining = max(0.1, length * (1 - pos.progress)) / timeScale
            haptics.play(.breath(pos.phase, duration: remaining))
            sound.breath(pos.phase, duration: remaining)
            if pos.cycle < 3 { voice.say(pos.phase.instruction) }
        }
        return false
    }

    private func tickPulse() -> Bool {
        let t = elapsed(at: Date())
        if t >= totalSeconds {
            markComplete()
            return true
        }
        let whole = Int(t)
        if whole != lastPulse {
            lastPulse = whole
            pulseCount = whole % 10 + 1
            haptics.play(.tap)
        }
        return false
    }
}
