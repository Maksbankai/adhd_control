import SwiftUI

enum Space {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 36
    /// Screen side margin.
    static let margin: CGFloat = 22
    /// Room the floating bottom bar needs under scrolling content.
    static let bottomBar: CGFloat = 92
}

enum Hit {
    static let minimum: CGFloat = 44
    /// Main action and crisis answers.
    static let large: CGFloat = 64
}

enum Corner {
    static let small: CGFloat = 18
    static let card: CGFloat = 28
}

enum Motion {
    /// Press feedback.
    static let press = Animation.spring(response: 0.25, dampingFraction: 0.8)
    /// Moves between pages and selections.
    static let move = Animation.spring(response: 0.45, dampingFraction: 0.9)
    /// The thread letting go.
    static let untangle = Animation.easeInOut(duration: 1.1)
}

private struct SensoryModeKey: EnvironmentKey { static let defaultValue = false }
private struct FrozenKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// The user's calm mode for sensory overload. Treated like Reduce Motion.
    var sensoryMode: Bool {
        get { self[SensoryModeKey.self] }
        set { self[SensoryModeKey.self] = newValue }
    }

    /// UI tests: ambient motion stops so the app can become idle.
    var frozen: Bool {
        get { self[FrozenKey.self] }
        set { self[FrozenKey.self] = newValue }
    }

    /// No ambient or decorative motion.
    var isStill: Bool { accessibilityReduceMotion || sensoryMode || frozen }
}

private struct CalmAnimation<V: Equatable>: ViewModifier {
    let animation: Animation
    let value: V
    @Environment(\.isStill) private var isStill

    func body(content: Content) -> some View {
        content.animation(isStill ? nil : animation, value: value)
    }
}

extension View {
    /// Animates only when motion is welcome.
    func calmAnimation<V: Equatable>(_ animation: Animation = Motion.move, value: V) -> some View {
        modifier(CalmAnimation(animation: animation, value: value))
    }
}

/// Solar Icon Set by 480 Design, CC BY 4.0 (Scripts/gen-icons.py). Template image, scales with text.
struct SolarIcon: View {
    let name: String
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 24

    init(_ name: String, size: CGFloat = 24) {
        self.name = name
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        Image("Solar/\(name)")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
