import Foundation
import Testing
@testable import Steady

struct DeepLinkTests {
    private func link(_ s: String) -> DeepLink? { DeepLink(url: URL(string: s)!) }

    @Test func parsesKnownLinks() {
        #expect(link("steady://emergency") == .emergency)
        #expect(link("steady://crisis") == .crisis)
        #expect(link("steady://safety") == .safety)
        #expect(link("steady://journal") == .tab(.journal))
        #expect(link("steady://insights") == .tab(.insights))
        #expect(link("steady://exercise/breathSlowExhale") == .exercise(.breathSlowExhale))
    }

    @Test func rejectsUnknownLinks() {
        #expect(link("steady://nothing") == nil)
        #expect(link("steady://exercise/notAnExercise") == nil)
        #expect(link("steady://exercise") == nil)
        #expect(link("https://emergency") == nil)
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
        #expect(router.selectedTab == .toolkit)
        #expect(router.toolkitSegment == .library)
        #expect(router.toolkitPath == [.exercise(.breathSlowExhale)])
        router.navigate(.safety)
        #expect(router.selectedTab == .home)
        #expect(router.homePath == [.safety])
    }
}
