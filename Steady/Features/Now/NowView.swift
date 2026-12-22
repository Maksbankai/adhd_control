import SwiftData
import SwiftUI

/// The first screen: a thread to fidget with and one button. Nothing to read, nothing to choose.
struct NowView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @State private var nudgeDismissed = false

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.nowPath) {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        HStack(alignment: .top, spacing: Space.m) {
                            Text(L10n.tr("now.title"))
                                .type(.title)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityAddTraits(.isHeader)
                            RoundIconButton(icon: "settings-linear", label: L10n.tr("home.dest.settings"),
                                            identifier: "home.settings") { router.nowPath = [.settings] }
                        }
                        if let warning = env.storeWarning {
                            Text(warning)
                                .type(.small)
                                .padding(Space.l)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.veil, in: RoundedRectangle(cornerRadius: Corner.small, style: .continuous))
                        }
                        FidgetThread()
                            .frame(minHeight: 240, maxHeight: .infinity)
                            .padding(.horizontal, -Space.margin)
                        if showNudge { nudge }
                        Button(L10n.tr("home.emergency.label")) {
                            env.router.present(.emergency(EmergencyViewModel.make(context: context, env: env)))
                        }
                        .buttonStyle(MainButtonStyle())
                        .accessibilityHint(L10n.tr("home.emergency.hint"))
                        .accessibilityIdentifier("home.emergency")
                    }
                    .padding(.horizontal, Space.margin)
                    .padding(.top, Space.xl)
                    .padding(.bottom, Space.bottomBar)
                    .frame(minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background(Color.lab.sky.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: NowRoute.self) { route in
                switch route {
                case .settings: SettingsView()
                }
            }
        }
    }

    /// Repeated danger answers or strong endings: a soft pointer to the safety plan [CR thresholds].
    private var showNudge: Bool {
        guard !nudgeDismissed else { return false }
        let recent = sessions.prefix(20).map {
            SafetyNudgePolicy.SessionSummary(startedAt: $0.startedAt, dangerAnswer: $0.dangerAnswer,
                                             finalIntensity: $0.finalIntensity)
        }
        return SafetyNudgePolicy.shouldNudge(Array(recent), now: Date())
    }

    private var nudge: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(L10n.tr("home.nudge.text")).type(.body).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Space.s) {
                Button(L10n.tr("home.nudge.link")) { env.router.navigate(.safety) }
                    .buttonStyle(QuietButtonStyle(wide: true, fill: .lab.mist))
                    .accessibilityIdentifier("home.nudge.open")
                Button(L10n.tr("common.notNow")) { nudgeDismissed = true }
                    .buttonStyle(TextButtonStyle())
            }
        }
        .padding(Space.l)
        .background(Color.veil, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
    }
}

/// Something for restless fingers. Sliding along the knot loosens it loop by loop with small ticks;
/// left alone, it slowly gathers again. It does nothing else, so it can't be done wrong.
struct FidgetThread: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.isStill) private var isStill
    @Environment(\.isTabActive) private var isTabActive
    @State private var tangle = 0.9
    @State private var pull: CGSize = .zero
    @State private var last: CGPoint?
    @State private var lastTick = 0.9
    @State private var regather: Task<Void, Never>?

    private static let rest = 0.9, loosest = 0.04

    var body: some View {
        ThreadView(tangle: tangle, ground: .lab.sky, length: 1500, width: 13, pull: pull, sways: isTabActive)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { drag in
                        regather?.cancel()
                        let step = last.map { hypot(drag.location.x - $0.x, drag.location.y - $0.y) } ?? 0
                        last = drag.location
                        loosen(by: Double(step) / 900)
                        pull = CGSize(width: soft(drag.translation.width), height: soft(drag.translation.height))
                    }
                    .onEnded { _ in
                        last = nil
                        withAnimation(isStill ? nil : .spring(response: 0.7, dampingFraction: 0.6)) { pull = .zero }
                        gatherAgain()
                    }
            )
            .onTapGesture { loosenFully() }
            .accessibilityElement()
            .accessibilityHidden(false)
            .accessibilityLabel(L10n.tr("now.thread"))
            .accessibilityHint(L10n.tr("now.thread.hint"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { loosenFully() }
            .accessibilityIdentifier("home.thread")
    }

    /// The thread follows the finger, but less and less the further it goes.
    private func soft(_ v: CGFloat) -> CGFloat { 150 * tanh(v / 150) }

    private func loosen(by amount: Double) {
        tangle = max(Self.loosest, tangle - amount)
        if lastTick - tangle > 0.075 {
            lastTick = tangle
            env.haptics.play(.tap)
        }
    }

    private func loosenFully() {
        regather?.cancel()
        env.haptics.play(.tap)
        withAnimation(isStill ? nil : Motion.untangle) { tangle = Self.loosest }
        gatherAgain()
    }

    private func gatherAgain() {
        regather?.cancel()
        regather = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(isStill ? nil : .easeInOut(duration: 5)) { tangle = Self.rest }
            lastTick = Self.rest
        }
    }
}
