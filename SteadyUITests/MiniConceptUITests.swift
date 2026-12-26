import XCTest

/// 32–38: every one is walked by hand once, together with the ways out at its side.
final class MiniConceptUITests: SteadyUITestCase {
    /// A place in a drawing that is scaled into the middle of its element (see `MiniBoard`).
    @MainActor
    private func place(_ x: CGFloat, _ y: CGFloat, of size: CGSize, in board: XCUIElement) -> XCUICoordinate {
        let frame = board.frame
        let scale = min(frame.width / size.width, frame.height / size.height)
        let inside = CGVector(dx: (frame.width - size.width * scale) / 2 + x * scale,
                              dy: (frame.height - size.height * scale) / 2 + y * scale)
        return board.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(inside)
    }

    @MainActor
    private func open(_ game: String, board: String? = nil, _ app: XCUIApplication) {
        app.openMiniGame(game)
        XCTAssertTrue(app.waitFor("mini.title"), "\(game) did not open")
        guard let board else { return }
        XCTAssertTrue(app.waitFor(board), "\(board) is missing")
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// The common ending, then back on the list.
    @MainActor
    private func rate(_ game: String, end: String, _ app: XCUIApplication) {
        XCTAssertTrue(app.waitFor("mini.rate.lighter"), "\(game) has no ending")
        XCTAssertTrue(app.staticTexts[end].exists, "The ending says something else")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.\(game)"))
    }

    // MARK: 32 Reflektor

    @MainActor
    func test80_theLightTurnsToTheHall() {
        let app = launch()
        open("spotlight", board: "mini.light.hall", app)
        let hall = app.node("mini.light.hall"), size = CGSize(width: 360, height: 420)
        XCTAssertFalse(app.node("mini.light.off").exists, "Finished before looking at the hall")
        // From the stage over the first row, all in one move.
        place(180, 180, of: size, in: hall)
            .press(forDuration: 0.1, thenDragTo: place(68, 268, of: size, in: hall), withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(app.waitForLabel("mini.title", "Everyone is busy inside their own head."), "The light does not follow the finger")
        let first = hall.label
        app.tapElement("mini.light.move")
        XCTAssertNotEqual(hall.label, first, "Nobody else was lit")
        for _ in 0..<2 { app.tapElement("mini.light.move") }
        if !app.node("mini.light.off").waitForExistence(timeout: 2) { app.tapElement("mini.light.move") }
        XCTAssertTrue(app.waitForLabel("mini.title", "Nobody here is watching the replay."))
        app.tapElement("mini.light.off")
        rate("spotlight", end: "The lamp was in your hands all along.", app)
    }

    @MainActor
    func test81_whenItReallyHurtSomebodyThereIsAnApology() {
        let app = launch()
        open("spotlight", board: "mini.light.hall", app)
        app.tapElement("mini.light.hurt")
        XCTAssertTrue(app.waitForElementToGo("mini.light.hall"))
        XCTAssertTrue(app.waitFor("mini.title"))
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("mini.row.spotlight"))
    }

    // MARK: 33 Druga połowa

    @MainActor
    func test82_theRuinedPieceOfTheDayIsTornOff() {
        let app = launch()
        open("secondHalf", board: "mini.half.sheet", app)
        let sheet = app.node("mini.half.sheet"), size = CGSize(width: 360, height: 410)
        let from = place(180, 90, of: size, in: sheet)
        // A light touch does not tear paper.
        from.press(forDuration: 0.1, thenDragTo: place(205, 90, of: size, in: sheet))
        XCTAssertFalse(app.node("mini.half.option.0").waitForExistence(timeout: 1.5), "Torn by accident")
        from.press(forDuration: 0.1, thenDragTo: place(330, 60, of: size, in: sheet))
        XCTAssertTrue(app.waitFor("mini.half.option.0"), "The page cannot be torn by hand")
        XCTAssertTrue(sheet.label.hasPrefix("Today, from"))
        app.tapElement("mini.half.option.2")
        app.tapElement("mini.half.other")
        type("feed the cat", into: "mini.half.own", app)
        app.tapElement("mini.half.next")
        app.tapElement("mini.half.go")
        XCTAssertTrue(app.waitFor("mini.rate.lighter"))
        XCTAssertTrue(app.hasStaticText(containing: "Today starts at"))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.secondHalf"))
    }

    // MARK: 34 Sitko

    @MainActor
    func test83_theGrainStaysInTheSieve() {
        let app = launch()
        open("sieve", app)
        XCTAssertFalse(app.node("mini.sieve.pour").isEnabled, "There is nothing to pour yet")
        app.tapElement("mini.sieve.sample")
        app.tapElement("mini.sieve.pour")
        XCTAssertTrue(app.waitForLabel("mini.title", "Shake the sieve"))
        Thread.sleep(forTimeInterval: 0.6)
        let piece = app.node("mini.sieve.piece.0").frame
        let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        for swing in 0..<6 where app.node("mini.title").label == "Shake the sieve" {
            let left = origin.withOffset(CGVector(dx: 90, dy: piece.maxY)), right = origin.withOffset(CGVector(dx: 300, dy: piece.maxY))
            (swing.isMultiple(of: 2) ? left : right).press(forDuration: 0.05, thenDragTo: swing.isMultiple(of: 2) ? right : left)
        }
        XCTAssertTrue(app.waitForLabel("mini.title", "One grain is left."), "The sieve does not answer to shaking")
        XCTAssertTrue(app.waitForLabel("mini.sieve.piece.0", "The report is late"), "The grain still has dust on it")
        XCTAssertEqual(app.valueOf("mini.sieve.piece.1"), "dust")
        // The first guess can be wrong.
        app.tapElement("mini.sieve.piece.0")
        XCTAssertTrue(app.waitForLabel("mini.title", "Nothing is left."))
        Thread.sleep(forTimeInterval: 0.6)
        app.tapElement("mini.sieve.piece.0")
        XCTAssertTrue(app.waitForLabel("mini.title", "One grain is left."))
        app.tapElement("mini.sieve.next")
        app.tapElement("mini.sieve.answer.ask")
        rate("sieve", end: "The grain is yours. The dust is not.", app)
    }

    @MainActor
    func test84_contemptIsNotSievedAndOnlyDustIsAnEndingToo() {
        let app = launch(["-region", "PL"])
        open("sieve", app)
        app.tapElement("mini.sieve.notCriticism")
        XCTAssertTrue(app.waitForLabel("mini.title", "It was contempt."))
        app.tapElement("mini.sieve.talk")
        XCTAssertTrue(app.waitFor("mini.help.violence"), "No line for violence at home")
        app.tapElement("mini.help.back")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.sieve"))

        app.tapElement("mini.row.sieve")
        type("You are useless", into: "mini.sieve.text", app)
        app.tapElement("mini.sieve.pour")
        app.tapElement("mini.sieve.shake")
        XCTAssertTrue(app.waitForLabel("mini.title", "Nothing is left."))
        app.tapElement("mini.sieve.fine")
        rate("sieve", end: "It was only dust.", app)
    }

    // MARK: 35 Wieszak

    @MainActor
    func test85_masksGoOnTheirHooksOneByOne() {
        let app = launch()
        open("hanger", app)
        XCTAssertFalse(app.node("mini.hanger.have").isEnabled)
        for mask in ["smile", "hear", "still", "ease"] { app.tapElement("mini.hanger.mask.\(mask)") }
        XCTAssertFalse(app.node("mini.hanger.mask.interrupt").isEnabled, "More than four")
        app.tapElement("mini.hanger.mask.ease")
        app.tapElement("mini.hanger.have")
        let rack = app.node("mini.hanger.rack"), size = CGSize(width: 360, height: 420)
        XCTAssertTrue(rack.waitForExistence(timeout: 10))
        XCTAssertTrue(app.waitForLabel("mini.title", "Take off: sitting still."), "The last one is not on top")
        Thread.sleep(forTimeInterval: 0.6)
        // Lifted only a little, it falls back.
        place(180, 260, of: size, in: rack).press(forDuration: 0.1, thenDragTo: place(180, 220, of: size, in: rack))
        XCTAssertEqual(app.node("mini.title").label, "Take off: sitting still.")
        place(180, 260, of: size, in: rack)
            .press(forDuration: 0.1, thenDragTo: place(180, 90, of: size, in: rack), withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(app.waitForLabel("mini.title", "Take off: pretending I heard."), "It cannot be lifted by hand")
        for _ in 0..<2 {
            Thread.sleep(forTimeInterval: 0.8)
            app.tapElement("mini.hanger.hang")
        }
        XCTAssertTrue(app.waitForLabel("mini.title", "What is underneath is you too."))
        app.tapElement("mini.hanger.real.shoes")
        rate("hanger", end: "The shift is over.", app)
    }

    @MainActor
    func test86_behindGlassLeadsToTheHands() {
        let app = launch()
        open("hanger", app)
        app.tapElement("mini.hanger.glass")
        XCTAssertTrue(app.waitForElementToGo("mini.hanger.have"))
        XCTAssertTrue(app.waitFor("mini.title"))
        app.tapElement("mini.close")
        XCTAssertTrue(app.waitFor("mini.row.hanger"))
    }

    // MARK: 36 Zapukaj

    @MainActor
    func test87_boxesGoAwayAndTheDoorOpensAfterThreeKnocks() {
        let app = launch()
        open("knock", app)
        app.tapElement("mini.knock.no")
        XCTAssertTrue(app.waitFor("mini.knock.box.2"))
        Thread.sleep(forTimeInterval: 0.6)
        for (box, way) in [(2, 170.0), (0, -170), (1, 170)] {
            let node = app.node("mini.knock.box.\(box)")
            let from = node.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: way, dy: 0)))
            XCTAssertTrue(app.waitForElementToGo("mini.knock.box.\(box)"), "Box \(box) cannot be moved by hand")
        }
        XCTAssertTrue(app.waitForLabel("mini.title", "Knock three times."))
        Thread.sleep(forTimeInterval: 0.6)
        // Twice on the door itself, once with the button.
        let title = app.node("mini.title").frame, button = app.node("mini.knock.tap").frame
        let door = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: button.midX, dy: (title.maxY + button.minY) / 2))
        for _ in 0..<2 {
            door.tap()
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertFalse(app.node("mini.knock.message").exists)
        app.tapElement("mini.knock.tap")
        XCTAssertTrue(app.waitFor("mini.knock.message"), "The door does not hear the hand")
        let first = app.node("mini.knock.message").label
        app.tapElement("mini.knock.other")
        XCTAssertNotEqual(app.node("mini.knock.message").label, first)
        app.tapElement("mini.knock.copy")
        rate("knock", end: "The boxes stood on your side.", app)
    }

    @MainActor
    func test88_aClosedDoorStaysClosed() {
        let app = launch(["-region", "PL"])
        open("knock", app)
        app.tapElement("mini.knock.unsafe")
        XCTAssertTrue(app.waitForLabel("mini.title", "The door stays closed."))
        app.tapElement("mini.harm.link")
        XCTAssertTrue(app.waitFor("mini.help.violence"), "No line for violence at home")
        app.tapElement("mini.help.back")
        app.tapElement("mini.close")
        app.tapElement("mini.row.knock")
        app.tapElement("mini.knock.yes")
        XCTAssertFalse(app.node("mini.knock.push").exists, "Boxes are moved although the person asked not to write")
        app.tapElement("mini.knock.fine")
        rate("knock", end: "Missing them can stay on this side.", app)
    }

    // MARK: 37 Łańcuszek

    @MainActor
    func test89_theDoorStopsOnItsChain() {
        let app = launch(["-region", "PL"])
        open("doorChain", app)
        app.tapElement("mini.chain.afraid")
        XCTAssertTrue(app.waitFor("mini.help.violence"), "No line for violence at home")
        app.tapElement("mini.help.back")
        app.tapElement("mini.chain.option.1")
        let door = app.node("mini.chain.door"), size = CGSize(width: 360, height: 410)
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(app.valueOf("mini.chain.door"), "Not today")
        place(180, 300, of: size, in: door).press(forDuration: 0.1, thenDragTo: place(330, 300, of: size, in: door))
        XCTAssertEqual(app.valueOf("mini.chain.door"), "A little", "The door does not follow the finger")
        XCTAssertEqual(app.node("mini.chain.phrase").label, "I can do two hours, in the morning.")
        app.tapElement("mini.chain.place.0")
        XCTAssertTrue(app.waitForLabel("mini.chain.phrase", "I will not help this time. Fingers crossed."))
        app.tapElement("mini.chain.copy")
        rate("doorChain", end: "The door is in one piece. So are you.", app)
    }

    // MARK: 38 Nić

    @MainActor
    func test90_theThreadIsKeptAndDeleted() {
        let app = launch()
        open("thread", board: "mini.thread.string", app)
        app.tapElement("mini.thread.option.1")
        type("black tea", into: "mini.thread.own", app)
        app.tapElement("mini.thread.next")
        app.tapElement("mini.thread.skip")
        app.tapElement("mini.thread.option.0")
        XCTAssertTrue(app.waitForLabel("mini.title", "Pull the thread."))
        Thread.sleep(forTimeInterval: 0.8)
        let string = app.node("mini.thread.string"), size = CGSize(width: 360, height: 330)
        XCTAssertEqual(string.label, "A thread with beads: old rock, black tea, untangle cables")
        place(150, 175, of: size, in: string).press(forDuration: 0.1, thenDragTo: place(340, 175, of: size, in: string))
        XCTAssertTrue(app.waitForLabel("mini.title", "It holds."), "The thread cannot be pulled by hand")
        app.tapElement("mini.thread.keep")
        rate("thread", end: "All of this is you, for a long time now.", app)

        app.tapElement("mini.row.thread")
        XCTAssertTrue(app.waitForLabel("mini.title", "Your thread still holds."))
        XCTAssertTrue(app.node("mini.thread.string").label.contains("black tea"))
        app.tapElement("mini.thread.delete")
        XCTAssertTrue(app.waitForLabel("mini.thread.string", "A thread and a needle"))
        app.tapElement("mini.close")
        app.tapElement("mini.row.thread")
        XCTAssertTrue(app.waitFor("mini.thread.skip"), "The deleted thread came back")
    }

    @MainActor
    func test91_nothingComesToMindIsAnEndingToo() {
        let app = launch()
        open("thread", board: "mini.thread.string", app)
        for _ in 0..<4 {
            app.tapElement("mini.thread.skip")
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTAssertTrue(app.waitFor("mini.done"))
        XCTAssertFalse(app.node("mini.rate.lighter").exists, "There is nothing to rate")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.thread"))
    }

    // MARK: Leaving

    @MainActor
    func test92_theyCanBeLeftAtOnceAndAskOnlyAboutWords() {
        let app = launch()
        app.openMiniList()
        for id in ["doorChain", "spotlight", "sieve", "thread", "secondHalf", "knock", "hanger"] {
            app.tapElement("mini.row.\(id)")
            XCTAssertTrue(app.waitFor("mini.title"), "\(id) did not open")
            app.tapElement("mini.close")
            XCTAssertTrue(app.waitFor("mini.row.\(id)"), "\(id) did not close")
        }
        app.tapElement("mini.row.thread")
        app.tapElement("mini.thread.option.0")
        app.tapElement("mini.close")
        let confirm = app.buttons["Close and delete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "The beads were lost without asking")
        confirm.tap()
        app.tapElement("mini.row.thread")
        XCTAssertTrue(app.waitForLabel("mini.thread.string", "A thread and a needle"), "A thread nobody kept is still here")
    }

    /// Words about ending one's life are not a task, a request or a bead.
    @MainActor
    func test93_dangerousWordsLeadToPeople() {
        let app = launch()
        open("secondHalf", board: "mini.half.sheet", app)
        app.tapElement("mini.half.tear")
        type("kill myself", into: "mini.half.own", app)
        app.tapElement("mini.half.next")
        XCTAssertTrue(app.waitFor("crisis.close"), "The words became a plan for the day")
        app.tapElement("crisis.close")
        XCTAssertTrue(app.waitFor("mini.half.next"), "The activity is gone")
    }
}
