import SwiftUI

/// One place the pearl can go (spec §3 `OrbitTarget`).
struct OrbitTarget: Identifiable {
    let id: String
    /// Solar icon base name, e.g. "wind"; drawn as Bold Duotone.
    let icon: String
    let title: String
    /// Shown as the screen title while the pearl hovers over it, e.g. "Oddech · 2 min".
    let preview: String
    let accessibilityIdentifier: String
    let action: () -> Void
}

/// What the orbit is doing, so the screen can change its title and hint.
enum OrbitPhase: Equatable {
    case idle
    case dragging
    case hot(Int)
    case breathing(inhale: Bool)
}

/// Pearl in the centre with up to 4 targets on a dashed circle (top, right, bottom, left).
/// Drag the pearl onto a target to open it, tap a target to open it, hold the pearl to breathe.
/// Every gesture has a button: targets are plain buttons, the pearl has accessibility actions.
struct OrbitView: View {
    let targets: [OrbitTarget]
    @Binding var phase: OrbitPhase
    var radius: CGFloat = 112
    var pearlSize: CGFloat = 104
    var onBreatheAction: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var offset: CGSize = .zero
    @State private var pressing = false
    @State private var holdTask: Task<Void, Never>?
    @State private var opened = 0

    private var side: CGFloat { radius * 2 + 96 }

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.steady.textPrimary.opacity(0.16),
                              style: StrokeStyle(lineWidth: 1.5, dash: [5, 6]))
                .frame(width: radius * 2, height: radius * 2)
                .accessibilityHidden(true)

            ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                OrbitTargetButton(target: target, isHot: phase == .hot(index))
                    .offset(position(of: index))
            }

            PearlView(size: pearlSize, state: pearlState)
                .offset(offset)
                .frame(width: pearlSize + 24, height: pearlSize + 24)
                .contentShape(Circle())
                .highPriorityGesture(pearlGesture)
                .accessibilityElement()
                .accessibilityLabel(L10n.tr("pearl.label"))
                .accessibilityHint(L10n.tr("pearl.hint"))
                .accessibilityAddTraits(.allowsDirectInteraction)
                .accessibilityAction(named: L10n.tr("pearl.action.breathe"), onBreatheAction)
                .accessibilityIdentifier("home.pearl")
                .zIndex(1)
        }
        .frame(width: side, height: side)
        .sensoryFeedback(.selection, trigger: hotIndex)
        .sensoryFeedback(.success, trigger: opened)
        .onDisappear { endHold() }
    }

    // MARK: - Geometry

    /// Target i sits at angle i × 90° starting from the top, clockwise.
    private func position(of index: Int) -> CGSize {
        let angle = (Double(index) * 90 - 90) * .pi / 180
        return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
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
        case .breathing(let inhale): return inhale ? .inhale : .exhale
        }
    }

    // MARK: - Gesture

    private var pearlGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !pressing {
                    pressing = true
                    startHold()
                }
                let distance = hypot(value.translation.width, value.translation.height)
                if case .breathing = phase { return }
                guard distance > 8 || phase != .idle else { return }
                holdTask?.cancel()
                offset = value.translation
                phase = nearestTarget(to: value.translation).map { .hot($0) } ?? .dragging
            }
            .onEnded { _ in
                let target = hotIndex
                endHold()
                if let target, targets.indices.contains(target) {
                    opened += 1
                    targets[target].action()
                }
                returnHome()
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
        let animation: Animation? = (reduceMotion || sensoryMode) ? nil : .spring(response: 0.5, dampingFraction: 0.85)
        withAnimation(animation) {
            offset = .zero
            phase = .idle
        }
    }

    /// Hold still for a moment and the pearl starts breathing: in 4 s, out 6 s, until released.
    private func startHold() {
        holdTask?.cancel()
        holdTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            while !Task.isCancelled {
                phase = .breathing(inhale: true)
                try? await Task.sleep(for: .seconds(Tokens.Motion.inhale))
                guard !Task.isCancelled else { break }
                phase = .breathing(inhale: false)
                try? await Task.sleep(for: .seconds(Tokens.Motion.exhale))
            }
        }
    }

    private func endHold() {
        pressing = false
        holdTask?.cancel()
        holdTask = nil
    }
}

/// 52 pt white circle with a Solar Bold Duotone icon and a label; 64 pt hit area.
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

/// Large text or VoiceOver: a small pearl and the targets as an editorial list (spec §3 `OrbitListFallback`).
struct OrbitListFallback: View {
    let targets: [OrbitTarget]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PearlView(size: 56)
                .frame(maxWidth: .infinity, alignment: .leading)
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
