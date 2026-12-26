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
        let env = AppEnvironment(launch: launch)
        if let mini = launch.mini { env.router.incoming = .mini(mini) }
        _env = State(initialValue: env)
    }

    var body: some Scene {
        WindowGroup {
            if env.launch.showsWidgetGallery {
                WidgetGallery()
                    .modelContainer(env.container)
            } else {
                RootView()
                    .environment(env)
                    .modelContainer(env.container)
            }
        }
    }
}

struct RootView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @Query private var profiles: [UserProfile]
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    private var inOnboarding: Bool {
        if let profile = profiles.first { return !profile.onboardingCompleted }
        return false
    }

    var body: some View {
        ZStack {
            if let profile = profiles.first, !profile.onboardingCompleted {
                OnboardingView(profile: profile)
            } else {
                MainTabView()
            }
            if env.appLock.isLocked {
                LockedView()
                    .transition(.opacity)
            }
            // Only in the background (app switcher snapshot). Not on .inactive, which also happens when
            // Control Center or Notification Center is pulled down over the app.
            if phase == .background && !env.launch.isUITesting {
                PrivacyCover()
            }
        }
        .tint(Color.steady.accentStrong)
        // Steady 3 ships a light theme only for now.
        .preferredColorScheme(.light)
        .environment(\.sensoryMode, profiles.first?.sensoryMode ?? false)
        .environment(\.lowPower, lowPower)
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: RunLoop.main)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        // Reading the store here makes the whole tree follow the in-app language.
        .environment(\.locale, LanguageStore.shared.language.locale)
        // The only place that presents Emergency Mode and the crisis screen for the app shell.
        .fullScreenCover(item: Binding(get: { env.router.cover }, set: { env.router.cover = $0 })) { cover in
            switch cover {
            case .emergency(let vm):
                EmergencyFlowView(vm: vm)
                    .environment(env)
                    .modelContainer(env.container)
            case .crisis(let showPersonal):
                CrisisScreen(showPersonal: showPersonal)
                    .environment(env)
                    .modelContainer(env.container)
            }
        }
        .onChange(of: phase) { _, newPhase in
            switch newPhase {
            case .active: env.sceneBecameActive()
            case .background: env.sceneWentToBackground()
            default: break
            }
        }
        .onChange(of: env.appLock.isLocked) { _, _ in applyPendingLink() }
        .onChange(of: inOnboarding) { _, _ in applyPendingLink() }
        .onOpenURL { url in
            guard let link = DeepLink(url: url) else { return }
            handle(link)
        }
        .onChange(of: env.router.incoming, initial: true) { _, link in
            guard let link else { return }
            env.router.incoming = nil
            handle(link)
        }
    }

    private var restricted: Bool { env.appLock.isLocked || inOnboarding }

    private func handle(_ link: DeepLink) {
        switch link.action(restricted: restricted) {
        case .presentEmergency(let includePersonal):
            env.router.present(.emergency(
                EmergencyViewModel.make(context: context, env: env, includePersonal: includePersonal)))
        case .presentCrisis(let showPersonal):
            env.router.present(.crisis(showPersonal: showPersonal))
        case .navigate:
            env.open(link)
        case .waitUntilOpen:
            env.router.pendingLink = link
        }
    }

    private func applyPendingLink() {
        guard !restricted, let link = env.router.pendingLink else { return }
        env.router.pendingLink = nil
        env.open(link)
    }
}

/// Hides content in the app switcher.
struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color.steady.backgroundPrimary.ignoresSafeArea()
            VStack(spacing: Spacing.m) {
                PearlView(size: 96)
                Text("Steady")
                    .font(TextRole.pally(.bold, 28, .title))
                    .foregroundStyle(Color.steady.accentStrong)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Shown when app lock is on. Emergency Mode and crisis numbers remain one tap away.
struct LockedView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context

    var body: some View {
        ZStack {
            Color.steady.backgroundPrimary.ignoresSafeArea()
            // Scrolls at large text sizes so the danger button is never pushed off screen.
            ScrollView {
            VStack(spacing: Spacing.l) {
                Image(systemName: "lock.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color.steady.accentStrong)
                    .accessibilityHidden(true)
                Text(L10n.tr("lock.title"))
                    .textRole(.stepInstruction)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.steady.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(L10n.tr("lock.calmDown")) {
                    env.router.present(.emergency(
                        EmergencyViewModel.make(context: context, env: env, includePersonal: false)))
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("lock.emergency")

                InDangerButton(identifier: "lock.inDanger") { env.router.present(.crisis(showPersonal: false)) }

                Button(L10n.tr("lock.unlock")) {
                    Task { await env.appLock.unlock() }
                }
                .buttonStyle(SecondaryButtonStyle())
                .accessibilityIdentifier("lock.unlock")
            }
            .padding(Spacing.margin)
            .padding(.top, Spacing.xxl)
            .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
