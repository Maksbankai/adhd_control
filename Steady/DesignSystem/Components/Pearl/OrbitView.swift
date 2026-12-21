import SwiftUI

/// One place the pearl can go (spec §3 `OrbitTarget`).
struct OrbitTarget: Identifiable {
    let id: String
    /// Solar icon base name, e.g. "wind"; drawn as Bold Duotone.
    let icon: String
    let title: String
    /// Shown as the screen title while the pearl hovers over it, e.g. "Oddech · 2 min".
    let preview: String
    /// Second line on the tile, e.g. "2 min" or "10 s".
    let detail: String
    let accessibilityIdentifier: String
    let action: () -> Void
}

/// What the pearl is doing, so the screen can change its title and hint.
enum OrbitPhase: Equatable {
    case idle
    case dragging
    case hot(Int)
}

/// Start (spec §4.1; Maks 2026-12-21: keep the orbit, the pearl must not duplicate the buttons).
/// Pearl in the centre, 4 targets on a dashed circle that turns very slowly (one turn in 3 minutes).
/// Tap a target to open it, or drag the pearl onto a target and let go. Tap the pearl itself to open
/// "Let go of a thought". The pearl is heavy: it trails the finger on a soft spring and squashes along the
/// direction of movement like a bubble, wobbling back when released. Hot targets use hysteresis so the
/// pearl does not flicker on the edge. When it opens (`scattered`), the targets fly outward and the pearl swells.
/// Reduce Motion / sensory mode: no turning, no wobble, the pearl follows the finger directly.
struct OrbitView: View {
    let targets: [OrbitTarget]
    @Binding var phase: OrbitPhase
    var radius: CGFloat = 132
    var pearlSize: CGFloat = 128
    var scattered: Bool = false
    var onPearlTap: () -> Void
    /// The pearl's centre in global coordinates, for the circle reveal.
    var onPearlCenter: (CGPoint) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var offset: CGSize = .zero
    @State private var stretch: CGFloat = 0
    @State private var stretchAngle: Double = 0
    @State private var dragging = false
    /// Orbit angle frozen while dragging, so targets don't slide away under the pearl.
    @State private var frozenAngle: Double?
    @State private var angleShift: Double = 0
    @State private var opened = 0

    private var calm: Bool { reduceMotion || sensoryMode }
    private var side: CGFloat { radius * 2 + 84 }
    private static let secondsPerTurn = 180.0
    private static let enterHot: CGFloat = 70
    private static let leaveHot: CGFloat = 100

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: calm || frozenAngle != nil || scattered)) { context in
            let angle = orbitAngle(at: context.date)
            ZStack {
                // Honey glow under the pearl (Maks picked variant E), so the cream pearl stands out from
                // the cream background. Stays put while the pearl is dragged.
                Circle()
                    .fill(RadialGradient(stops: [
                        .init(color: Color.steady.stageFrom, location: 0),
                        .init(color: Color.steady.accentSoft, location: 0.45),
                        .init(color: Color.steady.accentSoft.opacity(0), location: 0.7),
                    ], center: .center, startRadius: 0, endRadius: radius * 1.06))
                    .frame(width: radius * 2.12, height: radius * 2.12)
                    .scaleEffect(scattered ? 1.4 : 1)
                    .opacity(scattered ? 0 : 1)
                    .animation(calm ? nil : .easeOut(duration: 0.5), value: scattered)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                Circle()
                    .strokeBorder(Color.steady.textPrimary.opacity(0.16),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [5, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .rotationEffect(.degrees(angle))
                    .scaleEffect(scattered ? 1.5 : 1)
                    .opacity(scattered ? 0 : 1)
                    .animation(calm ? nil : .easeOut(duration: 0.5), value: scattered)
                    .accessibilityHidden(true)

                ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                    OrbitTargetButton(target: target, isHot: phase == .hot(index))
                        .offset(position(of: index, angle: angle, spread: scattered ? 1.9 : 1))
                        .scaleEffect(scattered ? 0.6 : 1)
                        .opacity(scattered ? 0 : 1)
                        .animation(calm ? nil : .spring(response: 0.55, dampingFraction: 0.8)
                            .delay(scattered ? Double(index) * 0.04 : 0.15 + Double(index) * 0.04), value: scattered)
                }

                pearl
            }
            .frame(width: side, height: side)
        }
        .sensoryFeedback(.selection, trigger: hotIndex)
        .sensoryFeedback(.success, trigger: opened)
    }

    private var pearl: some View {
        PearlView(size: pearlSize, state: pearlState)
            // Bubble squash along the direction of travel (rotate, stretch, rotate back).
            .rotationEffect(.radians(stretchAngle))
            .scaleEffect(x: 1 + stretch, y: 1 - stretch * 0.7)
            .rotationEffect(.radians(-stretchAngle))
            .scaleEffect(scattered ? 1.5 : 1)
            .animation(calm ? nil : .spring(response: 0.5, dampingFraction: 0.75), value: scattered)
            .offset(offset)
            .frame(width: pearlSize + 24, height: pearlSize + 24)
            .contentShape(Circle())
            .onGeometryChange(for: CGPoint.self) {
                let f = $0.frame(in: .global); return CGPoint(x: f.midX, y: f.midY)
            } action: { onPearlCenter($0) }
            .gesture(pearlGesture)
            .accessibilityElement()
            .accessibilityLabel(L10n.tr("pearl.label"))
            .accessibilityHint(L10n.tr("pearl.hint"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onPearlTap() }
            .accessibilityIdentifier("home.pearl")
            .zIndex(1)
    }

    // MARK: - Geometry

    private func orbitAngle(at date: Date) -> Double {
        if calm { return 0 }
        if let frozenAngle { return frozenAngle }
        let raw = date.timeIntervalSinceReferenceDate / Self.secondsPerTurn * 360
        return (raw + angleShift).truncatingRemainder(dividingBy: 360)
    }

    /// Target i sits at i × 90° from the top, clockwise, plus the slow orbit angle.
    private func position(of index: Int, angle: Double, spread: CGFloat = 1) -> CGSize {
        let a = (Double(index) * 90 - 90 + angle) * .pi / 180
        return CGSize(width: cos(a) * radius * spread, height: sin(a) * radius * spread)
    }

    private var hotIndex: Int? {
        if case .hot(let i) = phase { return i }
        return nil
    }

    private var pearlState: PearlView.State {
        switch phase {
        case .idle: return .idle
        case .dragging: return .dragging
        case .hot: return .hot
        }
    }

    // MARK: - Gesture

    private var pearlGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let distance = hypot(value.translation.width, value.translation.height)
                guard distance > 8 || dragging else { return }
                if !dragging {
                    dragging = true
                    frozenAngle = orbitAngle(at: Date())
                }
                let angle = frozenAngle ?? 0
                if calm {
                    offset = value.translation
                } else {
                    // Heavy: the pearl trails the finger on a soft spring.
                    withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                        offset = value.translation
                    }
                    let speed = hypot(value.velocity.width, value.velocity.height)
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
                        stretch = min(speed / 5000, 0.07)
                        if speed > 40 { stretchAngle = atan2(value.velocity.height, value.velocity.width) }
                    }
                }
                let newPhase = hotTarget(for: value.translation, angle: angle).map { OrbitPhase.hot($0) } ?? .dragging
                if newPhase != phase { phase = newPhase }
            }
            .onEnded { value in
                let moved = dragging
                let target = hotIndex
                returnHome()
                if !moved {
                    onPearlTap()
                } else if let target, targets.indices.contains(target) {
                    opened += 1
                    targets[target].action()
                }
            }
    }

    /// Hysteresis: a target becomes hot within 70 pt and stays hot until 100 pt.
    private func hotTarget(for point: CGSize, angle: Double) -> Int? {
        let distances = targets.indices.map { i -> (Int, CGFloat) in
            let p = position(of: i, angle: angle)
            return (i, hypot(p.width - point.width, p.height - point.height))
        }
        if let current = hotIndex, let d = distances.first(where: { $0.0 == current })?.1, d < Self.leaveHot {
            let closer = distances.first { $0.0 != current && $0.1 < Self.enterHot && $0.1 < d }
            return closer?.0 ?? current
        }
        return distances.filter { $0.1 < Self.enterHot }.min { $0.1 < $1.1 }?.0
    }

    private func returnHome() {
        if let frozenAngle {
            // Resume turning from where the orbit stopped.
            let raw = Date().timeIntervalSinceReferenceDate / Self.secondsPerTurn * 360
            angleShift = frozenAngle - raw
        }
        frozenAngle = nil
        dragging = false
        withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.68)) {
            offset = .zero
            stretch = 0
            phase = .idle
        }
    }
}

private struct OrbitTargetButton: View {
    let target: OrbitTarget
    let isHot: Bool

    var body: some View {
        Button(action: target.action) {
            VStack(spacing: 4) {
                Image.solar("\(target.icon)-bold-duotone")
                    .resizable()
                    .frame(width: 30, height: 30)
                    .foregroundStyle(Color.steady.accentStrong)
                    .frame(width: 66, height: 66)
                    .background(isHot ? Color.steady.accentSoft : Color.steady.surfacePrimary, in: Circle())
                    .overlay {
                        Circle().strokeBorder(isHot ? Color.steady.accentStrong : Color.steady.textPrimary.opacity(0.08),
                                              lineWidth: isHot ? 2 : 1)
                    }
                    .shadow(color: .black.opacity(0.14), radius: 9, y: 6)
                Text(target.title)
                    .font(TextRole.nunito(.bold, 15, .footnote))
                    .foregroundStyle(Color.steady.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(minWidth: 72, minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(target.title)
        .accessibilityIdentifier(target.accessibilityIdentifier)
    }
}


/// The next screen grows out of the pearl as a circle and shrinks back into it on close.
struct CircleReveal: ViewModifier, Animatable {
    var progress: CGFloat
    let center: CGPoint
    let startDiameter: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.mask {
            GeometryReader { geo in
                let frame = geo.frame(in: .global)
                let local = CGPoint(x: center.x - frame.minX, y: center.y - frame.minY)
                let far = [CGPoint.zero, CGPoint(x: geo.size.width, y: 0), CGPoint(x: 0, y: geo.size.height),
                           CGPoint(x: geo.size.width, y: geo.size.height)]
                    .map { hypot($0.x - local.x, $0.y - local.y) }.max() ?? 1000
                let d = startDiameter + (far * 2 + 40 - startDiameter) * progress
                Circle()
                    .frame(width: d, height: d)
                    .position(center == .zero ? CGPoint(x: geo.size.width / 2, y: geo.size.height / 2) : local)
            }
            .ignoresSafeArea()
        }
    }
}

extension AnyTransition {
    static func pearlReveal(center: CGPoint, startDiameter: CGFloat) -> AnyTransition {
        .modifier(active: CircleReveal(progress: 0, center: center, startDiameter: startDiameter),
                  identity: CircleReveal(progress: 1, center: center, startDiameter: startDiameter))
    }
}

/// Large text or VoiceOver: a small pearl and the targets as an editorial list (spec §3 `OrbitListFallback`).
struct OrbitListFallback: View {
    let targets: [OrbitTarget]
    var onPearlTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onPearlTap) {
                HStack(spacing: Spacing.sm) {
                    PearlView(size: 56)
                    Text(L10n.tr("pearl.fallback"))
                        .textRole(.listItem)
                        .foregroundStyle(Color.steady.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.pearl")
            .padding(.bottom, Spacing.m)
            ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                Button(action: target.action) {
                    HStack(spacing: Spacing.sm) {
                        Image.solar("\(target.icon)-bold-duotone")
                            .resizable()
                            .frame(width: 24, height: 24)
                            .foregroundStyle(Color.steady.accentStrong)
                            .accessibilityHidden(true)
                        Text(target.preview)
                            .textRole(.listItem)
                            .foregroundStyle(Color.steady.textPrimary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: Spacing.s)
                        Image.solar("alt-arrow-right-linear")
                            .resizable()
                            .frame(width: 18, height: 18)
                            .foregroundStyle(Color.steady.textSecondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, 13)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(target.preview)
                .accessibilityIdentifier(target.accessibilityIdentifier)
                if index < targets.count - 1 {
                    Rectangle().fill(Color.steady.textPrimary.opacity(0.12)).frame(height: 1)
                }
            }
        }
    }
}
