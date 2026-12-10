import SwiftData
import SwiftUI

/// Short, skippable onboarding: what this is, consent, optional profile, safety.
/// Emergency Mode is reachable from every page.
struct OnboardingView: View {
    @Bindable var profile: UserProfile
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var page = 0
    @State private var emergency: EmergencyViewModel?
    @State private var showCrisis = false

    private let pageCount = 4

    var body: some View {
        ZStack {
            Color.bgBase.ignoresSafeArea()
            VStack(spacing: Spacing.l) {
                HStack {
                    ProgressDots(count: pageCount, index: page)
                    Spacer()
                    if page >= 2 {
                        Button(L10n.tr("common.skip")) { finish() }
                            .buttonStyle(ChromeButtonStyle())
                            .accessibilityIdentifier("onboarding.skip")
                    }
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.l) {
                        switch page {
                        case 0: welcome
                        case 1: consent
                        case 2: aboutYou
                        default: safety
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(spacing: Spacing.s) {
                    Button(L10n.tr("onboarding.calmDownNow")) {
                        emergency = EmergencyViewModel.make(context: context, env: env, includePersonal: false)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("onboarding.emergency")
                    InDangerButton(identifier: "onboarding.inDanger", compact: false) { showCrisis = true }
                }
            }
            .padding(Spacing.margin)
        }
        .fullScreenCover(item: $emergency) { vm in
            EmergencyFlowView(vm: vm)
                .environment(env)
                .modelContainer(env.container)
        }
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen(showPersonal: false)
                .environment(env)
                .modelContainer(env.container)
        }
    }

    // MARK: - Pages

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(L10n.tr("onboarding.welcome.title"))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.welcome.text"))
                .font(.title3)
                .foregroundStyle(Color.textPrimary)
            Card {
                Text(Disclaimer.text)
                    .font(.callout)
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityIdentifier("onboarding.disclaimer")
            }
            Button(L10n.tr("common.understandContinue")) { page = 1 }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("onboarding.continue")
        }
    }

    private var consent: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(L10n.tr("onboarding.data.title"))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.data.text"))
                .font(.title3)
                .foregroundStyle(Color.textPrimary)
            Text(L10n.tr("onboarding.data.detail"))
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            Button(L10n.tr("settings.storeHistory")) {
                profile.storeHistory = true
                try? context.save()
                page = 2
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("onboarding.consent.save")
            Button(L10n.tr("onboarding.data.none")) {
                profile.storeHistory = false
                try? context.save()
                page = 2
            }
            .buttonStyle(SecondaryButtonStyle())
            .accessibilityIdentifier("onboarding.consent.none")
        }
    }

    private var aboutYou: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(L10n.tr("onboarding.about.title"))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.about.text"))
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            ForEach(ProfileKind.allCases, id: \.self) { kind in
                ChipButton(title: kind.title, isSelected: profile.profileKind == kind,
                           identifier: "onboarding.profile.\(kind.rawValue)") {
                    profile.profileKind = kind
                }
            }
            Toggle(L10n.tr("settings.breathingComfortable"), isOn: Binding(
                get: { profile.breathingComfort != .avoid },
                set: { profile.breathingComfort = $0 ? .neutral : .avoid }))
                .accessibilityIdentifier("onboarding.breathing")
            Button(L10n.tr("common.continue")) {
                try? context.save()
                page = 3
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("onboarding.next")
        }
    }

    private var safety: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(L10n.tr("onboarding.safety.title"))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            let info = env.crisisInfo(regionOverride: profile.regionOverride)
            Text(L10n.f("onboarding.safety.text", info.primaryEmergencyNumber))
                .font(.body)
                .foregroundStyle(Color.textPrimary)
            Text(L10n.tr("onboarding.safety.later"))
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            Button(L10n.tr("common.done")) { finish() }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("onboarding.done")
        }
    }

    private func finish() {
        profile.onboardingCompleted = true
        try? context.save()
    }
}
