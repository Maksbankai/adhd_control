import XCTest

/// "I am stuck" and "a calm minute": activities walked to their end with real taps and drags.
final class MiniOrderUITests: SteadyUITestCase {

    @MainActor
    private func waitUntilEnabled(_ id: String, _ app: XCUIApplication) {
        let node = app.node(id)
        XCTAssertTrue(node.waitForExistence(timeout: 10), "\(id) is missing")
        let ready = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: node)
        wait(for: [ready], timeout: 15)
    }

    @MainActor
    func test70_oneThingStaysAndTheRestGetsItsTime() {
        let app = launch()
        app.openMiniGame("onlyOne")
        type("call mum", into: "mini.one.text", app)
        app.tapElement("mini.one.add")
        app.tapElement("mini.one.example")
        app.tapElement("mini.one.example")
        app.tapElement("mini.one.all")
        app.tapElement("mini.one.note")
        app.tapElement("mini.one.when.tomorrow")
        Thread.sleep(forTimeInterval: 1.2)
        app.tapElement("mini.one.when.never")
        app.tapElement("mini.one.remind.yes")
        XCTAssertTrue(app.waitForLabel("mini.title", "There is one thing on the desk."))
        app.tapElement("mini.one.cut")
        XCTAssertTrue(app.waitFor("mini.cut.piece"), "The thing did not get to the knife")
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "mini.waiting.item").count, 1)
    }

    @MainActor
    func test71_aThingFromTheDrawerWaitsLongerOrGoesAway() {
        let app = launch(["-seed", "drawerReady"])
        app.tapElement("home.waiting")
        XCTAssertTrue(app.waitForLabel("mini.title", "This is back from the drawer."))
        app.tapElement("mini.one.notNow")
        app.tapElement("mini.one.later.week")
        XCTAssertTrue(app.waitFor("home.emergency"))
        app.openMiniList()
        app.tapElement("mini.waiting.item")
        XCTAssertTrue(app.waitForLabel("mini.title", "It is in the drawer."))
        app.tapElement("mini.one.notNow")
        app.tapElement("mini.one.later.never")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.onlyOne"))
        XCTAssertFalse(app.node("mini.waiting.item").exists)
    }

    @MainActor
    func test72_theGuessIsComparedWithTheRealTime() {
        let app = launch(["-seed", "guesses"])
        app.openMiniGame("howLong")
        XCTAssertTrue(app.waitFor("mini.long.dial"))
        XCTAssertTrue(app.hasStaticText(containing: "about 30 min"), "The own ruler is missing")
        app.tapElement("mini.long.more")
        XCTAssertTrue(app.waitForLabel("mini.long.value", "25 min"))
        // A quarter to.
        app.node("mini.long.dial").coordinate(withNormalizedOffset: CGVector(dx: 0.14, dy: 0.5)).tap()
        XCTAssertTrue(app.waitForLabel("mini.long.value", "45 min"))
        app.tapElement("mini.long.start")
        app.tapElement("mini.remind.ask")
        XCTAssertTrue(app.waitFor("mini.remind.note"))
        app.tapElement("mini.close")

        // The clock goes on, and the list leads back to it instead of a new one.
        app.tapElement("mini.row.howLong")
        app.tapElement("mini.long.done")
        XCTAssertTrue(app.waitForLabel("mini.notAGrade", "This is not a grade"))
        app.tapElement("mini.long.fix")
        app.tapElement("mini.long.more")
        app.tapElement("mini.long.fix.save")
        XCTAssertTrue(app.waitFor("mini.notAGrade"))
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.howLong"))
        XCTAssertFalse(app.node("mini.waiting.item").exists)
    }

    @MainActor
    func test73_theClockRunsWhileTheAppIsClosed() {
        let app = launch(["-seed", "clockRunning"])
        app.tapElement("home.waiting")
        XCTAssertTrue(app.waitForLabel("mini.title", "The time you guessed has passed."))
        app.tapElement("mini.long.done")
        XCTAssertTrue(app.waitFor("mini.notAGrade"))
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))
        XCTAssertFalse(app.node("home.waiting").exists)
    }

    @MainActor
    func test74_theBookmarkClosesTheBookAndLeadsBack() {
        let app = launch()
        app.openMiniGame("bookmark")
        app.tapElement("mini.mark.place.mail")
        type("read the last line", into: "mini.mark.move.text", app)
        app.tapElement("mini.mark.next")
        let book = app.node("mini.mark.book")
        XCTAssertTrue(book.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        let ribbon = book.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.2))
        ribbon.press(forDuration: 0.1, thenDragTo: ribbon.withOffset(CGVector(dx: 0, dy: 210)))
        app.tapElement("mini.mark.when.halfHour")

        app.tapElement("mini.waiting.item")
        XCTAssertTrue(app.waitForLabel("mini.title", "First move: read the last line"))
        app.tapElement("mini.mark.do")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.bookmark"))
        XCTAssertFalse(app.node("mini.waiting.item").exists)
    }

    @MainActor
    func test75_theFirstPlanIsMadeAndRehearsedThreeTimes() {
        let app = launch()
        app.openMiniGame("rehearsal")
        XCTAssertTrue(app.waitForLabel("mini.title", "Choose your first plan."))
        app.tapElement("mini.stage.own")
        type("someone shouts", into: "mini.stage.cue.text", app)
        app.tapElement("mini.stage.next")
        type("I leave the room", into: "mini.stage.action.text", app)
        app.tapElement("mini.stage.next")
        for _ in 0..<3 {
            waitUntilEnabled("mini.stage.act", app)
            app.tapElement("mini.stage.act")
        }
        XCTAssertTrue(app.waitForLabel("mini.title", "This move is rehearsed now."))
        app.tapElement("mini.again")
        XCTAssertTrue(app.waitForLabel("mini.title", "Which plan shall we practise?"), "The plan was not kept")
        app.tapElement("mini.stage.plan")
        XCTAssertTrue(app.waitFor("mini.stage.curtain"))
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("mini.row.rehearsal"), "Closing the stage asked a question")
    }

    @MainActor
    func test76_theFingerRestsAndTheMomentIsDrawn() {
        let app = launch()
        app.openMiniGame("stayGood")
        let place = app.node("mini.good.place.1")
        XCTAssertTrue(place.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        place.press(forDuration: 2)
        XCTAssertTrue(app.waitForLabel("mini.title", "What could you hear?"), "Resting the finger did nothing")
        app.tapElement("mini.good.answer.0")
        app.tapElement("mini.good.show")
        app.tapElement("mini.good.answer.0")
        app.tapElement("mini.good.enough")
        XCTAssertTrue(app.waitForLabel("mini.title", "Golden light, laughter."))
        app.tapElement("mini.done")

        app.tapElement("mini.row.stayGood")
        app.tapElement("mini.good.album")
        XCTAssertTrue(app.waitForLabel("mini.title", "Golden light, laughter."))
        app.tapElement("mini.good.delete")
        app.tapElement("mini.good.none")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.stayGood"))
    }

    @MainActor
    func test77_theGlassShowsItWasNicerThanExpected() {
        let app = launch()
        app.openMiniGame("niceGuess")
        app.tapElement("mini.nice.idea.tea")
        app.tapElement("mini.nice.less")
        XCTAssertTrue(app.waitForLabel("mini.nice.value", "1"))
        app.tapElement("mini.nice.this")
        app.tapElement("mini.nice.back")
        app.node("mini.nice.glass").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        app.tapElement("mini.nice.that")
        XCTAssertTrue(app.waitForLabel("mini.title", "It was nicer than your head said."))
        XCTAssertTrue(app.waitFor("mini.notAGrade"))
        app.tapElement("mini.done")

        app.tapElement("mini.row.niceGuess")
        XCTAssertTrue(app.waitFor("mini.nice.idea.tea"))
        XCTAssertTrue(app.hasStaticText(containing: "nicer than your head said: tea"), "The good surprise is forgotten")
        app.tapElement("mini.close")
        XCTAssertFalse(app.node("mini.waiting.item").exists)
    }

    @MainActor
    func test78_everyActivityCanBeLeftAtOnceWithoutQuestions() {
        let app = launch()
        app.openMiniList()
        for id in onlyAsked(["onlyOne", "howLong", "bookmark", "rehearsal", "stayGood", "niceGuess"]) {
            app.tapElement("mini.row.\(id)")
            XCTAssertTrue(app.waitFor("mini.title"), "\(id) did not open")
            app.tapElement("mini.close")
            XCTAssertTrue(app.waitFor("mini.row.\(id)"), "\(id) did not close")
        }
    }
}
