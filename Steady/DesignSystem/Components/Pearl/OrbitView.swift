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
/// Pearl in the centre, targets on a dashed circle that turns very slowly (one turn in 3 minutes).
/// Tap a target to open it, or drag the pearl onto a target and let go. Tap the pearl itself to get
/// a random mini activity. The pearl is heavy: it trails the finger on a soft spring and squashes along the
/// direction of movement like a bubble, wobbling back when released. Hot targets use hysteresis so the
/// pearl does not flicker on the edge. When it opens (`scattered`), the targets fly outward and the pearl swells.
/// Reduce Motion / sensory mode: no turning, no wobble, the pearl follows the finger directly.
struct OrbitView: View {
    let targets: [OrbitTarget]
    @Binding var phase: OrbitPhase
    var radius: CGFloat = 132
    var pearlSize: CGFloat = 128
    var scattered: Bool = false
    /// The pearl grows while the targets are away. Not under a mini activity: its last screen holds a pearl in
    /// exactly this place and size, and closing it must not show a second one.
    var swells: Bool = false
    var onPearlTap: () -> Void
    /// The pearl's centre in global coordinates, for the circle reveal.
    var onPearlCenter: (CGPoint) -> Void = { _ in }
    /// The target being opened right now: the pearl flies into it, it swells and the rest fly away.
    var launchingIndex: Int? = nil
    /// A target was chosen (tap or pearl dropped on it), with its centre in global coordinates.
    /// The screen plays the transition and then calls the target's action.
    var onLaunch: (Int, CGPoint) -> Void = { _, _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.ambientPaused) private var ambientPaused
    @Environment(\.lowPower) private var lowPower
    @State private var offset: CGSize = .zero
    @State private var stretch: CGFloat = 0
    @State private var stretchAngle: Double = 0
    @State private var dragging = false
    /// Orbit angle frozen while dragging, so targets don't slide away under the pearl.
    @State private var frozenAngle: Double?
    @State private var angleShift: Double = 0
    @State private var opened = 0
    @State private var center: CGPoint = .zero

    private var calm: Bool { reduceMotion || sensoryMode }
    private var still: Bool { calm || ambientPaused || frozenAngle != nil || scattered || launchingIndex != nil }
    private var side: CGFloat { radius * 2 + 84 }
    private static let secondsPerTurn = 180.0
    private static let enterHot: CGFloat = 70
    private static let leaveHot: CGFloat = 100

    var body: some View {
        TimelineView(.animation(minimumInterval: Motion.ambientFrame(lowPower: lowPower), paused: still)) { context in
            let angle = orbitAngle(at: context.date)
            let away = scattered || launchingIndex != nil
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
                    .scaleEffect(away ? 1.4 : 1)
                    .opacity(away ? 0 : 1)
                    .animation(calm ? nil : .easeOut(duration: 0.5), value: away)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                Circle()
                    .strokeBorder(Color.steady.textPrimary.opacity(0.16),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [5, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .rotationEffect(.degrees(angle))
                    .scaleEffect(away ? 1.5 : 1)
                    .opacity(away ? 0 : 1)
                    .animation(calm ? nil : .easeOut(duration: 0.5), value: away)
                    .accessibilityHidden(true)

                ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                    let chosen = launchingIndex == index
                    let flee = scattered || (launchingIndex != nil && !chosen)
                    OrbitTargetButton(target: target, isHot: phase == .hot(index)) { launch(index) }
                        .scaleEffect(chosen ? 1.22 : 1)
                        .animation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.55), value: chosen)
                        .offset(position(of: index, angle: angle, spread: flee ? 1.9 : 1))
                        .scaleEffect(flee ? 0.6 : 1)
                        .opacity(flee ? 0 : 1)
                        .animation(calm ? nil : .spring(response: 0.55, dampingFraction: 0.8)
                            .delay(flee ? Double(index) * 0.04 : 0.15 + Double(index) * 0.04), value: flee)
                        .zIndex(chosen ? 2 : 0)
                }

                pearl
            }
            .frame(width: side, height: side)
        }
        .sensoryFeedback(.selection, trigger: hotIndex)
        .sensoryFeedback(.success, trigger: opened)
        .onChange(of: launchingIndex) { old, new in
            // Back from the opened screen: put the pearl home and let the orbit turn again, without animation.
            guard old != nil, new == nil else { return }
            resumeOrbit()
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) {
                offset = .zero
                stretch = 0
                phase = .idle
            }
        }
    }

    /// Open target `index`: freeze the orbit, send the pearl into the target, tell the screen where it is.
    private func launch(_ index: Int) {
        guard launchingIndex == nil, !scattered, targets.indices.contains(index) else { return }
        let angle = frozenAngle ?? orbitAngle(at: Date())
        let p = position(of: index, angle: angle)
        let point = CGPoint(x: center.x + p.width, y: center.y + p.height)
        opened += 1
        if calm {
            returnHome()
            onLaunch(index, point)
            return
        }
        frozenAngle = angle
        dragging = false
        phase = .hot(index)
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            offset = p
            stretch = 0
        }
        onLaunch(index, point)
    }

    private var pearl: some View {
        PearlView(size: pearlSize, state: pearlState)
            // Bubble squash along the direction of travel (rotate, stretch, rotate back).
            .rotationEffect(.radians(stretchAngle))
            .scaleEffect(x: 1 + stretch, y: 1 - stretch * 0.7)
            .rotationEffect(.radians(-stretchAngle))
            .scaleEffect(swells ? 1.5 : 1)
            .animation(calm ? nil : .spring(response: 0.5, dampingFraction: 0.75), value: swells)
            // Opening a target: the pearl dives into it and is absorbed.
            .scaleEffect(launchingIndex != nil ? 0.3 : 1)
            .opacity(launchingIndex != nil ? 0 : 1)
            .animation(calm ? nil : .easeIn(duration: 0.3).delay(0.12), value: launchingIndex)
            .offset(offset)
            .frame(width: pearlSize + 24, height: pearlSize + 24)
            .contentShape(Circle())
            .onGeometryChange(for: CGPoint.self) {
                let f = $0.frame(in: .global); return CGPoint(x: f.midX, y: f.midY)
            } action: { center = $0; onPearlCenter($0) }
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

    /// Targets are spread evenly from the top, clockwise, plus the slow orbit angle.
    private func position(of index: Int, angle: Double, spread: CGFloat = 1) -> CGSize {
        let a = (Double(index) * 360 / Double(max(targets.count, 1)) - 90 + angle) * .pi / 180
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
                if moved, let target = hotIndex, targets.indices.contains(target) {
                    launch(target)
                    return
                }
                returnHome()
                if !moved { onPearlTap() }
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

    private func resumeOrbit() {
        if let frozenAngle {
            // Resume turning from where the orbit stopped.
            let raw = Date().timeIntervalSinceReferenceDate / Self.secondsPerTurn * 360
            angleShift = frozenAngle - raw
        }
        frozenAngle = nil
    }

    private func returnHome() {
        resumeOrbit()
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
    let onTap: () -> Void
    private static let labelHeight: CGFloat = 40

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                // As tall as the label, so the circle itself sits exactly on the orbit.
                Color.clear.frame(width: 1, height: Self.labelHeight)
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
                    .contentShape(Circle())
                Text(target.title)
                    .font(TextRole.nunito(.bold, 15, .footnote))
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(width: 92)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: Self.labelHeight, alignment: .top)
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(target.title)
        .accessibilityIdentifier(target.accessibilityIdentifier)
    }
}


/// Opening a Start target (Maks 2026-12-21: a transition for each button). The honey stage floods the
/// screen as a circle from the chosen button, and the button's icon plays its own short gesture in the
/// middle: breath ripples out in waves, check-in wobbles like a nod, the plan's shield pulses, the toolkit
/// tiles turn and unfold. Then the next screen opens over it. Not used under Reduce Motion / sensory mode.
struct OrbitLaunchFlood: View {
    let target: OrbitTarget
    let center: CGPoint
    @State private var progress: CGFloat = 0
    @State private var shown = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo], startPoint: .top, endPoint: .bottom)
            VStack(spacing: Spacing.m) {
                LaunchGlyph(kind: target.id, icon: target.icon, play: shown)
                Text(target.title)
                    .font(TextRole.pally(.bold, 30, .title))
                    .foregroundStyle(Color.steady.textPrimary)
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown ? 0 : 14)
            }
        }
        .ignoresSafeArea()
        .modifier(CircleReveal(progress: progress, center: center, startDiameter: 66))
        .contentShape(Rectangle())
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeIn(duration: 0.45).delay(0.1)) { progress = 1 }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(0.22)) { shown = true }
        }
    }
}

private struct LaunchGlyph: View {
    let kind: String
    let icon: String
    let play: Bool

    var body: some View {
        ZStack {
            if kind == "breath" {
                // Three slow waves, like an exhale.
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(Color.steady.accentStrong.opacity(0.35), lineWidth: 2)
                        .frame(width: 120, height: 120)
                        .scaleEffect(play ? 2.3 : 0.9)
                        .opacity(play ? 0 : 0.9)
                        .animation(.easeOut(duration: 1.2).delay(Double(i) * 0.2), value: play)
                }
            }
            if kind == "plan" {
                // One firm pulse behind the shield.
                Circle()
                    .fill(Color.steady.accentFill.opacity(0.55))
                    .frame(width: 120, height: 120)
                    .scaleEffect(play ? 1.9 : 1)
                    .opacity(play ? 0 : 1)
                    .animation(.easeOut(duration: 0.7).delay(0.1), value: play)
            }
            Image.solar("\(icon)-bold-duotone")
                .resizable()
                .frame(width: 54, height: 54)
                .foregroundStyle(Color.steady.accentStrong)
                .keyframeAnimator(initialValue: 0.0, trigger: play) { content, angle in
                    content.rotationEffect(.degrees(angle))
                } keyframes: { _ in
                    KeyframeTrack {
                        CubicKeyframe(turns[0], duration: 0.14)
                        CubicKeyframe(turns[1], duration: 0.16)
                        CubicKeyframe(turns[2], duration: 0.14)
                        SpringKeyframe(turns[3], duration: 0.3)
                    }
                }
                .frame(width: 120, height: 120)
                .background(Color.steady.surfacePrimary, in: Circle())
                .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
                .scaleEffect(play ? 1 : 0.55)
                .animation(.spring(response: kind == "plan" ? 0.35 : 0.5,
                                   dampingFraction: kind == "plan" ? 0.45 : 0.7), value: play)
        }
        .frame(width: 160, height: 160)
    }

    /// Icon rotation keyframes: check-in nods (wobble and settle), the feather sways, the toolkit tiles turn a quarter and click in.
    private var turns: [Double] {
        switch kind {
        case "checkin": return [-16, 13, -6, 0]
        case "toolkit": return [40, 82, 96, 90]
        // A feather swaying on its way down.
        case "release": return [-22, 16, -8, 0]
        default: return [0, 0, 0, 0]
        }
    }
}

/// The next screen grows out of the pearl as a circle and shrinks back into it on close.
struct CircleReveal: ViewModifier, Animatable {
    var progress: CGFloat
    let center: CGPoint
    let startDiameter: CGFloat
    /// The circle starts as the pearl itself and ends as it, so there is no seam between the two.
    var hasPearl = false

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.overlay {
            if hasPearl, progress < 0.5 {
                GeometryReader { geo in
                    let frame = geo.frame(in: .global)
                    PearlView(size: startDiameter)
                        .position(x: center.x - frame.minX, y: center.y - frame.minY)
                }
                .opacity(Double(1 - progress * 2))
                .allowsHitTesting(false)
            }
        }
        .mask {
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
    static func pearlReveal(center: CGPoint, startDiameter: CGFloat, hasPearl: Bool = false) -> AnyTransition {
        .modifier(active: CircleReveal(progress: 0, center: center, startDiameter: startDiameter, hasPearl: hasPearl),
                  identity: CircleReveal(progress: 1, center: center, startDiameter: startDiameter, hasPearl: hasPearl))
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
