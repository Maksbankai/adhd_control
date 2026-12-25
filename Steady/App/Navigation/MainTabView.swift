import SwiftData
import SwiftUI

/// Five tabs, each with its own navigation stack.
struct MainTabView: View {
    @Environment(AppEnvironment.self) private var env
    @SceneStorage("steady.selectedTab") private var storedTab = AppTab.home.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        ZStack {
            tabs
                .accessibilityHidden(env.router.mini != nil)
            // An overlay, not a cover: it grows out of the pearl, and the crisis cover opens above it
            // and gives the same activity back when it closes.
            if let flow = env.router.mini {
                MiniHost(flow: flow)
                    .id(flow.id)
                    .transition(reveal(flow))
                    .zIndex(1)
            }
        }
        .animation(calm ? .easeInOut(duration: 0.2) : .easeInOut(duration: 0.65), value: env.router.mini?.id)
    }

    /// Out of the pearl and back into it. From elsewhere it grows out of the middle of the screen.
    private func reveal(_ flow: MiniFlow) -> AnyTransition {
        if calm { return .opacity }
        if let pearl = env.router.pearlBelow {
            return .pearlReveal(center: pearl.center, startDiameter: pearl.size, hasPearl: true)
        }
        return .pearlReveal(center: flow.origin, startDiameter: flow.originSize)
    }

    private var tabs: some View {
        @Bindable var router = env.router
        return TabView(selection: $router.selectedTab) {
            HomeView()
                .environment(\.ambientPaused, router.selectedTab != .home || router.mini != nil || router.cover != nil)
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

/// Toolkit tab ("Zestaw"): editorial header, a Moje | Wszystkie pill, then the chosen list.
struct ToolkitTabView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        @Bindable var router = env.router
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: L10n.tr(AppTab.toolkit.titleKey))
                SegmentedPill(
                    options: [
                        (value: ToolkitSegment.mine, title: L10n.tr("toolkit.segment.mine")),
                        (value: ToolkitSegment.mini, title: L10n.tr("toolkit.segment.mini")),
                        (value: ToolkitSegment.library, title: L10n.tr("toolkit.segment.library"))
                    ],
                    selection: $router.toolkitSegment,
                    identifier: "toolkit.segment"
                )
                .padding(.bottom, Spacing.s)
                switch router.toolkitSegment {
                case .mine: ToolkitView()
                case .mini: MiniLibraryView()
                case .library: ExerciseLibraryView()
                }
            }
            .padding(.horizontal, Spacing.margin)
        }
        .editorialScreen(title: L10n.tr(AppTab.toolkit.titleKey))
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
