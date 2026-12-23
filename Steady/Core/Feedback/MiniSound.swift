import AVFoundation
import Foundation

enum MiniTone: CaseIterable {
    /// Soft low drum.
    case thump
    /// Something gets cut or closed.
    case cut
    /// Quiet rise at the end.
    case good
}

@MainActor
protocol MiniSounding: AnyObject {
    /// Starts the engine ahead of the first sound, so that one is not late.
    func prepare()
    func play(_ tone: MiniTone)
    /// Releases the audio engine.
    func stop()
}

/// Short sounds for the mini activities, synthesized here, so the app ships no audio files.
/// Follows the silent switch and mixes with whatever is already playing.
@MainActor
final class MiniSound: MiniSounding {
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var buffers: [MiniTone: AVAudioPCMBuffer] = [:]

    func prepare() { _ = start() }

    func play(_ tone: MiniTone) {
        guard start(), let player, let buffer = buffers[tone] else { return }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    func stop() {
        guard let engine else { return }
        player?.stop()
        engine.stop()
        self.engine = nil
        player = nil
        buffers = [:]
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
        let node = AVAudioPlayerNode()
        newEngine.attach(node)
        newEngine.connect(node, to: newEngine.mainMixerNode, format: format)
        do { try newEngine.start() } catch { return false }
        for tone in MiniTone.allCases { buffers[tone] = Self.buffer(tone, format: format) }
        engine = newEngine
        player = node
        return true
    }

    private static func buffer(_ tone: MiniTone, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let samples = render(tone, rate: format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for (i, value) in samples.enumerated() { channel[i] = value }
        return buffer
    }

    /// A sine that glides between two pitches and dies away. Never louder than half of full scale.
    nonisolated static func render(_ tone: MiniTone, rate: Double) -> [Float] {
        let (from, to, seconds, level): (Double, Double, Double, Double)
        switch tone {
        case .thump: (from, to, seconds, level) = (120, 58, 0.32, 0.5)
        case .cut: (from, to, seconds, level) = (320, 150, 0.14, 0.28)
        case .good: (from, to, seconds, level) = (392, 523, 0.5, 0.16)
        }
        let count = Int(seconds * rate)
        var phase = 0.0
        return (0..<count).map { i in
            let p = Double(i) / Double(count)
            phase += 2 * .pi * (from + (to - from) * min(1, p * 2)) / rate
            let attack = min(1, Double(i) / (0.006 * rate))
            return Float(sin(phase) * attack * exp(-4.5 * p) * (1 - p) * level)
        }
    }
}

@MainActor
final class NoopMiniSound: MiniSounding {
    func prepare() {}
    func play(_ tone: MiniTone) {}
    func stop() {}
}
