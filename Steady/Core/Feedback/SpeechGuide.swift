import AVFoundation
import Foundation
import UIKit

@MainActor
protocol VoiceGuiding: AnyObject {
    var enabled: Bool { get set }
    func say(_ text: String)
    func stop()
}

/// Optional on-device voice guidance. Off by default. Never talks over VoiceOver.
@MainActor
final class SpeechGuide: VoiceGuiding {
    var enabled = false
    private let synthesizer = AVSpeechSynthesizer()
    private var sessionActive = false

    func say(_ text: String) {
        guard enabled, !text.isEmpty else { return }
        if UIAccessibility.isVoiceOverRunning {
            UIAccessibility.post(notification: .announcement, argument: text)
            return
        }
        activateSession()
        let utterance = AVSpeechUtterance(string: text)
        // Speak in the app language (pl-PL / en-US), not the device language.
        if let voice = Self.voice(for: AppLanguage.current) {
            utterance.voice = voice
        }
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    /// Best installed voice for the language: exact match (pl-PL), then any voice with the
    /// same language code (pl-*). nil lets the system choose, so speech still works if
    /// no matching voice is installed.
    static func voice(for lang: AppLanguage) -> AVSpeechSynthesisVoice? {
        if let exact = AVSpeechSynthesisVoice(language: lang.speechLanguage) { return exact }
        let prefix = lang.rawValue + "-"
        return AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix(prefix) }
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        guard sessionActive else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        sessionActive = false
    }

    private func activateSession() {
        guard !sessionActive else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
        try? session.setActive(true)
        sessionActive = true
    }
}

@MainActor
final class NoopVoice: VoiceGuiding {
    var enabled = false
    private(set) var spoken: [String] = []
    func say(_ text: String) { spoken.append(text) }
    func stop() {}
}
