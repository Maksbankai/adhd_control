import SwiftUI
import UIKit

/// Full-screen Emergency Mode: one screen per stage, with back / pause / exit /
/// skip and "I'm in danger" always visible.
struct EmergencyFlowView: View {
    @State private var vm: EmergencyViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(vm: EmergencyViewModel) {
        _vm = State(initialValue: vm)
    }

    var body: some View {
        ZStack {
            Color.bgBase.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    VStack(spacing: Spacing.l) {
                        stageContent
                    }
                    .padding(.horizontal, Spacing.margin)
                    .padding(.vertical, Spacing.m)
                    .frame(maxWidth: .infinity)
                }
                .overlay {
                    if vm.state.isPaused { pausedOverlay }
                }
                bottomBar
            }
            if vm.showExitConfirm { exitConfirmOverlay }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: vm.stage)
        .onChange(of: vm.shouldDismiss) { _, shouldClose in
            if shouldClose { dismiss() }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            vm.tearDown()
        }
    }

    // MARK: - Chrome

    private var showsStageControls: Bool {
        vm.stage != .done && vm.stage != .crisis
    }

    private var topBar: some View {
        VStack(spacing: Spacing.s) {
            HStack(spacing: Spacing.s) {
                if showsStageControls {
                    Button {
                        vm.send(.back)
                    } label: {
                        Label(L10n.tr("stage.control.back"), systemImage: "chevron.left")
                    }
                    .buttonStyle(ChromeButtonStyle())
                    .disabled(vm.state.history.isEmpty)
                    .accessibilityIdentifier("stage.back")

                    if vm.state.isPaused {
                        Button {
                            vm.send(.resume)
                        } label: {
                            Label(L10n.tr("stage.control.resume"), systemImage: "play.fill")
                        }
                        .buttonStyle(ChromeButtonStyle())
                        .accessibilityIdentifier("stage.resume")
                    } else {
                        Button {
                            vm.send(.pause)
                        } label: {
                            Label(L10n.tr("stage.control.pause"), systemImage: "pause.fill")
                        }
                        .buttonStyle(ChromeButtonStyle())
                        .accessibilityIdentifier("stage.pause")
                    }
                }
                Spacer(minLength: 0)
                if vm.stage != .done {
                    Button {
                        vm.showExitConfirm = true
                    } label: {
                        Label(L10n.tr("stage.control.exit"), systemImage: "xmark")
                    }
                    .buttonStyle(ChromeButtonStyle())
                    .accessibilityIdentifier("stage.exit")
                }
            }
            HStack {
                ProgressDots(count: 9, index: vm.progressIndex)
                Spacer()
                if vm.stage != .crisis && vm.stage != .done {
                    InDangerButton(identifier: "stage.inDanger", compact: true) {
                        vm.send(.openCrisis)
                    }
                }
            }
        }
        .padding(.horizontal, Spacing.margin)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.s)
        .labelStyle(.titleAndIcon)
    }

    @ViewBuilder
    private var bottomBar: some View {
        if showsStageControls && vm.stage != .feedback {
            Button {
                vm.send(.skip)
            } label: {
                Text(skipTitle)
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.textSecondary)
            .padding(.horizontal, Spacing.margin)
            .padding(.bottom, Spacing.s)
            .disabled(vm.state.isPaused)
            .accessibilityIdentifier("stage.skip")
        } else if vm.stage == .feedback {
            Button {
                vm.send(.skip)
            } label: {
                Text(L10n.tr("common.skip"))
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.textSecondary)
            .padding(.horizontal, Spacing.margin)
            .padding(.bottom, Spacing.s)
            .accessibilityIdentifier("stage.skip")
        }
    }

    private var skipTitle: String {
        switch vm.stage {
        case .alternative: return L10n.tr("common.stopForNow")
        case .interrupt: return L10n.tr("common.next")
        case .keepGoingOffer: return L10n.tr("common.notNow")
        default: return L10n.tr("stage.skipStep")
        }
    }

    private var pausedOverlay: some View {
        ZStack {
            Color.bgBase.opacity(0.96)
            VStack(spacing: Spacing.l) {
                Text(L10n.tr("stage.paused.title"))
                    .font(.title.weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(L10n.tr("stage.paused.text"))
                    .font(.title3)
                    .foregroundStyle(Color.textSecondary)
                Button(L10n.tr("stage.control.resume")) { vm.send(.resume) }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("pause.resume")
            }
            .padding(Spacing.margin)
        }
        // .contain keeps this a container: without it SwiftUI copies the container's
        // identifier onto every child, so the Resume button lost "pause.resume".
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stage.pausedOverlay")
    }

    private var exitConfirmOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { vm.showExitConfirm = false }
            VStack(spacing: Spacing.m) {
                Text(L10n.tr("stage.exit.question"))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Button(L10n.tr("stage.exit.stay")) { vm.showExitConfirm = false }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("exit.cancel")
                Button(L10n.tr("stage.exit.leave")) { vm.confirmExit() }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("exit.confirm")
                if vm.stage != .crisis {
                    InDangerButton(identifier: "exit.inDanger", compact: true) {
                        vm.showExitConfirm = false
                        vm.send(.openCrisis)
                    }
                }
            }
            .padding(Spacing.l)
            .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .padding(Spacing.margin)
        }
    }

    // MARK: - Stages

    @ViewBuilder
    private var stageContent: some View {
        switch vm.stage {
        case .dangerCheck:
            DangerCheckView { vm.send(.answeredDanger($0)) }
        case .intensity(let purpose):
            IntensityStageView(vm: vm, purpose: purpose)
        case .interrupt:
            InterruptView(showDistance: vm.showsDistanceOption,
                          onDistance: { vm.send(.getDistance) },
                          onNext: { vm.send(.finished) })
        case .keepGoingOffer:
            KeepGoingView(onKeepGoing: { vm.send(.keepGoing) },
                          onNotNow: { vm.send(.skip) })
        case .regulate, .refocus:
            ExerciseStageView(vm: vm)
        case .understand(let mode):
            UnderstandView(mode: mode) { vm.send(.labelled($0)) }
        case .choose:
            ChooseView(vm: vm)
        case .feedback:
            FeedbackView(vm: vm)
        case .alternative:
            AlternativeView(vm: vm)
        case .crisis:
            VStack(spacing: Spacing.l) {
                CrisisContentView(showPersonal: true)
                Button(L10n.tr("crisis.backToSteps")) { vm.send(.leaveCrisis) }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("crisis.back")
            }
        case .done:
            DoneView(vm: vm)
        }
    }
}
