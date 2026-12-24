import AVFoundation
import Foundation
import Observation

/// One recording of up to a minute that never outlives the activity: a temporary file, erased on the way out.
/// Nothing is recorded before the person presses the button.
@MainActor
@Observable
final class VoiceNote {
    enum State: Equatable { case empty, recording, ready, playing }

    nonisolated static let longest: TimeInterval = 60
    /// Shorter is a slip of the finger, not a message.
    nonisolated static let shortest: TimeInterval = 1.2
    private nonisolated static let perSecond = 12.0

    private(set) var state = State.empty
    /// Loudness over time, 0–1, for the drawing.
    private(set) var levels: [Float] = []
    private(set) var length: TimeInterval = 0
    /// 0–1 while playing.
    private(set) var progress = 0.0

    @ObservationIgnored private let isFake: Bool
    @ObservationIgnored private let speed: Double
    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var clock: Task<Void, Never>?

    nonisolated static var file: URL { FileManager.default.temporaryDirectory.appendingPathComponent("voice-note.m4a") }

    /// `isFake`: tests have no microphone. `speed` makes their minute shorter.
    init(isFake: Bool = false, speed: Double = 1) {
        self.isFake = isFake
        self.speed = isFake ? speed : 1
    }

    /// After a crash the file could still be there.
    nonisolated static func removeLeftovers() { try? FileManager.default.removeItem(at: file) }

    /// False when the microphone is not allowed or not available.
    func record() async -> Bool {
        guard state == .empty else { return true }
        if !isFake {
            guard await AVAudioApplication.requestRecordPermission(), state == .empty else { return false }
            let session = AVAudioSession.sharedInstance()
            let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100,
                                           AVNumberOfChannelsKey: 1,
                                           AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue]
            do {
                try session.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
                try session.setActive(true)
                let recorder = try AVAudioRecorder(url: Self.file, settings: settings)
                recorder.isMeteringEnabled = true
                guard recorder.record(forDuration: Self.longest) else { return false }
                try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUnlessOpen],
                                                       ofItemAtPath: Self.file.path)
                self.recorder = recorder
            } catch {
                return false
            }
        }
        levels = []
        length = 0
        state = .recording
        tick { note in note.listen() }
        return true
    }

    private func listen() {
        length = min(Self.longest, length + speed / Self.perSecond)
        if let recorder {
            recorder.updateMeters()
            // From a whisper at -50 dB to loud speech.
            levels.append(max(0.06, min(1, (recorder.averagePower(forChannel: 0) + 50) / 45)))
        } else {
            levels.append(0.3 + 0.6 * abs(Float(sin(Double(levels.count) * 0.9))))
        }
        // The minute is over, or a phone call took the microphone.
        if length >= Self.longest || recorder?.isRecording == false { finish() }
    }

    /// Ends the recording. A slip of the finger leaves nothing behind.
    func finish() {
        guard state == .recording else { return }
        clock?.cancel()
        recorder?.stop()
        recorder = nil
        if length < Self.shortest { erase() } else { state = .ready }
    }

    func play() {
        guard state == .ready else { return }
        progress = 0
        if !isFake {
            try? AVAudioSession.sharedInstance().setCategory(.playback)
            try? AVAudioSession.sharedInstance().setActive(true)
            guard let player = try? AVAudioPlayer(contentsOf: Self.file), player.play() else { return }
            self.player = player
        }
        state = .playing
        tick { note in note.follow() }
    }

    private func follow() {
        if let player {
            progress = player.duration > 0 ? player.currentTime / player.duration : 1
            if !player.isPlaying { stopPlaying() }
        } else {
            progress += speed / Self.perSecond / max(length, 0.1)
            if progress >= 1 { stopPlaying() }
        }
    }

    func stopPlaying() {
        guard state == .playing else { return }
        clock?.cancel()
        player?.stop()
        player = nil
        progress = 0
        state = .ready
    }

    /// Nothing is left: not in memory and not on the disk.
    func erase() {
        clock?.cancel()
        recorder?.stop()
        recorder = nil
        player?.stop()
        player = nil
        if !isFake, state != .empty {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        Self.removeLeftovers()
        levels = []
        length = 0
        progress = 0
        state = .empty
    }

    private func tick(_ step: @escaping @MainActor (VoiceNote) -> Void) {
        clock?.cancel()
        clock = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1 / Self.perSecond))
                guard !Task.isCancelled, let self else { return }
                step(self)
            }
        }
    }
}
