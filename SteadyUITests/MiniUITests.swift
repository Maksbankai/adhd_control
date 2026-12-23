import XCTest

/// Every mini activity is walked to its end with real taps and drags, left in the middle and entered again.
final class MiniUITests: SteadyUITestCase {

    @MainActor
    func test30_pearlOffersASituationAndSOSGivesItBack() {
        let app = launch(["-region", "US"])
        app.tapElement("home.pearl")
        XCTAssertTrue(app.waitFor("mini.draw.me"), "The pearl did not offer an activity")
        app.tapElement("mini.draw.other")
        app.tapElement("mini.inDanger")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911")
        app.tapElement("crisis.close")
        app.tapElement("mini.draw.me")
        app.tapElement("mini.favourite")
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("home.emergency"), "Did not return to Start")

        app.openMiniList()
        let saved = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "mini.favourite.")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 10), "The favourite is not in the list")
    }

    @MainActor
    func test31_veryStrongGoesStraightToTheDrum() {
        let app = launch()
        app.tapElement("home.pearl")
        app.tapElement("mini.draw.strong")
        XCTAssertTrue(app.waitFor("mini.rhythm.drum"))
    }

    @MainActor
    func test32_rhythmFollowsTheTapsAndSlowsDown() {
        let app = launch()
        app.openMiniGame("slowerRhythm")
        let drum = app.node("mini.rhythm.drum")
        XCTAssertTrue(drum.waitForExistence(timeout: 10))
        let title = app.node("mini.title")
        for _ in 0..<30 where title.label.hasPrefix("Tap") { drum.tap() }
        XCTAssertFalse(title.label.hasPrefix("Tap"), "The drum did not react to taps")
        XCTAssertTrue(app.waitForLabel("mini.title", "It is slower here.", timeout: 30))
        app.tapElement("mini.rhythm.enough")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.slowerRhythm"))
    }

    @MainActor
    func test33_drumLeadsWithoutTappingAndWorseOffersPeople() {
        let app = launch(["-region", "US"])
        app.openMiniGame("slowerRhythm")
        app.tapElement("mini.rhythm.lead")
        XCTAssertTrue(app.waitForLabel("mini.title", "It is slower here.", timeout: 30))
        app.tapElement("mini.rhythm.enough")
        app.tapElement("mini.rate.worse")
        XCTAssertTrue(app.waitFor("mini.offer"))
        app.tapElement("mini.enough")
        app.tapElement("mini.talk")
        app.tapElement("crisis.close")
        app.tapElement("mini.plan")
        XCTAssertTrue(app.waitFor("safety.inDanger"), "The safety plan did not open")
    }

    @MainActor
    func test34_letterWaitsAndIsThrownAway() {
        let app = launch()
        app.openMiniGame("waitingRoom")
        let field = app.node("mini.wait.text")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Thanks for nothing")
        app.tapElement("mini.wait.next")
        app.tapElement("mini.wait.when.hour")
        app.tapElement("mini.remind.ask")
        app.tapElement("mini.remind.done")

        app.tapElement("mini.waiting.item")
        app.tapElement("mini.wait.openAnyway")
        XCTAssertTrue(app.waitFor("mini.wait.letter"))
        app.tapElement("mini.wait.trash")
        app.tapElement("mini.rate.same")
        app.tapElement("mini.enough")
        XCTAssertTrue(app.waitFor("mini.row.waitingRoom"))
        XCTAssertFalse(app.node("mini.waiting.item").exists, "The letter is still there")
    }

    @MainActor
    func test35_letterThatCameBackIsWrittenDifferently() {
        let app = launch(["-seed", "letterReady"])
        app.tapElement("home.waiting")
        XCTAssertTrue(app.waitFor("mini.wait.letter"))
        app.tapElement("mini.wait.rewrite")
        let field = app.node("mini.wait.calmer")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("I felt alone with it")
        app.tapElement("mini.wait.rewrite.copy")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))
        XCTAssertFalse(app.node("home.waiting").exists, "The letter is still waiting")
    }

    @MainActor
    func test36_closingAsksOnlyWhenWordsWouldBeLost() {
        let app = launch()
        app.openMiniGame("waitingRoom")
        let field = app.node("mini.wait.text")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Draft")
        app.tapElement("mini.close")
        let confirm = app.buttons["Close and delete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Closed without asking")
        confirm.tap()
        XCTAssertTrue(app.waitFor("mini.row.waitingRoom"))
        app.tapElement("mini.row.waitingRoom")
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("mini.row.waitingRoom"), "An empty sheet needs no question")
    }

    @MainActor
    func test37_loafIsCutByHandAndByButtonThenTwoMinutes() {
        let app = launch()
        app.openMiniGame("cutting")
        app.tapElement("mini.cut.room")
        let loaf = app.node("mini.cut.loaf")
        XCTAssertTrue(loaf.waitForExistence(timeout: 10))
        loaf.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            .press(forDuration: 0.05, thenDragTo: loaf.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(app.waitForLabel("mini.title", "Only the floor"), "The knife did not cut")
        app.tapElement("mini.cut.cut")
        XCTAssertTrue(app.waitForLabel("mini.title", "Pick the clothes up off the floor"))
        app.tapElement("mini.cut.cut")
        XCTAssertTrue(app.waitForLabel("mini.title", "Pick up one sock"))
        app.tapElement("mini.cut.go")
        XCTAssertTrue(app.waitForLabel("mini.title", "Started.", timeout: 20), "The two minutes did not end")
        app.tapElement("mini.done")
        XCTAssertFalse(app.node("mini.waiting.item").exists, "The finished timer is still listed")
    }

    @MainActor
    func test38_ownTaskIsCutToItsFirstMove() {
        let app = launch()
        app.openMiniGame("cutting")
        app.tapElement("mini.cut.own")
        let field = app.node("mini.cut.task")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Tax form")
        app.tapElement("mini.cut.start")
        app.tapElement("mini.cut.hint.3")
        app.tapElement("mini.cut.cut")
        XCTAssertTrue(app.waitForLabel("mini.title", "Open it and look"))
        app.tapElement("mini.cut.notToday")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.cutting"))
    }
}

@MainActor
extension XCUIApplication {
    /// Zestaw, Mini.
    func openMiniList() {
        openTab(1)
        let segment = buttons["Mini"].firstMatch
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "Mini segment missing")
        segment.tap()
    }

    func openMiniGame(_ id: String) {
        openMiniList()
        tapElement("mini.row.\(id)")
    }
}
