import SwiftUI

/// Tap the pearl on Start: a quiet room (Maks 2026-12-21). The pearl moves to the middle of a full-screen
/// honey stage. Nothing to do here. You can just look, or squish, pull and tap it like a fidget toy: it
/// squashes under the finger, follows a little and springs back, and taps send soft ripples.
/// No timer, no goal. Ambient sound comes when the sound pack lands (S3-4).
/// Reduce Motion / sensory mode: no colour drift, no ripples, the pearl still squashes without springing.
struct PearlRoomView: View {
    let namespace: Namespace.ID
    var hapticsOn: Bool
    let onClose: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var pull: CGSize = .zero
    @State private var pressed = false
    @State private var ripples: [Ripple] = []
    @State private var touches = 0
    @State private var releases = 0

    private var calm: Bool { reduceMotion || sensoryMode }
    private let pearlSize: CGFloat = 220

    private struct Ripple: Identifiable {
        let id = UUID()
        let point: CGPoint
        var grown = false
    }

    var body: some View {
        ZStack {
            stage
                .overlay {
                    ForEach(ripples) { ripple in
                        Circle()
                            .strokeBorder(Color.steady.pearl1.opacity(ripple.grown ? 0 : 0.9), lineWidth: 2)
                            .frame(width: ripple.grown ? 260 : 20, height: ripple.grown ? 260 : 20)
                            .position(ripple.point)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { addRipple(at: $0) }

            VStack(spacing: 0) {
                HStack {
                    Button(L10n.tr("common.close"), action: onClose)
                        .buttonStyle(ChromeButtonStyle())
                        .accessibilityIdentifier("pearl.close")
                    Spacer()
                    DangerToolbarItem(identifier: "pearl.inDanger") {
                        env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                    }
                }
                .padding(.horizontal, Spacing.margin)
                .padding(.top, Spacing.s)

                Text(L10n.tr("pearl.room.title"))
                    .textRole(.screenTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, Spacing.xl)
                    .padding(.horizontal, Spacing.margin)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                pearl

                Spacer()

                Text(L10n.tr("pearl.room.hint"))
                    .font(TextRole.nunito(.medium, 15, .subheadline))
                    .foregroundStyle(Color.steady.textPrimary.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.margin)
                    .padding(.bottom, Spacing.xl)
                    .accessibilityHidden(true)
            }
        }
        .sensoryFeedback(trigger: touches) { _, _ in hapticsOn ? .impact(flexibility: .soft, intensity: 0.5) : nil }
        .sensoryFeedback(trigger: releases) { _, _ in hapticsOn ? .impact(flexibility: .solid, intensity: 0.35) : nil }
    }

    // MARK: - Stage

    @ViewBuilder
    private var stage: some View {
        if calm {
            LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        } else {
            TimelineView(.animation(minimumInterval: 1 / 20)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                let drift = Float(sin(t / 9) * 0.12)
                MeshGradient(width: 3, height: 3, points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5 + drift], [0.5 - drift, 0.5 + drift / 2], [1, 0.5 - drift],
                    [0, 1], [0.5, 1], [1, 1],
                ], colors: [
                    Color.steady.stageFrom, Color.steady.accentSoft, Color.steady.stageFrom,
                    Color.steady.accentSoft, Color.steady.stageFrom, Color.steady.stageTo,
                    Color.steady.stageTo, Color.steady.stageFrom, Color.steady.stageTo,
                ])
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Pearl

    private var pearl: some View {
        let stretch = min(hypot(pull.width, pull.height) / 400, 0.12)
        return PearlView(size: pearlSize)
            .scaleEffect(x: pressed ? 1.08 + stretch : 1 + stretch, y: pressed ? 0.92 - stretch / 2 : 1 - stretch / 2)
            .offset(x: pull.width * 0.35, y: pull.height * 0.35)
            .matchedGeometryEffect(id: "pearl", in: namespace, properties: .position, isSource: true)
            .frame(width: pearlSize + 60, height: pearlSize + 60)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !pressed {
                            touches += 1
                            withAnimation(calm ? nil : .spring(response: 0.25, dampingFraction: 0.6)) { pressed = true }
                        }
                        pull = value.translation
                    }
                    .onEnded { _ in
                        releases += 1
                        withAnimation(calm ? nil : .spring(response: 0.45, dampingFraction: 0.45)) {
                            pressed = false
                            pull = .zero
                        }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(L10n.tr("pearl.label"))
            .accessibilityHint(L10n.tr("pearl.room.a11y"))
            .accessibilityAction { releases += 1 }
    }

    private func addRipple(at point: CGPoint) {
        touches += 1
        guard !calm else { return }
        let ripple = Ripple(point: point)
        ripples.append(ripple)
        withAnimation(.easeOut(duration: 1.6)) {
            if let i = ripples.firstIndex(where: { $0.id == ripple.id }) { ripples[i].grown = true }
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.7))
            ripples.removeAll { $0.id == ripple.id }
        }
    }
}
