import SwiftUI

/// Tap the pearl on Start: "Let go of a thought" (Maks 2026-12-21). Write or dictate (keyboard mic) what is
/// spinning in your head, give it to the pearl, and it is drawn in and dissolves. Nothing is saved anywhere:
/// the text lives only in this view's state and is cleared on send and on close.
/// Reduce Motion / sensory mode: the text simply fades, the pearl does not pulse.
struct PearlReleaseView: View {
    let namespace: Namespace.ID
    var hapticsOn: Bool
    let onClose: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var thought = ""
    @State private var flying: String?
    @State private var flyingArrived = false
    @State private var pearlPulse = false
    @State private var released = false
    @State private var releases = 0
    @State private var pearlCenter: CGPoint = .zero
    @State private var fieldFrame: CGRect = .zero
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }
    private static let space = "pearlRelease"
    private var canRelease: Bool { !thought.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo],
                           startPoint: UnitPoint(x: 0.4, y: 0), endPoint: UnitPoint(x: 0.6, y: 1))
                .ignoresSafeArea()
                .onTapGesture { focused = false }

            VStack(spacing: 0) {
                HStack {
                    Button(L10n.tr("common.close"), action: close)
                        .buttonStyle(ChromeButtonStyle())
                        .accessibilityIdentifier("pearl.close")
                    Spacer()
                    DangerToolbarItem(identifier: "pearl.inDanger") {
                        env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                    }
                }
                .padding(.top, Spacing.s)

                Text(L10n.tr(released ? "pearl.release.done" : "pearl.release.title"))
                    .textRole(.screenTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .calmAnimation(Motion.gentle, value: released)
                    .padding(.top, Spacing.l)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(released ? "pearl.released" : "pearl.title")
                    .onTapGesture { focused = false }

                Spacer(minLength: Spacing.m)

                PearlView(size: focused ? 120 : 170)
                    .scaleEffect(pearlPulse ? 1.14 : 1)
                    .matchedGeometryEffect(id: "pearl", in: namespace, properties: .position, isSource: true)
                    .onGeometryChange(for: CGPoint.self) {
                        let f = $0.frame(in: .named(Self.space)); return CGPoint(x: f.midX, y: f.midY)
                    } action: { pearlCenter = $0 }
                    .calmAnimation(Motion.standard, value: focused)
                    .accessibilityHidden(true)

                Spacer(minLength: Spacing.m)

                Text(L10n.tr(released ? "pearl.release.again" : "pearl.release.hint"))
                    .font(TextRole.nunito(.medium, 15, .subheadline))
                    .foregroundStyle(Color.steady.textPrimary.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Spacing.sm)

                TextField(L10n.tr("pearl.release.placeholder"), text: $thought, axis: .vertical)
                    .lineLimit(2...5)
                    .font(TextRole.nunito(.regular, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .focused($focused)
                    .privacySensitive()
                    .padding(Spacing.m)
                    .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile, style: .continuous))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { fieldFrame = $0 }
                    .accessibilityIdentifier("pearl.thought")
                    .opacity(flying == nil ? 1 : 0.4)

                Button(action: release) {
                    Text(L10n.tr("pearl.release.button"))
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(!canRelease || flying != nil)
                .opacity(canRelease ? 1 : 0.5)
                .padding(.top, Spacing.sm)
                .padding(.bottom, Spacing.m)
                .accessibilityIdentifier("pearl.release")
            }
            .padding(.horizontal, Spacing.margin)

            if let flying {
                Text(flying)
                    .font(TextRole.nunito(.regular, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .lineLimit(5)
                    .padding(Spacing.m)
                    .frame(width: max(fieldFrame.width, 1))
                    .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile, style: .continuous))
                    .scaleEffect(flyingArrived ? 0.05 : 1)
                    .blur(radius: flyingArrived ? 8 : 0)
                    .opacity(flyingArrived ? 0 : 1)
                    .position(flyingArrived || calm ? pearlCenter : CGPoint(x: fieldFrame.midX, y: fieldFrame.midY))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .coordinateSpace(.named(Self.space))
        .sensoryFeedback(trigger: releases) { _, _ in hapticsOn ? .success : nil }
    }

    private func release() {
        guard canRelease else { return }
        focused = false
        flying = thought
        thought = ""
        flyingArrived = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(30))
            withAnimation(calm ? .easeOut(duration: 0.6) : .easeIn(duration: 1.1)) { flyingArrived = true }
            try? await Task.sleep(for: .milliseconds(calm ? 600 : 1000))
            releases += 1
            if !calm {
                withAnimation(.easeOut(duration: 0.35)) { pearlPulse = true }
                try? await Task.sleep(for: .milliseconds(350))
                withAnimation(.easeInOut(duration: 0.9)) { pearlPulse = false }
            }
            flying = nil
            released = true
        }
    }

    private func close() {
        thought = ""
        flying = nil
        onClose()
    }
}
