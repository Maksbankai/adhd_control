import CoreHaptics
import Foundation
import UIKit

enum HapticCue: Equatable {
    case breath(BreathingPattern.Phase, duration: Double)
    /// Haptic counting, interrupt pulse, stage change.
    case tap
    /// A low drum beat to follow.
    case beat
    /// An even purr to hum along with; plays until `stop()`.
    case hum
    /// Danger / crisis open: one firm tap.
    case firm
}

@MainActor
protocol HapticsPlaying: AnyObject {
    var enabled: Bool { get set }
    var strength: Float { get set }
    func play(_ cue: HapticCue)
    func stop()
}

/// Core Haptics player with a UIImpactFeedbackGenerator fallback for devices
/// without Core Haptics support.
@MainActor
final class CoreHapticsPlayer: HapticsPlaying {
    var enabled = true
    var strength: Float = 0.7
    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    private var fallbackTask: Task<Void, Never>?
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)

    init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.isAutoShutdownEnabled = true
            newEngine.playsHapticsOnly = true
            newEngine.resetHandler = { [weak newEngine] in
                try? newEngine?.start()
            }
            engine = newEngine
        } catch {
            engine = nil
        }
    }

    func play(_ cue: HapticCue) {
        guard enabled else { return }
        guard let engine else {
            playFallback(cue)
            return
        }
        do {
            try engine.start()
            try? player?.stop(atTime: CHHapticTimeImmediate)
            let pattern = try Self.pattern(for: cue, strength: strength)
            let newPlayer = try engine.makePlayer(with: pattern)
            try newPlayer.start(atTime: CHHapticTimeImmediate)
            player = newPlayer
        } catch {
            playFallback(cue)
        }
    }

    func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
        fallbackTask?.cancel()
        fallbackTask = nil
    }

    /// Inhale: continuous rumble rising. Exhale: longer rumble fading to nothing.
    /// The direction of the change tells the user the phase with eyes closed.
    static func pattern(for cue: HapticCue, strength: Float) throws -> CHHapticPattern {
        switch cue {
        case .tap, .firm, .beat:
            let sharp: Float = cue == .firm ? 0.6 : cue == .beat ? 0.1 : 0.3
            let level: Float = cue == .firm ? max(strength, 0.8) : cue == .beat ? min(1, strength * 1.3) : strength
            let event = CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: level),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharp)
            ], relativeTime: 0)
            return try CHHapticPattern(events: [event], parameters: [])
        case .hum:
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: strength * 0.7),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2),
                CHHapticEventParameter(parameterID: .attackTime, value: 0.4)
            ], relativeTime: 0, duration: 30)
            return try CHHapticPattern(events: [event], parameters: [])
        case .breath(let phase, let duration):
            let rising = phase == .inhale
            let holding = phase == .holdIn || phase == .holdOut
            let length = max(0.1, duration)
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: holding ? 0 : strength),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
            ], relativeTime: 0, duration: length)
            let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: rising ? 0.15 : 0.8),
                CHHapticParameterCurve.ControlPoint(relativeTime: length, value: rising ? 1.0 : 0.0)
            ], relativeTime: 0)
            return try CHHapticPattern(events: [event], parameterCurves: [curve])
        }
    }

    /// Discrete soft taps. Inhale: one tap per second, rising. Exhale: two light taps.
    private func playFallback(_ cue: HapticCue) {
        fallbackTask?.cancel()
        let level = CGFloat(strength)
        switch cue {
        case .tap, .beat:
            soft.prepare()
            soft.impactOccurred(intensity: level)
        case .firm:
            rigid.prepare()
            rigid.impactOccurred(intensity: 1.0)
        case .hum:
            fallbackTask = Task { @MainActor in
                while !Task.isCancelled {
                    soft.impactOccurred(intensity: 0.4 * level)
                    try? await Task.sleep(for: .milliseconds(120))
                }
            }
        case .breath(let phase, let duration):
            guard phase == .inhale || phase == .exhale else { return }
            let generator = soft
            generator.prepare()
            let beats = phase == .inhale ? max(1, Int(duration.rounded())) : 2
            let interval = duration / Double(beats)
            fallbackTask = Task { @MainActor in
                for i in 0..<beats {
                    if Task.isCancelled { return }
                    let rise = phase == .inhale ? 0.3 + 0.7 * Double(i) / Double(max(1, beats - 1)) : 0.35
                    generator.impactOccurred(intensity: CGFloat(rise) * level)
                    try? await Task.sleep(nanoseconds: UInt64(max(0.05, interval) * 1_000_000_000))
                }
            }
        }
    }
}

@MainActor
final class NoopHaptics: HapticsPlaying {
    var enabled = true
    var strength: Float = 0.7
    private(set) var played: [HapticCue] = []
    func play(_ cue: HapticCue) { played.append(cue) }
    func stop() {}
}
