import SwiftUI

/// Tap the pearl on Start: it moves to the middle of a full-screen honey stage and breathes with you
/// (inhale / exhale from the user's pace, 6 cycles ≈ 1 min). Close any time; SOS stays top right.
/// Reduce Motion / sensory mode: the pearl stays still, the words and the counter carry the rhythm.
struct PearlBreathView: View {
    let namespace: Namespace.ID
    let pattern: BreathingPattern
    var hapticsOn: Bool
    let onClose: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var phase: BreathingPattern.Phase = .exhale
    @State private var cycle = 0
    @State private var scale: CGFloat = 0.9
    @State private var finished = false
    @State private var started = false

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo],
                           startPoint: UnitPoint(x: 0.4, y: 0), endPoint: UnitPoint(x: 0.6, y: 1))
                .ignoresSafeArea()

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

                Spacer(minLength: Spacing.l)

                PearlView(size: 200)
                    .scaleEffect(calm ? 1 : scale)
                    .matchedGeometryEffect(id: "pearl", in: namespace, properties: .position, isSource: true)
                    .frame(height: 280)
                    .accessibilityHidden(true)

                VStack(spacing: Spacing.s) {
                    Text(finished ? L10n.tr("pearl.breath.done") : (started ? phase.instruction : L10n.tr("pearl.breath.ready")))
                        .textRole(.display)
                        .foregroundStyle(Color.steady.textPrimary)
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)
                        .calmAnimation(Motion.gentle, value: phase)
                        .accessibilityIdentifier("pearl.phase")
                    Text(finished ? L10n.tr("pearl.breath.doneHint")
                                  : L10n.f("pearl.breath.count", String(min(cycle + 1, pattern.cycles)), String(pattern.cycles)))
                        .textRole(.caption)
                        .foregroundStyle(Color.steady.textPrimary.opacity(0.8))
                        .monospacedDigit()
                }
                .padding(.top, Spacing.l)
                .padding(.horizontal, Spacing.margin)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.updatesFrequently)

                Spacer(minLength: Spacing.l)

                Button(action: onClose) {
                    Text(L10n.tr(finished ? "pearl.breath.back" : "pearl.breath.enough"))
                }
                .buttonStyle(PillButtonStyle(kind: finished ? .primary : .ghost))
                .accessibilityIdentifier("pearl.finish")
                .padding(.horizontal, Spacing.margin)
                .padding(.bottom, Spacing.l)
            }
        }
        .task { await run() }
    }

    private func run() async {
        try? await Task.sleep(for: .milliseconds(600))
        started = true
        for c in 0..<pattern.cycles {
            cycle = c
            for item in pattern.phases {
                guard !Task.isCancelled else { return }
                phase = item.phase
                if hapticsOn { env.haptics.play(.breath(item.phase, duration: item.length)) }
                if !calm {
                    withAnimation(.easeInOut(duration: item.length)) {
                        switch item.phase {
                        case .inhale, .holdIn: scale = 1.18
                        case .exhale, .holdOut: scale = 0.86
                        }
                    }
                }
                try? await Task.sleep(for: .seconds(item.length))
            }
        }
        guard !Task.isCancelled else { return }
        finished = true
        if hapticsOn { env.haptics.play(.tap) }
        withAnimation(calm ? nil : .easeInOut(duration: 1)) { scale = 1 }
    }
}
