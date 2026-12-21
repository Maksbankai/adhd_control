import SwiftData
import SwiftUI

/// Five tabs, each with its own navigation stack.
struct MainTabView: View {
    @Environment(AppEnvironment.self) private var env
    @SceneStorage("steady.selectedTab") private var storedTab = AppTab.home.rawValue

    var body: some View {
        @Bindable var router = env.router
        TabView(selection: $router.selectedTab) {
            HomeView()
                .tabItem { Label { Text(L10n.tr(AppTab.home.titleKey)) } icon: { Image.solar(AppTab.home.solarIcon) } }
                .tag(AppTab.home)

            NavigationStack(path: $router.toolkitPath) {
                ToolkitTabView()
                    .navigationDestination(for: ToolkitRoute.self) { route in
                        switch route {
                        case .exercise(let id): ExerciseDetailView(exerciseID: id)
                        }
                    }
            }
            .tabItem { Label { Text(L10n.tr(AppTab.toolkit.titleKey)) } icon: { Image.solar(AppTab.toolkit.solarIcon) } }
            .tag(AppTab.toolkit)

            NavigationStack {
                JournalListView()
                    .persistentDangerAccess()
            }
            .tabItem { Label { Text(L10n.tr(AppTab.journal.titleKey)) } icon: { Image.solar(AppTab.journal.solarIcon) } }
            .tag(AppTab.journal)

            NavigationStack {
                StatsView()
                    .persistentDangerAccess()
            }
            .tabItem { Label { Text(L10n.tr(AppTab.insights.titleKey)) } icon: { Image.solar(AppTab.insights.solarIcon) } }
            .tag(AppTab.insights)

            NavigationStack {
                SettingsView()
                    .persistentDangerAccess()
            }
            .tabItem { Label { Text(L10n.tr(AppTab.settings.titleKey)) } icon: { Image.solar(AppTab.settings.solarIcon) } }
            .tag(AppTab.settings)
        }
        .tint(Color.steady.accentStrong)
        .onAppear {
            if let tab = AppTab(rawValue: storedTab) { env.router.selectedTab = tab }
        }
        .onChange(of: env.router.selectedTab) { _, tab in
            storedTab = tab.rawValue
        }
    }
}

/// Toolkit tab: "Mine" (favourites, plans) and "All exercises" (the library).
struct ToolkitTabView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        @Bindable var router = env.router
        Group {
            switch router.toolkitSegment {
            case .mine: ToolkitView()
            case .library: ExerciseLibraryView()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Picker(L10n.tr(AppTab.toolkit.titleKey), selection: $router.toolkitSegment) {
                Text(L10n.tr("toolkit.segment.mine")).tag(ToolkitSegment.mine)
                Text(L10n.tr("toolkit.segment.library")).tag(ToolkitSegment.library)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("toolkit.segment")
            .padding(.horizontal, Spacing.margin)
            .padding(.vertical, Spacing.s)
            .background(Color.steady.backgroundPrimary)
        }
        .persistentDangerAccess()
    }
}

/// The danger capsule in the navigation bar, wired to the root crisis cover.
private struct PersistentDangerAccess: ViewModifier {
    @Environment(AppEnvironment.self) private var env

    func body(content: Content) -> some View {
        content.dangerAccess(identifier: "nav.inDanger") {
            env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
        }
    }
}

extension View {
    /// Adds the always-visible "I'm in danger" control to this screen's navigation bar.
    func persistentDangerAccess() -> some View {
        modifier(PersistentDangerAccess())
    }
}
