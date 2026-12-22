import Foundation

/// Pure breathing timing. Holds are never forced (default 0); the exhale is longer.
struct BreathingPattern: Sendable, Equatable {
    enum Phase: String, Sendable {
        case inhale, holdIn, exhale, holdOut

        var instruction: String {
            switch self {
            case .inhale: return L10n.tr("breath.in")
            case .exhale: return L10n.tr("breath.out")
            case .holdIn, .holdOut: return L10n.tr("breath.rest")
            }
        }

        var shortWord: String {
            switch self {
            case .inhale: return L10n.tr("breath.in.short")
            case .exhale: return L10n.tr("breath.out.short")
            case .holdIn, .holdOut: return L10n.tr("breath.rest")
            }
        }
    }

    struct Position: Sendable, Equatable {
        let cycle: Int
        let phase: Phase
        let progress: Double
    }

    var inhale = 4.0
    var holdIn = 0.0
    var exhale = 6.0
    var holdOut = 0.0
    var cycles = 9

    init(inhale: Double = 4, holdIn: Double = 0, exhale: Double = 6, holdOut: Double = 0, cycles: Int = 9) {
        self.inhale = inhale
        self.holdIn = holdIn
        self.exhale = exhale
        self.holdOut = holdOut
        self.cycles = max(1, cycles)
    }

    init(pace: BreathingPace, variant: DurationVariant) {
        self.init(inhale: pace.inhale, exhale: pace.exhale, cycles: variant.breathingCycles)
    }

    var phases: [(phase: Phase, length: Double)] {
        let all: [(phase: Phase, length: Double)] = [(.inhale, inhale), (.holdIn, holdIn), (.exhale, exhale), (.holdOut, holdOut)]
        return all.filter { $0.length > 0 }
    }

    var cycleLength: Double { inhale + holdIn + exhale + holdOut }
    var totalDuration: Double { cycleLength * Double(cycles) }

    func position(at elapsed: Double) -> Position {
        let t = min(max(0, elapsed), totalDuration - 0.000_1)
        let cycle = Int(t / cycleLength)
        var r = t - Double(cycle) * cycleLength
        for item in phases {
            if r < item.length { return Position(cycle: cycle, phase: item.phase, progress: r / item.length) }
            r -= item.length
        }
        return Position(cycle: cycle, phase: .exhale, progress: 1)
    }

    /// 0 = smallest, 1 = largest (circle size / ring fill).
    func fill(at elapsed: Double) -> Double {
        let p = position(at: elapsed)
        switch p.phase {
        case .inhale: return p.progress
        case .exhale: return 1 - p.progress
        case .holdIn: return 1
        case .holdOut: return 0
        }
    }

    /// `fill` eased so movement slows down at the turning points; 0 before the start and after the end.
    func easedFill(at elapsed: Double) -> Double {
        guard elapsed > 0, elapsed < totalDuration else { return 0 }
        return (1 - cos(.pi * fill(at: elapsed))) / 2
    }

    func isFinished(at elapsed: Double) -> Bool { elapsed >= totalDuration }
}

/// Pure clock for timed exercises: start time, accumulated pauses and a time scale
/// (1 in production, faster under UI tests).
struct PacerClock: Sendable, Equatable {
    var startedAt: Date
    var pausedAt: Date?
    var pausedTotal: TimeInterval = 0
    var timeScale: Double = 1

    init(startedAt: Date, timeScale: Double = 1) {
        self.startedAt = startedAt
        self.timeScale = max(0.01, timeScale)
    }

    var isPaused: Bool { pausedAt != nil }

    /// Exercise seconds elapsed (already multiplied by timeScale).
    func elapsed(at now: Date) -> Double {
        let end = pausedAt ?? now
        let real = end.timeIntervalSince(startedAt) - pausedTotal
        return max(0, real) * timeScale
    }

    mutating func pause(at now: Date) {
        guard pausedAt == nil else { return }
        pausedAt = now
    }

    mutating func resume(at now: Date) {
        guard let p = pausedAt else { return }
        pausedTotal += now.timeIntervalSince(p)
        pausedAt = nil
    }
}

/// Auto-advance is off when VoiceOver/Switch Control run or the user turned it off.
enum AutoAdvancePolicy {
    static func isEnabled(userSetting: Bool, voiceOverRunning: Bool, switchControlRunning: Bool) -> Bool {
        userSetting && !voiceOverRunning && !switchControlRunning
    }
}

/// Repeated danger answers or sessions ending high: gently suggest professional help.
/// Never blocks the app. Thresholds are [CR].
enum SafetyNudgePolicy {
    struct SessionSummary: Sendable, Equatable {
        var startedAt: Date
        var dangerAnswer: DangerAnswer?
        var finalIntensity: Int?
    }

    static func shouldNudge(_ sessions: [SessionSummary], now: Date,
                            windowDays: Int = 14, threshold: Int = 3, high: Int = 7) -> Bool {
        let window = TimeInterval(windowDays) * 86_400
        let recent = sessions.filter { now.timeIntervalSince($0.startedAt) <= window && $0.startedAt <= now }
        let danger = recent.filter { $0.dangerAnswer == .yes || $0.dangerAnswer == .notSure }.count
        let endedHigh = recent.filter { ($0.finalIntensity ?? -1) >= high }.count
        return danger >= threshold || endedHigh >= threshold
    }
}
