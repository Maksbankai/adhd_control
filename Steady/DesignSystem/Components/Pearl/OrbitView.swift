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
/// Pearl in the centre, 4 targets on a dashed circle (top, right, bottom, left).
/// Tap a target to open it, or drag the pearl onto a target and let go. Tap the pearl itself to open
/// "Let go of a thought". When it opens (`scattered`), the targets fly outward and the pearl swells,
/// while the next screen grows out of the pearl as a circle (see `CircleReveal`).
struct OrbitView: View {
    let targets: [OrbitTarget]
    @Binding var phase: OrbitPhase
    var radius: CGFloat = 112
    var pearlSize: CGFloat = 104
    var scattered: Bool = false
    var onPearlTap: () -> Void
    /// The pearl's centre in global coordinates, for the circle reveal.
    var onPearlCenter: (CGPoint) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var offset: CGSize = .zero
    @State private var opened = 0

    private var calm: Bool { reduceMotion || sensoryMode }
    private var side: CGFloat { radius * 2 + 96 }

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.steady.textPrimary.opacity(0.16),
                              style: StrokeStyle(lineWidth: 1.5, dash: [5, 6]))
                .frame(width: radius * 2, height: radius * 2)
                .scaleEffect(scattered ? 1.5 : 1)
                .opacity(scattered ? 0 : 1)
                .animation(calm ? nil : .easeOut(duration: 0.5), value: scattered)
                .accessibilityHidden(true)

            ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                OrbitTargetButton(target: target, isHot: phase == .hot(index))
                    .offset(position(of: index, spread: scattered ? 1.9 : 1))
                    .scaleEffect(scattered ? 0.6 : 1)
                    .opacity(scattered ? 0 : 1)
                    .animation(calm ? nil : .spring(response: 0.55, dampingFraction: 0.8)
                        .delay(scattered ? Double(index) * 0.04 : 0.15 + Double(index) * 0.04), value: scattered)
            }

            PearlView(size: pearlSize, state: pearlState)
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
        .frame(width: side, height: side)
        .sensoryFeedback(.selection, trigger: hotIndex)
        .sensoryFeedback(.success, trigger: opened)
    }

    /// Target i sits at angle i × 90° starting from the top, clockwise.
    private func position(of index: Int, spread: CGFloat = 1) -> CGSize {
        let angle = (Double(index) * 90 - 90) * .pi / 180
        return CGSize(width: cos(angle) * radius * spread, height: sin(angle) * radius * spread)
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

    private var pearlGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let distance = hypot(value.translation.width, value.translation.height)
                guard distance > 8 || phase != .idle else { return }
                offset = value.translation
                phase = nearestTarget(to: value.translation).map { .hot($0) } ?? .dragging
            }
            .onEnded { value in
                let moved = hypot(value.translation.width, value.translation.height) > 8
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

    private func nearestTarget(to point: CGSize) -> Int? {
        targets.indices
            .map { ($0, hypot(position(of: $0).width - point.width, position(of: $0).height - point.height)) }
            .filter { $0.1 < 80 }
            .min { $0.1 < $1.1 }?
            .0
    }

    private func returnHome() {
        withAnimation(calm ? nil : .spring(response: 0.5, dampingFraction: 0.85)) {
            offset = .zero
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
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.steady.accentStrong)
                    .frame(width: 52, height: 52)
                    .background(isHot ? Color.steady.accentSoft : Color.steady.surfacePrimary, in: Circle())
                    .overlay {
                        Circle().strokeBorder(isHot ? Color.steady.accentStrong : Color.steady.textPrimary.opacity(0.08),
                                              lineWidth: isHot ? 2 : 1)
                    }
                    .shadow(color: .black.opacity(0.14), radius: 9, y: 6)
                Text(target.title)
                    .font(TextRole.nunito(.bold, 14, .footnote))
                    .foregroundStyle(Color.steady.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(minWidth: 64, minHeight: 64)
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
