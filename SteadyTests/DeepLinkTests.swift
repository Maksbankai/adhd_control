import Foundation
import Testing
@testable import Steady

struct DeepLinkTests {
    private func link(_ s: String) -> DeepLink? { DeepLink(url: URL(string: s)!) }

    @Test func parsesKnownLinks() {
        #expect(link("steadylab://emergency") == .emergency)
        #expect(link("steadylab://crisis") == .crisis)
        #expect(link("steadylab://safety") == .safety)
        #expect(link("steadylab://journal") == .tab(.journal))
        #expect(link("steadylab://now") == .tab(.now))
        #expect(link("steadylab://patterns") == .patterns)
        #expect(link("steadylab://settings") == .settings)
        #expect(link("steadylab://exercise/breathSlowExhale") == .exercise(.breathSlowExhale))
    }

    @Test func rejectsUnknownLinks() {
        #expect(link("steadylab://nothing") == nil)
        #expect(link("steadylab://exercise/notAnExercise") == nil)
        #expect(link("steadylab://exercise") == nil)
        #expect(link("https://emergency") == nil)
        #expect(link("steady://emergency") == nil, "That scheme belongs to the stable app")
    }

    @Test func emergencyAndCrisisOpenWhenLockedButWithoutPersonalData() {
        #expect(DeepLink.emergency.action(restricted: true) == .presentEmergency(includePersonal: false))
        #expect(DeepLink.crisis.action(restricted: true) == .presentCrisis(showPersonal: false))
        #expect(DeepLink.emergency.action(restricted: false) == .presentEmergency(includePersonal: true))
        #expect(DeepLink.crisis.action(restricted: false) == .presentCrisis(showPersonal: true))
    }

    @Test func otherLinksWaitWhileLocked() {
        #expect(DeepLink.tab(.journal).action(restricted: true) == .waitUntilOpen)
        #expect(DeepLink.safety.action(restricted: true) == .waitUntilOpen)
        #expect(DeepLink.exercise(.breathSlowExhale).action(restricted: true) == .waitUntilOpen)
        #expect(DeepLink.tab(.journal).action(restricted: false) == .navigate)
    }

    @MainActor
    @Test func routerNavigatesToTheRightPlace() {
        let router = AppRouter()
        router.navigate(.exercise(.breathSlowExhale))
        #expect(router.tab == .tools)
        #expect(router.toolsPath == [.exercise(.breathSlowExhale)])
        router.navigate(.safety)
        #expect(router.toolsPath == [.safetyPlan])
        router.navigate(.patterns)
        #expect(router.tab == .journal)
        #expect(router.journalSegment == .patterns)
        router.navigate(.settings)
        #expect(router.tab == .now)
        #expect(router.nowPath == [.settings])
        router.select(.now)
        #expect(router.nowPath.isEmpty, "The current tab goes back to its first screen")
    }
}
