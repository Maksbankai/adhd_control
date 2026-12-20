import XCTest

/// Five tabs, Safety card on Home, library inside Toolkit, and the danger control on every tab.
final class NavigationUITests: SteadyUITestCase {

    @MainActor
    func test16_dangerReachableFromEveryTab() {
        let app = launch(["-region", "US"])
        XCTAssertTrue(app.waitFor("home.inDanger"), "Danger button missing on Home")
        for tab in 1...4 {
            app.openTab(tab)
            app.tapElement("nav.inDanger")
            XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911", "Crisis screen not opened from tab \(tab)")
            app.tapElement("crisis.close")
        }
    }

    @MainActor
    func test17_homeSafetyCardAndLibraryInToolkit() {
        let app = launch()
        app.tapElement("home.safety")
        XCTAssertTrue(app.waitFor("safety.inDanger"), "Safety screen did not open from the Home card")
        XCTAssertTrue(app.waitFor("nav.inDanger"), "Danger control missing on a pushed screen")

        app.openTab(0)
        app.tapElement("home.exercises")
        let anyRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "library.row.")).firstMatch
        XCTAssertTrue(anyRow.waitForExistence(timeout: 15), "Library did not open in Toolkit")
    }
}
