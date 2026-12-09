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
                        Button("Skip") { finish() }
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
                    Button("I need to calm down now") {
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
            Text("Steady helps you slow down when feelings spike.")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("One button. Short steps. Calm the body first, then think.")
                .font(.title3)
                .foregroundStyle(Color.textPrimary)
            Card {
                Text(Disclaimer.text)
                    .font(.callout)
                    .foregroundStyle(Color.textPrimary)
                    .accessibilityIdentifier("onboarding.disclaimer")
            }
            Button("I understand, continue") { page = 1 }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("onboarding.continue")
        }
    }

    private var consent: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Your data")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Everything stays on this device. No accounts. No tracking. No network.")
                .font(.title3)
                .foregroundStyle(Color.textPrimary)
            Text("If you agree, Steady keeps your check-ins, ratings and notes on this iPhone so it can suggest what helped you before. You can change this or delete everything in Settings.")
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            Button("Keep my history on this device") {
                profile.storeHistory = true
                try? context.save()
                page = 2
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("onboarding.consent.save")
            Button("Don't store anything") {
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
            Text("Make it yours (optional)")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Does any of this describe you? This only changes how the app is set up. It isn't a diagnosis, and you never have to answer.")
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            ForEach(ProfileKind.allCases, id: \.self) { kind in
                ChipButton(title: kind.title, isSelected: profile.profileKind == kind,
                           identifier: "onboarding.profile.\(kind.rawValue)") {
                    profile.profileKind = kind
                }
            }
            Toggle("Breathing exercises feel comfortable", isOn: Binding(
                get: { profile.breathingComfort != .avoid },
                set: { profile.breathingComfort = $0 ? .neutral : .avoid }))
                .accessibilityIdentifier("onboarding.breathing")
            Button("Continue") {
                try? context.save()
                page = 3
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("onboarding.next")
        }
    }

    private var safety: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Help is one tap away")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            let info = env.crisisInfo(regionOverride: profile.regionOverride)
            Text("\"I'm in danger\" is on every calming screen. It shows your local emergency number (\(info.primaryEmergencyNumber)) and crisis lines. Calls go from your phone; Steady never contacts anyone.")
                .font(.body)
                .foregroundStyle(Color.textPrimary)
            Text("You can add trusted people and a safety plan later in Safety.")
                .font(.body)
                .foregroundStyle(Color.textSecondary)
            Button("Done") { finish() }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("onboarding.done")
        }
    }

    private func finish() {
        profile.onboardingCompleted = true
        try? context.save()
    }
}
