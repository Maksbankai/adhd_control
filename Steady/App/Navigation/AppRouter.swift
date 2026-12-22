import Foundation
import Observation

/// Three places instead of five tabs: help now, tools for later, what happened.
enum AppTab: String, CaseIterable, Hashable {
    case now, tools, journal

    var titleKey: String { "tab.\(rawValue)" }
}

enum NowRoute: Hashable {
    case settings
}

enum ToolsRoute: Hashable {
    case safetyPlan
    case people
    case library(ExerciseStage?)
    case exercise(ExerciseID)
    case words
}

enum JournalSegment: String, CaseIterable, Hashable {
    case entries, patterns
}

/// Full-screen flows. Only RootView presents these, so covers never stack.
enum RootCover: Identifiable {
    case emergency(EmergencyViewModel)
    case crisis(showPersonal: Bool)
    case letGo

    var id: String {
        switch self {
        case .emergency(let vm): return "emergency-\(vm.id.uuidString)"
        case .crisis(let showPersonal): return "crisis-\(showPersonal)"
        case .letGo: return "letGo"
        }
    }
}

/// steadylab:// links. Unknown hosts or exercise ids are rejected (no silent fallback).
enum DeepLink: Equatable {
    static let scheme = "steadylab"

    case emergency
    case crisis
    case tab(AppTab)
    case patterns
    case settings
    case safety
    case exercise(ExerciseID)

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, let host = url.host?.lowercased() else { return nil }
        switch host {
        case "emergency": self = .emergency
        case "crisis": self = .crisis
        case "safety": self = .safety
        case "patterns": self = .patterns
        case "settings": self = .settings
        case "exercise":
            let raw = url.pathComponents.filter { $0 != "/" }.first ?? ""
            guard let id = ExerciseID(rawValue: raw) else { return nil }
            self = .exercise(id)
        default:
            guard let tab = AppTab(rawValue: host) else { return nil }
            self = .tab(tab)
        }
    }

    /// Emergency and Crisis open at once, even when the app is locked or onboarding is not
    /// finished, but then without personal data. Everything else waits until the app is open.
    enum Action: Equatable {
        case presentEmergency(includePersonal: Bool)
        case presentCrisis(showPersonal: Bool)
        case navigate
        case waitUntilOpen
    }

    func action(restricted: Bool) -> Action {
        switch self {
        case .emergency: return .presentEmergency(includePersonal: !restricted)
        case .crisis: return .presentCrisis(showPersonal: !restricted)
        case .tab, .patterns, .settings, .safety, .exercise: return restricted ? .waitUntilOpen : .navigate
        }
    }
}

@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .now
    var nowPath: [NowRoute] = []
    var toolsPath: [ToolsRoute] = []
    var journalSegment: JournalSegment = .entries
    var cover: RootCover?
    /// A navigation link that arrived while the app was locked or in onboarding.
    var pendingLink: DeepLink?

    func present(_ newCover: RootCover) {
        cover = newCover
    }

    /// Tapping the current tab again goes back to its first screen.
    func select(_ newTab: AppTab) {
        if tab == newTab {
            switch newTab {
            case .now: nowPath = []
            case .tools: toolsPath = []
            case .journal: break
            }
        }
        tab = newTab
    }

    /// Tab and push navigation for a link that is allowed now.
    func navigate(_ link: DeepLink) {
        switch link {
        case .tab(let newTab):
            tab = newTab
        case .patterns:
            tab = .journal
            journalSegment = .patterns
        case .settings:
            tab = .now
            nowPath = [.settings]
        case .safety:
            tab = .tools
            toolsPath = [.safetyPlan]
        case .exercise(let id):
            tab = .tools
            toolsPath = [.exercise(id)]
        case .emergency, .crisis:
            break
        }
    }
}
