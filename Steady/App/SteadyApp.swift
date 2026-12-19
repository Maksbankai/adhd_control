import SwiftData
import SwiftUI
import UIKit

@main
struct SteadyApp: App {
    @State private var env: AppEnvironment

    init() {
        let launch = LaunchConfig.parse(ProcessInfo.processInfo.arguments,
                                        environment: ProcessInfo.processInfo.environment)
        #if DEBUG
        if launch.isUITesting {
            UIView.setAnimationsEnabled(false)
            // Each UI test starts from the default language unless it passes -appLanguage.
            UserDefaults.standard.removeObject(forKey: AppLanguage.defaultsKey)
            LanguageStore.shared.reload()
        }
        #endif
        _env = State(initialValue: AppEnvironment(launch: launch))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(env)
                .modelContainer(env.container)
        }
    }
}

struct RootView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.scenePhase) private var phase
    @Query private var profiles: [UserProfile]

    var body: some View {
        ZStack {
            if let profile = profiles.first, !profile.onboardingCompleted {
                OnboardingView(profile: profile)
            } else {
                HomeView()
            }
            if env.appLock.isLocked {
                LockedView()
                    .transition(.opacity)
            }
            if phase != .active && !env.launch.isUITesting {
                PrivacyCover()
            }
        }
        .tint(Color.calmPrimary)
        .environment(\.sensoryMode, profiles.first?.sensoryMode ?? false)
        // Reading the store here makes the whole tree follow the in-app language.
        .environment(\.locale, LanguageStore.shared.language.locale)
        .onChange(of: phase) { _, newPhase in
            switch newPhase {
            case .active: env.sceneBecameActive()
            case .background: env.sceneWentToBackground()
            default: break
            }
        }
        .onOpenURL { url in
            if url.scheme == "steady" && url.host == "emergency" {
                env.emergencyRequested = true
            }
        }
    }
}

/// Hides content in the app switcher.
struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color.bgBase.ignoresSafeArea()
            VStack(spacing: Spacing.m) {
                Image(systemName: "circle.circle")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.calmPrimary)
                Text("Steady")
                    .font(.title.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Shown when app lock is on. Emergency Mode and crisis numbers remain one tap away.
struct LockedView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var emergency: EmergencyViewModel?
    @State private var showCrisis = false

    var body: some View {
        ZStack {
            Color.bgBase.ignoresSafeArea()
            VStack(spacing: Spacing.l) {
                Spacer()
                Image(systemName: "lock.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.calmPrimary)
                    .accessibilityHidden(true)
                Text(L10n.tr("lock.title"))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                Button(L10n.tr("lock.calmDown")) {
                    emergency = EmergencyViewModel.make(context: context, env: env, includePersonal: false)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("lock.emergency")

                InDangerButton(identifier: "lock.inDanger") { showCrisis = true }

                Button(L10n.tr("lock.unlock")) {
                    Task { await env.appLock.unlock() }
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("lock.unlock")
                Spacer()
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
}
