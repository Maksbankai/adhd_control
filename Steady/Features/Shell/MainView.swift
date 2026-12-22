import SwiftUI

/// Three places and SOS. The bar floats above everything the tabs show, so help never scrolls away.
struct MainView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        @Bindable var router = env.router
        ZStack(alignment: .bottom) {
            // All three stay alive, so a tab keeps its place.
            NowView().tabPage(router.tab == .now)
            ToolsView().tabPage(router.tab == .tools)
            JournalView().tabPage(router.tab == .journal)
            BottomBar(tab: router.tab, onSelect: router.select) {
                router.present(.crisis(showPersonal: !env.appLock.isLocked))
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
    }
}

private extension View {
    func tabPage(_ isActive: Bool) -> some View {
        self
            .opacity(isActive ? 1 : 0)
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
            .environment(\.isTabActive, isActive)
    }
}

private struct TabActiveKey: EnvironmentKey { static let defaultValue = true }

extension EnvironmentValues {
    /// Hidden tabs stop their thread.
    var isTabActive: Bool {
        get { self[TabActiveKey.self] }
        set { self[TabActiveKey.self] = newValue }
    }
}

struct BottomBar: View {
    let tab: AppTab
    let onSelect: (AppTab) -> Void
    let onSOS: () -> Void
    @Namespace private var space

    var body: some View {
        HStack(spacing: Space.m) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases, id: \.self) { item in
                    let on = item == tab
                    Button { onSelect(item) } label: {
                        Text(L10n.tr(item.titleKey))
                            .font(.custom("Nunito-Bold", size: 15, relativeTo: .subheadline))
                            .foregroundStyle(on ? Color.lab.onInk : Color.lab.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background {
                                if on {
                                    Capsule().fill(Color.lab.ink).matchedGeometryEffect(id: "tab", in: space)
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier("tab.\(item.rawValue)")
                }
            }
            .padding(4)
            .background(Color.lab.card, in: Capsule())
            .shadow(color: .black.opacity(0.10), radius: 14, y: 5)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isTabBar)
            SOSButton(identifier: "nav.inDanger", size: 60, action: onSOS)
                .shadow(color: .black.opacity(0.10), radius: 14, y: 5)
        }
        .calmAnimation(value: tab)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, Space.l)
        .padding(.bottom, Space.s)
    }
}

/// Hides content in the app switcher.
struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color.lab.sky.ignoresSafeArea()
            ThreadGlyph(tangle: 0.9, ground: .lab.sky, width: 12).frame(height: 320)
        }
        .accessibilityHidden(true)
    }
}

/// Shown when app lock is on. The calming steps and crisis numbers stay one tap away.
struct LockedView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context

    var body: some View {
        StepLayout(title: L10n.tr("lock.title")) {
            ThreadView(tangle: 0.9, ground: .lab.sky, length: 1450)
                .frame(minHeight: 200, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: {
            Button(L10n.tr("lock.calmDown")) {
                env.router.present(.emergency(
                    EmergencyViewModel.make(context: context, env: env, includePersonal: false)))
            }
            .buttonStyle(MainButtonStyle())
            .accessibilityIdentifier("lock.emergency")
            HStack(spacing: Space.m) {
                Button {
                    Task { await env.appLock.unlock() }
                } label: {
                    HStack(spacing: Space.s) {
                        SolarIcon("lock-keyhole-bold", size: 20)
                        Text(L10n.tr("lock.unlock"))
                    }
                }
                .buttonStyle(QuietButtonStyle(wide: true))
                .accessibilityIdentifier("lock.unlock")
                SOSButton(identifier: "lock.inDanger") { env.router.present(.crisis(showPersonal: false)) }
            }
        }
        .background(Color.lab.sky.ignoresSafeArea())
    }
}
