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
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @Query private var profiles: [UserProfile]

    private var inOnboarding: Bool {
        if let profile = profiles.first { return !profile.onboardingCompleted }
        return false
    }

    var body: some View {
        ZStack {
            if let profile = profiles.first, !profile.onboardingCompleted {
                OnboardingView(profile: profile)
            } else {
                MainView()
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
        .tint(Color.lab.ink)
        .environment(\.sensoryMode, profiles.first?.sensoryMode ?? false)
        .environment(\.frozen, env.launch.isUITesting)
        // Reading the store here makes the whole tree follow the in-app language.
        .environment(\.locale, LanguageStore.shared.language.locale)
        // The only place that presents Emergency Mode and the crisis screen for the app shell.
        .fullScreenCover(item: Binding(get: { env.router.cover }, set: { env.router.cover = $0 })) { cover in
            switch cover {
            case .emergency(let vm):
                CrisisFlowView(vm: vm)
                    .environment(env)
                    .modelContainer(env.container)
            case .crisis(let showPersonal):
                CrisisScreen(showPersonal: showPersonal)
                    .environment(env)
                    .modelContainer(env.container)
            case .letGo:
                LetGoView()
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
            env.router.navigate(link)
        case .waitUntilOpen:
            env.router.pendingLink = link
        }
    }

    private func applyPendingLink() {
        guard !restricted, let link = env.router.pendingLink else { return }
        env.router.pendingLink = nil
        env.router.navigate(link)
    }
}
