import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query(sort: \EmergencySession.startedAt, order: .reverse) private var sessions: [EmergencySession]
    @Query private var plans: [CrisisPlan]
    @State private var nudgeDismissed = false

    var body: some View {
        @Bindable var router = env.router
        NavigationStack(path: $router.homePath) {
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

                    InDangerButton(identifier: "home.inDanger") {
                        env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                    }

                    if showNudge {
                        Card {
                            Text(L10n.tr("home.nudge.text"))
                                .font(.body)
                                .foregroundStyle(Color.textPrimary)
                            HStack {
                                Button(L10n.tr("home.nudge.open")) { env.router.homePath.append(.safety) }
                                    .buttonStyle(SecondaryButtonStyle())
                                Button(L10n.tr("common.notNow")) { nudgeDismissed = true }
                                    .buttonStyle(SecondaryButtonStyle())
                            }
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("home.nudge")
                    }

                    SafetyPlanCard(title: L10n.tr("home.safety.title"),
                                   status: L10n.tr(planIsFilled ? "home.safety.filled" : "home.safety.empty"),
                                   identifier: "home.safety") {
                        env.router.homePath.append(.safety)
                    }

                    Button {
                        env.router.showLibrary()
                    } label: {
                        NavigationRow(title: L10n.tr("home.browseExercises"),
                                      systemImage: "list.bullet.rectangle", showsChevron: true)
                            .padding(.horizontal, Spacing.cardPadding)
                            .steadySurface(Color.steady.surfacePrimary, radius: Radius.card,
                                           stroke: Color.steady.border)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityIdentifier("home.exercises")
                }
                .padding(Spacing.margin)
            }
            .background(Color.bgBase.ignoresSafeArea())
            .navigationTitle("Steady")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .safety: SafetyView()
                }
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

    private var planIsFilled: Bool {
        guard let plan = plans.first else { return false }
        return [plan.warningSigns, plan.copingSteps, plan.distractions, plan.peopleToAsk,
                plan.professionals, plan.saferSpace, plan.reasonsToKeepGoing]
            .contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private func startEmergency() {
        env.router.present(.emergency(EmergencyViewModel.make(context: context, env: env)))
    }
}
