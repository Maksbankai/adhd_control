import AVFoundation
import Foundation

enum MiniTone: CaseIterable {
    /// Soft low drum.
    case thump
    /// Something gets cut or closed.
    case cut
    /// A small thing lands in its place.
    case click
    /// Paper tears off.
    case rip
    /// Quiet rise at the end.
    case good
}

@MainActor
protocol MiniSounding: AnyObject {
    /// Starts the engine ahead of the first sound, so that one is not late.
    func prepare()
    func play(_ tone: MiniTone)
    /// A low, even hum that fades in and lasts until `hum(false)`.
    func hum(_ on: Bool)
    /// Releases the audio engine.
    func stop()
}

/// Short sounds for the mini activities, synthesized here, so the app ships no audio files.
/// Follows the silent switch and mixes with whatever is already playing.
@MainActor
final class MiniSound: MiniSounding {
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var humPlayer: AVAudioPlayerNode?
    private var humFade: Task<Void, Never>?
    private var buffers: [MiniTone: AVAudioPCMBuffer] = [:]

    func prepare() { _ = start() }

    func play(_ tone: MiniTone) {
        guard start(), let player, let buffer = buffers[tone] else { return }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    func hum(_ on: Bool) {
        if on {
            guard start(), let engine, let player else { return }
            if humPlayer == nil {
                let format = player.outputFormat(forBus: 0)
                guard let loop = Self.buffer(Self.renderHum(rate: format.sampleRate), format: format) else { return }
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
                node.volume = 0
                node.scheduleBuffer(loop, at: nil, options: .loops)
                node.play()
                humPlayer = node
            }
        }
        guard let humPlayer else { return }
        // Small steps instead of a jump, which would click.
        humFade?.cancel()
        humFade = Task {
            let from = humPlayer.volume, to: Float = on ? 1 : 0
            for step in 1...20 {
                guard !Task.isCancelled else { return }
                humPlayer.volume = from + (to - from) * Float(step) / 20
                try? await Task.sleep(for: .milliseconds(on ? 20 : 10))
            }
        }
    }

    func stop() {
        guard let engine else { return }
        humFade?.cancel()
        humPlayer?.stop()
        humPlayer = nil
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
        for tone in MiniTone.allCases { buffers[tone] = Self.buffer(Self.render(tone, rate: rate), format: format) }
        humPlayer = nil
        engine = newEngine
        player = node
        return true
    }

    private static func buffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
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
        case .click: (from, to, seconds, level) = (520, 420, 0.07, 0.18)
        case .rip: return noise(rate: rate)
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

extension MiniSound {
    /// Paper tearing: a short grain of noise that dies away. Always the same grain.
    nonisolated static func noise(rate: Double) -> [Float] {
        let count = Int(0.2 * rate)
        var seed: UInt32 = 7
        var smooth = 0.0
        return (0..<count).map { i in
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let p = Double(i) / Double(count)
            smooth += (Double(seed) / Double(UInt32.max) * 2 - 1 - smooth) * 0.45
            let attack = min(1, Double(i) / (0.004 * rate))
            let decay = (1 - p) * (1 - p)
            return Float(smooth * attack * decay * 0.2)
        }
    }

    /// One second that loops without a seam: a voice-like low note, whole cycles only.
    nonisolated static func renderHum(rate: Double) -> [Float] {
        let count = Int(rate)
        return (0..<count).map { i in
            let t = 2 * Double.pi * Double(i) / Double(count)
            let voice = sin(130 * t) + 0.45 * sin(260 * t) + 0.18 * sin(390 * t)
            return Float(voice * (0.92 + 0.08 * sin(5 * t)) * 0.16)
        }
    }
}

@MainActor
final class NoopMiniSound: MiniSounding {
    private(set) var played = 0
    func prepare() {}
    func play(_ tone: MiniTone) { played += 1 }
    func hum(_ on: Bool) {}
    func stop() {}
}
