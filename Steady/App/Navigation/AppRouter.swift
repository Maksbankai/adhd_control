import Foundation
import Observation

/// The five tabs (docs/redesign/01-design-specification.md section 2).
enum AppTab: String, CaseIterable, Hashable {
    case home, toolkit, journal, insights, settings

    var titleKey: String { "tab.\(rawValue)" }

    /// Solar icon for the tab bar (spec §3 TabBar).
    var solarIcon: String {
        switch self {
        case .home: return "home-2-linear"
        case .toolkit: return "widget-4-linear"
        case .journal: return "notebook-linear"
        case .insights: return "chart-2-linear"
        case .settings: return "settings-linear"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house"
        case .toolkit: return "square.grid.2x2"
        case .journal: return "book.closed"
        case .insights: return "chart.bar"
        case .settings: return "gearshape"
        }
    }
}

/// Screens pushed on the Home stack.
enum HomeRoute: Hashable {
    case safety
}

/// Screens pushed on the Toolkit stack.
enum ToolkitRoute: Hashable {
    case exercise(ExerciseID)
}

/// The parts of the Toolkit tab.
enum ToolkitSegment: String, CaseIterable, Hashable {
    case mine, mini, library
}

/// Full-screen flows. Only RootView presents these, so covers never stack.
enum RootCover: Identifiable {
    case emergency(EmergencyViewModel)
    case crisis(showPersonal: Bool)

    var id: String {
        switch self {
        case .emergency(let vm): return "emergency-\(vm.id.uuidString)"
        case .crisis(let showPersonal): return "crisis-\(showPersonal)"
        }
    }
}

/// steadylab:// links. Unknown hosts or exercise ids are rejected (no silent fallback).
enum DeepLink: Equatable {
    case emergency
    case crisis
    case tab(AppTab)
    case safety
    case exercise(ExerciseID)
    case mini(MiniGameID)
    case miniRandom
    /// The list of things that wait for the person.
    case waiting
    /// One of them. Only from a notification, never from a URL.
    case waitingItem(UUID)

    init?(url: URL) {
        guard url.scheme?.lowercased() == AppLink.scheme, let host = url.host?.lowercased() else { return nil }
        switch host {
        case "emergency": self = .emergency
        case "crisis": self = .crisis
        case "safety": self = .safety
        case "exercise":
            let raw = url.pathComponents.filter { $0 != "/" }.first ?? ""
            guard let id = ExerciseID(rawValue: raw) else { return nil }
            self = .exercise(id)
        case "mini":
            let raw = url.pathComponents.filter { $0 != "/" }.first ?? ""
            if raw == "random" {
                self = .miniRandom
            } else {
                guard let id = MiniGameID(rawValue: raw) else { return nil }
                self = .mini(id)
            }
        case "waiting": self = .waiting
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
        case .tab, .safety, .exercise, .mini, .miniRandom, .waiting, .waitingItem: return restricted ? .waitUntilOpen : .navigate
        }
    }
}

/// A pearl on the screen: its centre in global coordinates and its diameter.
struct PearlPlace: Equatable {
    let center: CGPoint
    let size: CGFloat
}

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var homePath: [HomeRoute] = []
    var toolkitPath: [ToolkitRoute] = []
    var toolkitSegment: ToolkitSegment = .mine
    var cover: RootCover?
    /// A navigation link that arrived while the app was locked or in onboarding.
    var pendingLink: DeepLink?
    /// The open mini activity, drawn over the tabs. The crisis cover can still open on top of it.
    var mini: MiniFlow?
    /// Where the pearl rests on Start, in global coordinates. Nil when Start shows the list instead of the orbit.
    var homePearl: PearlPlace?
    /// Where a tapped notification leads; RootView picks it up.
    var incoming: DeepLink?

    /// The pearl that comes into view when a mini activity closes, so the last screen can hold its own in the same place.
    var pearlBelow: PearlPlace? {
        selectedTab == .home && homePath.isEmpty ? homePearl : nil
    }

    func present(_ newCover: RootCover) {
        cover = newCover
    }

    /// Tab and push navigation for a link that is allowed now.
    func navigate(_ link: DeepLink) {
        switch link {
        case .tab(let tab):
            selectedTab = tab
        case .safety:
            selectedTab = .home
            homePath = [.safety]
        case .exercise(let id):
            selectedTab = .toolkit
            toolkitSegment = .library
            toolkitPath = [.exercise(id)]
        case .waiting, .waitingItem:
            showMini()
        case .emergency, .crisis, .mini, .miniRandom:
            break
        }
    }

    /// Zestaw, Mini: what waits, favourites and all activities.
    func showMini() {
        toolkitSegment = .mini
        toolkitPath = []
        selectedTab = .toolkit
    }

    func showLibrary() {
        toolkitSegment = .library
        toolkitPath = []
        selectedTab = .toolkit
    }
}
