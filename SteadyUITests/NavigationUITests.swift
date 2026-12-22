import XCTest

/// Three places, SOS in all of them, and the way to everything that left the first screen.
final class NavigationUITests: SteadyUITestCase {

    @MainActor
    func test16_dangerReachableFromEveryTab() {
        let app = launch(["-region", "US"])
        for tab in XCUIApplication.Tab.allCases {
            app.openTab(tab)
            app.tapElement("nav.inDanger")
            XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911", "Crisis screen not opened from \(tab)")
            app.tapElement("crisis.close")
        }
    }

    @MainActor
    func test17_toolsLeadToThePlanPeopleAndExercises() {
        let app = launch()
        app.openTab(.tools)
        app.tapElement("tools.safetyPlan")
        app.tapElement("plan.coping.row")
        app.node("plan.coping").typeText("Walk")
        app.tapElement("plan.done")
        XCTAssertTrue(app.staticTexts["Walk"].waitForExistence(timeout: 10), "The plan did not keep the text")
        XCTAssertTrue(app.node("nav.inDanger").isHittable, "SOS missing on a pushed screen")

        // The current tab goes back to its first screen.
        app.openTab(.tools)
        app.tapElement("tools.stage.regulate")
        app.tapElement("library.row.breathSlowExhale")
        XCTAssertTrue(app.waitFor("exercise.start"))
    }

    @MainActor
    func test18_libraryExerciseRunsAndMakesWorseOffersAnother() {
        let app = launch()
        app.openTab(.tools)
        app.tapElement("tools.library")
        app.tapElement("library.search")
        app.node("library.search").typeText("breath")
        app.tapElement("library.row.breathSlowExhale")
        app.tapElement("exercise.favourite")
        app.tapElement("exercise.start")
        XCTAssertEqual(app.valueOf("library.exercise"), "breathSlowExhale")
        XCTAssertTrue(app.waitFor("library.inDanger"), "SOS missing in the player")
        app.tapElement("exercise.done")
        app.tapElement("library.feedback.worse")
        XCTAssertTrue(app.waitFor("library.stop"))
        app.tapElement("library.stop")
        app.openTab(.tools)
        XCTAssertTrue(app.waitFor("toolkit.favourite.breathSlowExhale"), "Favourite missing in Tools")
    }

    @MainActor
    func test19_letGoOfAThought() {
        let app = launch()
        app.openTab(.tools)
        app.tapElement("tools.letGo")
        app.tapElement("thought.field")
        app.node("thought.field").typeText("test thought")
        app.tapElement("thought.release")
        XCTAssertTrue(app.waitFor("thought.released"), "The thought was not released")
        app.tapElement("thought.done")
        XCTAssertTrue(app.waitFor("tools.letGo"))
    }

    @MainActor
    func test20_planAndNoteCanBeWrittenAndDeleted() {
        let app = launch()
        app.openTab(.tools)
        app.tapElement("toolkit.addPlan")
        app.tapElement("plan.idea.0")
        app.tapElement("plan.save")
        app.tapElement("toolkit.plan")
        app.tapElement("plan.delete")
        XCTAssertTrue(app.node("toolkit.plan").waitForNonExistence(timeout: 10))

        app.openTab(.journal)
        app.tapElement("journal.add")
        app.tapElement("journal.emotion.sad")
        app.tapElement("journal.save")
        app.tapElement("journal.entry")
        app.tapElement("journal.delete")
        XCTAssertTrue(app.node("journal.entry").waitForNonExistence(timeout: 10))
    }
}
