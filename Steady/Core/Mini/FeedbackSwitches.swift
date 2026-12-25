import Foundation
import Observation

/// Sound and vibration of one activity, remembered on the phone.
///
/// An object and not two values of the view: a drum that already beats asks the same object the button changes,
/// so switching off is heard at the next beat.
@MainActor
@Observable
final class FeedbackSwitches {
    var sound: Bool { didSet { defaults.set(sound, forKey: soundKey) } }
    var vibration: Bool { didSet { defaults.set(vibration, forKey: vibrationKey) } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let soundKey: String
    @ObservationIgnored private let vibrationKey: String

    init(_ name: String, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        soundKey = "mini\(name)Sound"
        vibrationKey = "mini\(name)Vibration"
        sound = defaults.object(forKey: "mini\(name)Sound") as? Bool ?? true
        vibration = defaults.object(forKey: "mini\(name)Vibration") as? Bool ?? true
    }
}
