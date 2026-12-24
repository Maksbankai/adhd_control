import SwiftUI

/// Motion tokens (spec section 6). No overshoot anywhere.
enum Motion {
    /// Time between frames of slow motion that runs by itself (the orbit, the pearl's sheen).
    /// It moves less than a pixel per frame at 20 frames a second.
    static func ambientFrame(lowPower: Bool) -> Double { lowPower ? 1 / 10 : 1 / 20 }
    /// Time between frames of motion that answers the finger.
    static func liveFrame(lowPower: Bool) -> Double { lowPower ? 1 / 30 : 1 / 60 }

    /// Press and selection.
    static let quick = Animation.easeOut(duration: 0.18)
    /// Content changes, card expand.
    static let standard = Animation.easeInOut(duration: 0.28)
    /// Step crossfade in Emergency Mode.
    static let gentle = Animation.easeInOut(duration: 0.45)

    static let pressedScale: CGFloat = 0.98
    static let pressedOpacity: Double = 0.92
}

private struct SensoryModeKey: EnvironmentKey {
    static let defaultValue = false
}

private struct AmbientPausedKey: EnvironmentKey {
    static let defaultValue = false
}

private struct LowPowerKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The screen is covered or its tab is not open: motion that runs by itself stands still.
    var ambientPaused: Bool {
        get { self[AmbientPausedKey.self] }
        set { self[AmbientPausedKey.self] = newValue }
    }

    /// Low Power Mode: the same motion with fewer frames.
    var lowPower: Bool {
        get { self[LowPowerKey.self] }
        set { self[LowPowerKey.self] = newValue }
    }

    /// The user's sensory-overload mode. Treated like Reduce Motion for all animation.
    var sensoryMode: Bool {
        get { self[SensoryModeKey.self] }
        set { self[SensoryModeKey.self] = newValue }
    }
}

/// Animates only when neither Reduce Motion nor sensory mode is on.
private struct CalmAnimationModifier<V: Equatable>: ViewModifier {
    let animation: Animation
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    func body(content: Content) -> some View {
        content.animation((reduceMotion || sensoryMode) ? nil : animation, value: value)
    }
}

extension View {
    func calmAnimation<V: Equatable>(_ animation: Animation = Motion.standard, value: V) -> some View {
        modifier(CalmAnimationModifier(animation: animation, value: value))
    }
}
