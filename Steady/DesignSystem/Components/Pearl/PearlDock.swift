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

/// Start (spec §4.1, revised by Maks 2026-12-21): the pearl on top, real buttons below in a 2×2 grid.
/// Tap a button to open it, or drag the pearl onto a button and let go. Tap the pearl itself to open
/// the full-screen pearl. Every gesture has a button: the tiles are plain buttons, the pearl has an
/// accessibility action.
struct PearlDock: View {
    let targets: [OrbitTarget]
    @Binding var phase: OrbitPhase
    var pearlSize: CGFloat = 132
    var pearlNamespace: Namespace.ID
    var pearlHidden: Bool = false
    var onPearlTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var offset: CGSize = .zero
    @State private var tileFrames: [Int: CGRect] = [:]
    @State private var pearlCenter: CGPoint = .zero
    @State private var opened = 0

    private static let space = "pearlDock"

    var body: some View {
        VStack(spacing: Spacing.xl) {
            pearl
            LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.sm), GridItem(.flexible(), spacing: Spacing.sm)],
                      spacing: Spacing.sm) {
                ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                    PearlTile(target: target, isHot: phase == .hot(index))
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                            tileFrames[index] = $0
                        }
                }
            }
            .zIndex(0)
        }
        .coordinateSpace(.named(Self.space))
        .sensoryFeedback(.selection, trigger: hotIndex)
        .sensoryFeedback(.success, trigger: opened)
    }

    private var pearl: some View {
        PearlView(size: pearlSize, state: pearlState)
            .matchedGeometryEffect(id: "pearl", in: pearlNamespace, isSource: !pearlHidden)
            .opacity(pearlHidden ? 0 : 1)
            .offset(offset)
            .frame(width: pearlSize + 32, height: pearlSize + 32)
            .contentShape(Circle())
            .onGeometryChange(for: CGPoint.self) {
                let f = $0.frame(in: .named(Self.space)); return CGPoint(x: f.midX, y: f.midY)
            } action: { pearlCenter = $0 }
            .gesture(pearlGesture)
            .accessibilityElement()
            .accessibilityLabel(L10n.tr("pearl.label"))
            .accessibilityHint(L10n.tr("pearl.hint"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onPearlTap() }
            .accessibilityIdentifier("home.pearl")
            .zIndex(1)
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
                let point = CGPoint(x: pearlCenter.x + value.translation.width,
                                    y: pearlCenter.y + value.translation.height)
                let hit = tileFrames.first { $0.value.insetBy(dx: -12, dy: -12).contains(point) }?.key
                phase = hit.map { .hot($0) } ?? .dragging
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

    private func returnHome() {
        let animation: Animation? = (reduceMotion || sensoryMode) ? nil : .spring(response: 0.5, dampingFraction: 0.85)
        withAnimation(animation) {
            offset = .zero
            phase = .idle
        }
    }
}

/// One Start button: white tile, Solar Bold Duotone icon on a soft square, name and a short "what/how long".
private struct PearlTile: View {
    let target: OrbitTarget
    let isHot: Bool

    var body: some View {
        Button(action: target.action) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                Image.solar("\(target.icon)-bold-duotone")
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.steady.accentStrong)
                    .frame(width: 44, height: 44)
                    .background(Color.steady.accentSoft, in: RoundedRectangle(cornerRadius: Tokens.Radius.iconTile, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(target.title)
                        .textRole(.listItem)
                        .foregroundStyle(Color.steady.textPrimary)
                    Text(target.detail)
                        .font(TextRole.nunito(.medium, 13, .footnote))
                        .foregroundStyle(Color.steady.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Spacing.m)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .background(isHot ? Color.steady.accentSoft : Color.steady.surfacePrimary,
                        in: RoundedRectangle(cornerRadius: Tokens.Radius.card - 6, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Tokens.Radius.card - 6, style: .continuous)
                    .strokeBorder(isHot ? Color.steady.accentStrong : Color.steady.textPrimary.opacity(0.08),
                                  lineWidth: isHot ? 2 : 1)
            }
            .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
            .scaleEffect(isHot ? 1.03 : 1)
            .calmAnimation(Motion.quick, value: isHot)
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Radius.card - 6, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(target.preview)
        .accessibilityIdentifier(target.accessibilityIdentifier)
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
