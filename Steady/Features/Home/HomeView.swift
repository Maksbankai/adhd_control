import SwiftData
import SwiftUI

enum HomeDestination: String, Hashable, CaseIterable {
    case exercises, toolkit, journal, stats, settings, safety

    var title: String { L10n.tr("home.dest.\(rawValue)") }

    var symbol: String {
        switch self {
        case .exercises: return "list.bullet.rectangle"
        case .toolkit: return "star"
        case .journal: return "book.closed"
        case .stats: return "chart.bar"
        case .settings: return "gearshape"
        case .safety: return "cross.case"
        }
    }
}

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @State private var emergency: EmergencyViewModel?
    @State private var showCrisis = false
    @State private var nudgeDismissed = false
    @State private var path: [HomeDestination] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: Spacing.l) {
                    if let warning = env.storeWarning {
                        Card {
                            Text(warning)
                                .font(.callout)
                                .foregroundStyle(Color.textPrimary)
                        }
                    }

                    Button {
                        startEmergency()
                    } label: {
                        VStack(spacing: Spacing.s) {
                            Text(L10n.tr("home.emergency.title"))
                                .font(.largeTitle.weight(.bold))
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.6)
                            Text(L10n.tr("home.emergency.subtitle"))
                                .font(.body)
                        }
                        .foregroundStyle(Color.calmPrimaryText)
                        .frame(maxWidth: .infinity, minHeight: 300)
                        .padding(Spacing.m)
                        .background(Color.calmPrimary, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.tr("home.emergency.label"))
                    .accessibilityHint(L10n.tr("home.emergency.hint"))
                    .accessibilityIdentifier("home.emergency")
                    .accessibilitySortPriority(10)

                    InDangerButton(identifier: "home.inDanger") { showCrisis = true }

                    if showNudge {
                        Card {
                            Text(L10n.tr("home.nudge.text"))
                                .font(.body)
                                .foregroundStyle(Color.textPrimary)
                            HStack {
                                Button(L10n.tr("home.nudge.open")) { path.append(.safety) }
                                    .buttonStyle(SecondaryButtonStyle())
                                Button(L10n.tr("common.notNow")) { nudgeDismissed = true }
                                    .buttonStyle(SecondaryButtonStyle())
                            }
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("home.nudge")
                    }

                    VStack(spacing: Spacing.s) {
                        ForEach(HomeDestination.allCases, id: \.self) { dest in
                            NavigationLink(value: dest) {
                                HStack(spacing: Spacing.m) {
                                    Image(systemName: dest.symbol)
                                        .frame(width: 28)
                                        .foregroundStyle(Color.calmPrimary)
                                        .accessibilityHidden(true)
                                    Text(dest.title)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(Color.textPrimary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.footnote)
                                        .foregroundStyle(Color.textSecondary)
                                        .accessibilityHidden(true)
                                }
                                .padding(.horizontal, Spacing.m)
                                .frame(minHeight: 52)
                                .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("home.\(dest.rawValue)")
                        }
                    }
                }
                .padding(Spacing.margin)
            }
            .background(Color.bgBase.ignoresSafeArea())
            .navigationTitle("Steady")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: HomeDestination.self) { dest in
                destinationView(dest)
            }
        }
        .fullScreenCover(item: $emergency) { vm in
            EmergencyFlowView(vm: vm)
                .environment(env)
                .modelContainer(env.container)
        }
        .fullScreenCover(isPresented: $showCrisis) {
            CrisisScreen(showPersonal: !env.appLock.isLocked)
                .environment(env)
                .modelContainer(env.container)
        }
        .onChange(of: env.emergencyRequested) { _, requested in
            if requested {
                env.emergencyRequested = false
                if emergency == nil { startEmergency() }
            }
        }
        .onAppear {
            if env.emergencyRequested {
                env.emergencyRequested = false
                startEmergency()
            }
        }
    }

    private var showNudge: Bool {
        guard !nudgeDismissed else { return false }
        let summaries = sessions.prefix(50).map {
            SafetyNudgePolicy.SessionSummary(startedAt: $0.startedAt, dangerAnswer: $0.dangerAnswer,
                                             finalIntensity: $0.finalIntensity)
        }
        return SafetyNudgePolicy.shouldNudge(Array(summaries), now: Date())
    }

    private func startEmergency() {
        emergency = EmergencyViewModel.make(context: context, env: env)
    }

    @ViewBuilder
    private func destinationView(_ dest: HomeDestination) -> some View {
        switch dest {
        case .exercises: ExerciseLibraryView()
        case .toolkit: ToolkitView()
        case .journal: JournalListView()
        case .stats: StatsView()
        case .settings: SettingsView()
        case .safety: SafetyView()
        }
    }
}
