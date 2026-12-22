import AVFoundation
import Foundation

@MainActor
protocol SoundPlaying: AnyObject {
    var enabled: Bool { get set }
    func breath(_ phase: BreathingPattern.Phase, duration: Double)
    func stop()
}

/// Optional soft tone that rises with the in-breath and sinks with the out-breath. Off by default.
/// It is synthesized here, so the app ships no audio files. Follows the silent switch and mixes
/// with whatever is already playing.
@MainActor
final class BreathSound: SoundPlaying {
    var enabled = false
    private var engine: AVAudioEngine?
    private let tone = ToneState()

    func breath(_ phase: BreathingPattern.Phase, duration: Double) {
        guard enabled, start() else { return }
        switch phase {
        case .inhale: tone.glide(toLevel: 0.16, pitch: 1.5, seconds: duration)
        case .exhale: tone.glide(toLevel: 0.02, pitch: 1, seconds: duration)
        case .holdIn, .holdOut: break
        }
    }

    func stop() {
        guard let engine else { return }
        engine.stop()
        self.engine = nil
        tone.reset()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func start() -> Bool {
        if engine?.isRunning == true { return true }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: .mixWithOthers)
        try? session.setActive(true)
        let newEngine = AVAudioEngine()
        let rate = newEngine.outputNode.outputFormat(forBus: 0).sampleRate
        guard rate > 0, let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else { return false }
        let tone = self.tone
        tone.reset()
        let source = AVAudioSourceNode(format: format) { _, _, frames, buffers in
            tone.render(frames: Int(frames), rate: rate, into: UnsafeMutableAudioBufferListPointer(buffers))
            return noErr
        }
        newEngine.attach(source)
        newEngine.connect(source, to: newEngine.mainMixerNode, format: format)
        do {
            try newEngine.start()
            engine = newEngine
            return true
        } catch {
            return false
        }
    }
}

/// Three quiet sine partials with a gliding level and pitch. Written on the main actor, read on the audio thread.
private final class ToneState: @unchecked Sendable {
    private let lock = NSLock()
    private var level = 0.0, targetLevel = 0.0
    private var pitch = 1.0, targetPitch = 1.0
    private var glideSeconds = 1.0
    private var phases = [0.0, 0.0, 0.0]
    private static let partials: [(frequency: Double, share: Double)] = [(130.8, 0.6), (196, 0.28), (261.6, 0.12)]

    func glide(toLevel newLevel: Double, pitch newPitch: Double, seconds: Double) {
        lock.lock(); defer { lock.unlock() }
        targetLevel = newLevel
        targetPitch = newPitch
        glideSeconds = max(0.2, seconds)
    }

    func reset() {
        lock.lock(); defer { lock.unlock() }
        level = 0; targetLevel = 0; pitch = 1; targetPitch = 1
    }

    func render(frames: Int, rate: Double, into buffers: UnsafeMutableAudioBufferListPointer) {
        lock.lock(); defer { lock.unlock() }
        // Reaches about 95% of the way by the end of the breath.
        let step = 1 - exp(-3 / (glideSeconds * rate))
        for frame in 0..<frames {
            level += (targetLevel - level) * step
            pitch += (targetPitch - pitch) * step
            var sample = 0.0
            for i in phases.indices {
                phases[i] += 2 * .pi * Self.partials[i].frequency * pitch / rate
                if phases[i] > 2 * .pi { phases[i] -= 2 * .pi }
                sample += sin(phases[i]) * Self.partials[i].share
            }
            let value = Float(sample * level)
            for buffer in buffers {
                buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = value
            }
        }
    }
}

@MainActor
final class NoopSound: SoundPlaying {
    var enabled = false
    func breath(_ phase: BreathingPattern.Phase, duration: Double) {}
    func stop() {}
}
