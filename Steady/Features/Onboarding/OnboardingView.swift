import SwiftData
import SwiftUI

/// Short, skippable onboarding: what this is, consent, optional profile, safety.
/// Emergency Mode is reachable from every page.
struct OnboardingView: View {
    @Bindable var profile: UserProfile
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var page = 0

    private let pageCount = 4

    var body: some View {
        ZStack {
            Color.steady.backgroundPrimary.ignoresSafeArea()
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
                    .calmAnimation(value: page)
                }
                VStack(spacing: Spacing.s) {
                    Button(L10n.tr("onboarding.calmDownNow")) {
                        env.router.present(.emergency(
                            EmergencyViewModel.make(context: context, env: env, includePersonal: false)))
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityIdentifier("onboarding.emergency")
                    InDangerButton(identifier: "onboarding.inDanger", compact: false) {
                        env.router.present(.crisis(showPersonal: false))
                    }
                }
            }
            .padding(Spacing.margin)
        }
    }

    // MARK: - Pages

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(L10n.tr("onboarding.welcome.title"))
                .textRole(.display)
                .foregroundStyle(Color.steady.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.welcome.text"))
                .textRole(.sectionTitle)
                .foregroundStyle(Color.steady.textPrimary)
            Card {
                Text(Disclaimer.text)
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textPrimary)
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
                .textRole(.display)
                .foregroundStyle(Color.steady.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.data.text"))
                .textRole(.sectionTitle)
                .foregroundStyle(Color.steady.textPrimary)
            Text(L10n.tr("onboarding.data.detail"))
                .textRole(.body)
                .foregroundStyle(Color.steady.textSecondary)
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
                .textRole(.display)
                .foregroundStyle(Color.steady.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tr("onboarding.about.text"))
                .textRole(.body)
                .foregroundStyle(Color.steady.textSecondary)
            ForEach(ProfileKind.allCases, id: \.self) { kind in
                ChipButton(title: kind.title, isSelected: profile.profileKind == kind,
                           identifier: "onboarding.profile.\(kind.rawValue)") {
                    profile.profileKind = kind
                }
            }
            Card {
                Toggle(L10n.tr("settings.breathingComfortable"), isOn: Binding(
                    get: { profile.breathingComfort != .avoid },
                    set: { profile.breathingComfort = $0 ? .neutral : .avoid }))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                    .tint(Color.steady.accentStrong)
                    .accessibilityIdentifier("onboarding.breathing")
            }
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
                .textRole(.display)
                .foregroundStyle(Color.steady.textPrimary)
                .accessibilityAddTraits(.isHeader)
            let info = env.crisisInfo(regionOverride: profile.regionOverride)
            Text(L10n.f("onboarding.safety.text", info.primaryEmergencyNumber))
                .textRole(.body)
                .foregroundStyle(Color.steady.textPrimary)
            Text(L10n.tr("onboarding.safety.later"))
                .textRole(.body)
                .foregroundStyle(Color.steady.textSecondary)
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
