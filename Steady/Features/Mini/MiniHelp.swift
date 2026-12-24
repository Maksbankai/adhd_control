import SwiftUI
import UIKit

/// Why a person leaves an activity for help. The activity waits underneath with everything typed in it.
enum MiniHelp: Equatable {
    /// "This person hurts me": soft words and seeing both sides are not for violence.
    case harm
    /// Fear for somebody else's life.
    case someoneElse
}

struct MiniHelpView: View {
    let help: MiniHelp
    let onBack: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL

    private var info: ResolvedCrisisInfo {
        env.crisisInfo(regionOverride: ProfileStore.current(context).regionOverride)
    }

    var body: some View {
        let info = self.info
        MiniScreen(title: L10n.tr(help == .harm ? "mini.harm.title" : "mini.other.title"),
                   subtitle: help == .harm ? L10n.f("mini.harm.sub", info.primaryEmergencyNumber)
                                           : L10n.f("mini.other.sub", info.primaryEmergencyNumber)) {
            VStack(spacing: Spacing.s) {
                Button(L10n.f("crisis.call", info.primaryEmergencyNumber)) { call(info.primaryEmergencyNumber) }
                    .buttonStyle(PillButtonStyle(kind: .danger))
                    .accessibilityValue(info.primaryEmergencyNumber)
                    .accessibilityIdentifier("mini.help.emergency")
                if help == .harm {
                    ForEach(Array(info.violence.enumerated()), id: \.offset) { _, line in
                        if let number = line.call {
                            Button { call(number) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.f("crisis.labelledNumber", line.displayName(), number))
                                    Text([line.hours, line.displayNote()].compactMap { $0 }.joined(separator: " · "))
                                        .font(TextRole.nunito(.medium, 16, .callout))
                                        .foregroundStyle(Color.steady.textPrimary.opacity(0.82))
                                }
                            }
                            .buttonStyle(MiniRowStyle())
                            .accessibilityValue(number)
                            .accessibilityIdentifier("mini.help.violence")
                        }
                    }
                }
                Button(L10n.tr("mini.help.more")) {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.help.more")
            }
        } footer: {
            Button(L10n.tr("mini.help.back"), action: onBack)
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .accessibilityIdentifier("mini.help.back")
        }
    }

    /// The system asks before it calls.
    private func call(_ number: String) {
        if let url = DialURL.tel(number) { openURL(url) }
    }
}

/// "This person hurts me", under the activities about another person.
struct HarmLink: View {
    @Environment(MiniFlow.self) private var flow

    var body: some View {
        Button(L10n.tr("mini.harm.link")) {
            hideKeyboard()
            flow.help = .harm
        }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.harm.link")
    }
}

/// "It is about hurting myself": people and numbers at once. What was typed stays underneath.
struct SelfHarmLink: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        Button(L10n.tr("mini.wait.selfHarm")) {
            hideKeyboard()
            env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
        }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.wait.selfHarm")
    }
}

@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
