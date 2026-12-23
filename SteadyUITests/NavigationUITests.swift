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

    @MainActor
    func test18_dragPearlOntoPlanOpensSafety() {
        let app = launch()
        let pearl = app.node("home.pearl")
        let plan = app.node("home.safety")
        XCTAssertTrue(pearl.waitForExistence(timeout: 15), "Pearl missing on Start")
        XCTAssertTrue(plan.waitForExistence(timeout: 5))
        pearl.press(forDuration: 0.1, thenDragTo: plan)
        XCTAssertTrue(app.waitFor("safety.inDanger"), "Dragging the pearl onto Plan did not open the safety plan")
    }

    @MainActor
    func test19_tapPearlLetsGoOfAThought() {
        let app = launch()
        app.tapElement("home.pearl")
        XCTAssertTrue(app.waitFor("pearl.close"), "Tapping the pearl did not open the let-go screen")
        XCTAssertTrue(app.waitFor("pearl.inDanger"), "SOS missing on the full-screen pearl")
        let field = app.node("pearl.thought")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("test thought")
        app.node("pearl.title").tap() // dismiss the keyboard so the button is visible
        app.tapElement("pearl.release")
        XCTAssertTrue(app.waitFor("pearl.released", timeout: 10), "The thought was not released")
        app.tapElement("pearl.close")
        XCTAssertTrue(app.waitFor("home.emergency"), "Did not return to Start")
    }
}
