import SwiftUI
import UIKit

/// The guided path: one question or one instruction per screen, on a field whose colour and thread
/// follow the feeling. Back, pause and SOS keep the same place on every step.
struct CrisisFlowView: View {
    @State private var vm: EmergencyViewModel
    @State private var showCrisis = false
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    init(vm: EmergencyViewModel) {
        _vm = State(initialValue: vm)
    }

    private var ground: Color { .feeling(vm.level) }

    var body: some View {
        VStack(spacing: 0) {
            StageBar(vm: vm) { openCrisis() }
            ZStack {
                stage
                    .id(stageID)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
            }
            .calmAnimation(value: stageID)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { ground.ignoresSafeArea().calmAnimation(.easeInOut(duration: 0.8), value: vm.level) }
        .overlay {
            if vm.state.isPaused { PauseOverlay(vm: vm, onSOS: openCrisis) }
        }
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen(showPersonal: !env.appLock.isLocked).environment(env).modelContainer(env.container)
        }
        .onChange(of: vm.shouldDismiss) { _, close in if close { dismiss() } }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            vm.tearDown()
        }
    }

    private var stageID: String { "\(vm.stage.key).\(vm.page).\(vm.runner?.exercise.id.rawValue ?? "")" }

    private func openCrisis() {
        // The session is already closed on the last screen, so numbers open on top of it.
        if vm.stage == .done { showCrisis = true } else { vm.send(.openCrisis) }
    }

    @ViewBuilder
    private var stage: some View {
        switch vm.stage {
        case .dangerCheck: DangerStage(vm: vm)
        case .intensity(let purpose): IntensityStage(vm: vm, purpose: purpose)
        case .interrupt: StopStage(vm: vm)
        case .keepGoingOffer: KeepGoingStage(vm: vm)
        case .regulate, .refocus: ExerciseStageView(vm: vm)
        case .understand(let mode): UnderstandView(vm: vm, mode: mode)
        case .choose: ChooseStage(vm: vm)
        case .feedback: FeedbackStage(vm: vm)
        case .alternative: AlternativeStage(vm: vm)
        case .crisis: crisis
        case .done: DoneStage(vm: vm)
        }
    }

    private var crisis: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                Text(L10n.tr("crisis.title"))
                    .type(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                CrisisContentView(showPersonal: true)
                Button(L10n.tr("crisis.backToSteps")) { vm.send(.leaveCrisis) }
                    .buttonStyle(QuietButtonStyle(wide: true))
                    .accessibilityIdentifier("crisis.back")
            }
            .padding(Space.margin)
        }
    }
}

// MARK: - Chrome

/// Back · pause · progress thread · SOS.
private struct StageBar: View {
    let vm: EmergencyViewModel
    let onSOS: () -> Void

    private var isDone: Bool { vm.stage == .done }

    var body: some View {
        HStack(spacing: Space.s) {
            if !isDone, vm.stage != .crisis {
                if vm.canGoBack {
                    RoundIconButton(icon: "alt-arrow-left-linear", label: L10n.tr("stage.control.back"),
                                    identifier: "stage.back") { vm.goBack() }
                }
                RoundIconButton(icon: "pause-bold", label: L10n.tr("stage.control.pause"),
                                identifier: "stage.pause") { vm.send(.pause) }
            }
            ThreadProgress(value: Double(vm.progressStep) / Double(EmergencyViewModel.progressCount))
                .calmAnimation(Motion.untangle, value: vm.progressStep)
                .padding(.horizontal, Space.s)
                .opacity(vm.stage == .crisis ? 0 : 1)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L10n.f("progress.step", "\(vm.progressStep)", "\(EmergencyViewModel.progressCount)"))
                .accessibilityHidden(vm.stage == .crisis)
            if vm.stage != .crisis {
                SOSButton(identifier: "stage.inDanger", size: 52, action: onSOS)
            }
        }
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.s)
        .frame(minHeight: 68)
    }
}

/// Pause and leave live in one place, so no step carries an extra button.
private struct PauseOverlay: View {
    let vm: EmergencyViewModel
    let onSOS: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.feeling(vm.level).ignoresSafeArea()
            ThreadView(tangle: vm.level * 0.5, ground: .feeling(vm.level), sways: true)
                .frame(height: 220)
                .frame(maxHeight: .infinity)
                .offset(y: -60)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s) {
                    Text(L10n.tr("stage.paused.title"))
                        .type(.giant)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.tr("stage.paused.text")).type(.body)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.margin)
                .padding(.top, 84)
            }
            .scrollBounceBehavior(.basedOnSize)
            SOSButton(identifier: "pause.inDanger", size: 52, action: onSOS)
                .padding(.horizontal, Space.l)
                .padding(.vertical, Space.s)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.m) {
                Button(L10n.tr("stage.control.resume")) { vm.send(.resume) }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("pause.resume")
                Button(L10n.tr("stage.exit.leave")) { vm.send(.exit) }
                    .buttonStyle(QuietButtonStyle(wide: true))
                    .accessibilityIdentifier("exit.confirm")
            }
            .padding(.horizontal, Space.margin)
            .padding(.bottom, Space.m)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}

/// Shared skeleton of a step: a question on top, something in the middle, actions under the thumb.
/// When the text is large or the phone small, the whole step scrolls instead of being cut off.
struct StepLayout<Middle: View, Actions: View>: View {
    var kicker: String?
    let title: String
    var titleRole: TextRole = .title
    var identifier = "stage.title"
    @ViewBuilder let middle: Middle
    @ViewBuilder let actions: Actions

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        if let kicker { Text(kicker).type(.small) }
                        Text(title)
                            .type(titleRole)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier(identifier)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    middle
                    Spacer(minLength: 0)
                    VStack(spacing: Space.m) { actions }
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: 620, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Space.margin)
                .padding(.top, Space.s)
                .padding(.bottom, Space.m)
                .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
    }
}
