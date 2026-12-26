import SwiftUI

/// The Steady pearl (spec §3): cream mesh body, soft highlight, slow iridescent sheen, honey glow.
/// It floats when idle, grows on inhale, shrinks on exhale. Reduce Motion / sensory mode: no float, no sheen,
/// breathing changes size without animation.
struct PearlView: View {
    enum State: Equatable { case idle, inhale, exhale, dragging, hot }

    var size: CGFloat = 104
    var state: State = .idle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.ambientPaused) private var ambientPaused
    @Environment(\.lowPower) private var lowPower

    private var calm: Bool { reduceMotion || sensoryMode }

    private var scale: CGFloat {
        switch state {
        case .idle: return 1
        case .inhale: return 1.22
        case .exhale: return 0.92
        case .dragging: return 1.06
        case .hot: return 1.1
        }
    }

    private var stateAnimation: Animation? {
        if calm { return nil }
        switch state {
        case .inhale: return .easeInOut(duration: Tokens.Motion.inhale)
        case .exhale: return .easeInOut(duration: Tokens.Motion.exhale)
        default: return .spring(response: 0.5, dampingFraction: 0.85)
        }
    }

    var body: some View {
        // Floating and sheen follow the clock and not a start of their own, so two pearls in the same place
        // on two screens look like one.
        TimelineView(.animation(minimumInterval: Motion.ambientFrame(lowPower: lowPower), paused: calm || ambientPaused)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let lift = calm ? 0 : Self.lift(at: time)
            body3D(turn: calm ? 0 : (time / 14).truncatingRemainder(dividingBy: 1) * 360)
                .scaleEffect(1 + 0.04 * lift)
                .offset(y: -3 * lift)
        }
        .scaleEffect(scale)
        .animation(stateAnimation, value: state)
        .accessibilityHidden(true)
    }

    /// 0 at rest, 1 at the top.
    static func lift(at time: TimeInterval) -> Double {
        (1 - cos(time / Tokens.Motion.ambient * 2 * .pi)) / 2
    }

    private func body3D(turn: Double) -> some View {
        ZStack {
            MeshGradient(width: 3, height: 3, points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.36, 0.3], [1, 0.5],
                [0, 1], [0.5, 1], [1, 1],
            ], colors: [
                Color.steady.pearl2, Color.steady.pearl1, Color.steady.pearl2,
                Color.steady.pearl1, .white, Color.steady.pearl2,
                Color.steady.pearl3, Color.steady.pearl2, Color.steady.pearl3,
            ])
            // Soft specular highlight, upper left.
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.95), .white.opacity(0)],
                                     center: UnitPoint(x: 0.34, y: 0.28),
                                     startRadius: 0, endRadius: size * 0.3))
            // Shade toward the lower right so it reads as a sphere.
            Circle()
                .fill(RadialGradient(colors: [.clear, Color(red: 0.24, green: 0.16, blue: 0.04).opacity(0.12)],
                                     center: UnitPoint(x: 0.4, y: 0.35),
                                     startRadius: size * 0.25, endRadius: size * 0.62))
            sheen(turn: turn)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: Color.steady.accentPrimary.opacity(0.55), radius: size * 0.17, y: size * 0.14)
    }

    private func sheen(turn: Double) -> some View {
        Circle()
            .fill(AngularGradient(colors: [
                .clear, Color.steady.accentPrimary.opacity(0.35), .clear, .white.opacity(0.5), .clear,
            ], center: .center))
            .rotationEffect(.degrees(turn))
            .blendMode(.softLight)
    }
}

#Preview {
    VStack(spacing: 40) {
        PearlView()
        HStack { PearlView(size: 60, state: .inhale); PearlView(size: 60, state: .hot) }
    }
    .padding(40)
    .background(Color.steady.backgroundPrimary)
}
