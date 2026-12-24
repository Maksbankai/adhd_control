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
    @SwiftUI.State private var floating = false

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
        body3D
            .scaleEffect(scale)
            .animation(stateAnimation, value: state)
            .scaleEffect(floating ? 1.04 : 1)
            .offset(y: floating ? -3 : 0)
            .onAppear(perform: startFloating)
            .onChange(of: calm) { _, _ in startFloating() }
            .onChange(of: ambientPaused) { _, _ in startFloating() }
            .accessibilityHidden(true)
    }

    private var body3D: some View {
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
            sheen
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: Color.steady.accentPrimary.opacity(0.55), radius: size * 0.17, y: size * 0.14)
    }

    @ViewBuilder
    private var sheen: some View {
        let gradient = AngularGradient(colors: [
            .clear, Color.steady.accentPrimary.opacity(0.35), .clear, .white.opacity(0.5), .clear,
        ], center: .center)
        if calm {
            Circle().fill(gradient).blendMode(.softLight)
        } else {
            TimelineView(.animation(minimumInterval: Motion.ambientFrame(lowPower: lowPower), paused: ambientPaused)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                Circle().fill(gradient)
                    .rotationEffect(.degrees((t / 14).truncatingRemainder(dividingBy: 1) * 360))
                    .blendMode(.softLight)
            }
        }
    }

    private func startFloating() {
        guard !calm, !ambientPaused else {
            withAnimation(nil) { floating = false }
            return
        }
        floating = false
        withAnimation(.easeInOut(duration: Tokens.Motion.ambient / 2).repeatForever(autoreverses: true)) {
            floating = true
        }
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
