import SwiftData
import SwiftUI

/// Four short pages: what this is, consent, optional profile, safety. The thread loosens page by page.
/// Calming down and emergency numbers work from every page.
struct OnboardingView: View {
    @Bindable var profile: UserProfile
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.m) {
                Button(L10n.tr("onboarding.calmDownNow")) {
                    env.router.present(.emergency(EmergencyViewModel.make(context: context, env: env, includePersonal: false)))
                }
                .buttonStyle(QuietButtonStyle())
                .accessibilityIdentifier("onboarding.emergency")
                Spacer(minLength: 0)
                SOSButton(identifier: "onboarding.inDanger", size: 52) { env.router.present(.crisis(showPersonal: false)) }
            }
            .padding(.horizontal, Space.margin)
            .padding(.vertical, Space.s)
            Group {
                switch page {
                case 0: welcome
                case 1: consent
                case 2: aboutYou
                default: safety
                }
            }
            .id(page)
            .transition(.push(from: .trailing))
        }
        .calmAnimation(value: page)
        .background(Color.lab.sky.ignoresSafeArea())
    }

    private func thread(minHeight: CGFloat = 130) -> some View {
        ThreadView(tangle: 0.9 - Double(page) * 0.28, ground: .lab.sky)
            .frame(minHeight: minHeight, maxHeight: .infinity)
            .padding(.horizontal, -Space.margin)
    }

    private var welcome: some View {
        StepLayout(title: L10n.tr("onboarding.welcome.title")) {
            thread(minHeight: 180)
            Text(L10n.tr("onboarding.welcome.text")).type(.body).fixedSize(horizontal: false, vertical: true)
            Text(Disclaimer.text)
                .type(.small)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("onboarding.disclaimer")
        } actions: {
            Button(L10n.tr("common.understandContinue")) { page = 1 }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("onboarding.continue")
        }
    }

    private var consent: some View {
        StepLayout(title: L10n.tr("onboarding.data.title")) {
            thread()
            VStack(alignment: .leading, spacing: Space.s) {
                Text(L10n.tr("onboarding.data.text")).type(.body)
                Text(L10n.tr("onboarding.data.detail")).type(.small)
            }
            .fixedSize(horizontal: false, vertical: true)
        } actions: {
            Button(L10n.tr("settings.storeHistory")) { answerConsent(true) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("onboarding.consent.save")
            Button(L10n.tr("onboarding.data.none")) { answerConsent(false) }
                .buttonStyle(QuietButtonStyle(wide: true))
                .accessibilityIdentifier("onboarding.consent.none")
        }
    }

    private var aboutYou: some View {
        StepLayout(title: L10n.tr("onboarding.about.title")) {
            Text(L10n.tr("onboarding.about.text")).type(.body).fixedSize(horizontal: false, vertical: true)
            Flow {
                ForEach(ProfileKind.allCases, id: \.self) { kind in
                    Chip(title: kind.title, isSelected: profile.profileKind == kind,
                         identifier: "onboarding.profile.\(kind.rawValue)") { profile.profileKind = kind }
                }
            }
            Panel {
                SwitchRow(L10n.tr("settings.breathingComfortable"), isOn: Binding(
                    get: { profile.breathingComfort != .avoid },
                    set: { profile.breathingComfort = $0 ? .neutral : .avoid }))
                    .accessibilityIdentifier("onboarding.breathing")
            }
            thread(minHeight: 90)
        } actions: {
            Button(L10n.tr("common.continue")) {
                try? context.save()
                page = 3
            }
            .buttonStyle(MainButtonStyle())
            .accessibilityIdentifier("onboarding.next")
            skip
        }
    }

    private var safety: some View {
        StepLayout(title: L10n.tr("onboarding.safety.title")) {
            Text(L10n.f("onboarding.safety.text",
                        env.crisisInfo(regionOverride: profile.regionOverride).primaryEmergencyNumber))
                .type(.body)
                .fixedSize(horizontal: false, vertical: true)
            Text(L10n.tr("onboarding.safety.later")).type(.small).fixedSize(horizontal: false, vertical: true)
            thread(minHeight: 180)
        } actions: {
            Button(L10n.tr("common.done"), action: finish)
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("onboarding.done")
        }
    }

    private var skip: some View {
        Button(L10n.tr("common.skip"), action: finish)
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("onboarding.skip")
    }

    private func answerConsent(_ store: Bool) {
        profile.storeHistory = store
        try? context.save()
        page = 2
    }

    private func finish() {
        profile.onboardingCompleted = true
        try? context.save()
    }
}
