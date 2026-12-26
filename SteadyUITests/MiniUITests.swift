import XCTest

/// Every mini activity is walked to its end with real taps and drags, left in the middle and entered again.
final class MiniUITests: SteadyUITestCase {

    @MainActor
    func test31_veryStrongGoesStraightToAnActivity() {
        let app = launch()
        app.tapElement("home.pearl")
        app.tapElement("mini.draw.strong")
        // Any of the activities that need no thinking.
        let objects = ["mini.rhythm.drum", "mini.puzzle.table", "mini.hum.string", "mini.room.lamp", "mini.warm.thing"]
        let any = app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", objects)).firstMatch
        XCTAssertTrue(any.waitForExistence(timeout: 15), "Very strong did not start an activity")
        XCTAssertFalse(app.node("mini.draw.me").exists)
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

    // MARK: Stage 2

    @MainActor
    func test40_puzzlePiecesMoveByHandAndHintsFinishIt() {
        let app = launch(["-timeScale", "1"])
        app.openMiniGame("puzzle")
        XCTAssertTrue(app.waitForLabel("mini.title", "Fit these into the frame"))
        app.tapElement("mini.puzzle.hint")
        let piece = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND value == %@", "mini.puzzle.piece.", "In the frame")).firstMatch
        XCTAssertTrue(piece.waitForExistence(timeout: 10), "The hint placed nothing")
        let id = piece.identifier

        // Out of the frame and back. A piece can be hollow in the middle, so look for a spot it covers.
        let table = app.node("mini.puzzle.table")
        let below = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97))
        var hold = CGVector(dx: 0.5, dy: 0.5)
        var home = CGPoint.zero
        for spot in [(0.5, 0.5), (0.2, 0.2), (0.8, 0.2), (0.2, 0.8), (0.8, 0.8)] {
            hold = CGVector(dx: spot.0, dy: spot.1)
            let from = app.node(id).coordinate(withNormalizedOffset: hold)
            home = from.screenPoint
            from.press(forDuration: 0.1, thenDragTo: below)
            if app.valueOf(id) == "Below the frame" { break }
        }
        XCTAssertEqual(app.valueOf(id), "Below the frame", "The piece could not be dragged out")
        Thread.sleep(forTimeInterval: 0.6)
        let target = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: home.x - app.frame.minX, dy: home.y - app.frame.minY + 26))
        app.node(id).coordinate(withNormalizedOffset: hold).press(forDuration: 0.1, thenDragTo: target)
        XCTAssertEqual(app.valueOf(id), "In the frame", "The piece could not be dragged in")

        let title = app.node("mini.title")
        for _ in 0..<8 where title.label == "Fit these into the frame" {
            app.tapElement("mini.puzzle.hint")
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(app.waitForLabel("mini.title", "Another one. No rush."), "The puzzle did not finish")
        app.tapElement("mini.puzzle.enough")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.puzzle"))
    }

    @MainActor
    func test41_puzzleSuggestsABreakAfterThreeMinutes() {
        let app = launch(["-timeScale", "60"])
        app.openMiniGame("puzzle")
        XCTAssertTrue(app.waitForLabel("mini.title", "Three minutes. This is a good place for a break.", timeout: 20))
        XCTAssertTrue(app.node("mini.puzzle.table").exists, "The puzzle must stay until the person has had enough")
    }

    @MainActor
    func test42_fiveHumsAndTheWayOutWhenDizzy() {
        let app = launch()
        app.openMiniGame("humming")
        let string = app.node("mini.hum.string")
        XCTAssertTrue(string.waitForExistence(timeout: 10))
        string.tap()
        XCTAssertTrue(app.waitForLabel("mini.title", "Hold it a little longer"), "A slip counted as a hum")
        for count in 1...5 {
            string.press(forDuration: 1.6)
            if count < 5 { XCTAssertEqual(app.valueOf("mini.hum.string"), "\(count) of 5") }
        }
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")

        app.tapElement("mini.row.humming")
        // The same without holding.
        app.tapElement("mini.hum.button")
        Thread.sleep(forTimeInterval: 1.5)
        app.tapElement("mini.hum.button")
        XCTAssertEqual(app.valueOf("mini.hum.string"), "1 of 5")
        app.tapElement("mini.hum.dizzy")
        app.tapElement("mini.hum.noBreath")
        XCTAssertTrue(app.waitFor("mini.room.lamp"), "No way out without breathing")
    }

    @MainActor
    func test43_thingsInTheRoomGoOutAndComeBack() {
        let app = launch()
        app.openMiniGame("quietRoom")
        XCTAssertEqual(app.valueOf("mini.room.lamp"), "On")
        app.tapElement("mini.room.lamp")
        XCTAssertTrue(app.waitForLabel("mini.title", "Turn the light off or cover it"))
        XCTAssertEqual(app.valueOf("mini.room.lamp"), "Off")
        app.tapElement("mini.room.lamp")
        XCTAssertEqual(app.valueOf("mini.room.lamp"), "On")
        for thing in ["window", "lamp", "tv", "sweater", "phone", "candle"] {
            app.tapElement("mini.room.\(thing)")
            XCTAssertEqual(app.valueOf("mini.room.\(thing)"), "Off", "\(thing) does not react")
        }
        app.tapElement("mini.room.enough")
        XCTAssertTrue(app.waitForLabel("mini.title", "It is quieter now"))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.quietRoom"))
    }

    @MainActor
    func test44_fourThingsAreComparedByHand() {
        let app = launch()
        app.openMiniGame("colderWarmer")
        app.tapElement("mini.warm.thing")
        let stone = app.node("mini.warm.stone")
        XCTAssertTrue(stone.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        let before = stone.value as? String
        let from = stone.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 80)))
        XCTAssertNotEqual(app.valueOf("mini.warm.stone"), before, "The stone does not move")
        app.tapElement("mini.warm.next")

        XCTAssertTrue(app.waitForLabel("mini.title", "Now something even cooler"))
        let field = app.node("mini.warm.own")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Key")
        app.tapElement("mini.warm.use")
        app.tapElement("mini.warm.next")
        XCTAssertTrue(app.waitForLabel("mini.title", "Now something warm"))
        app.tapElement("mini.warm.others")
        app.tapElement("mini.warm.thing")
        app.tapElement("mini.warm.next")
        XCTAssertTrue(app.waitForLabel("mini.title", "And something in between"))
        app.tapElement("mini.warm.thing")
        app.tapElement("mini.warm.next")
        XCTAssertTrue(app.waitFor("mini.rate.lighter"))
        XCTAssertTrue(app.node("mini.title").label.contains("Key"), "The coolest thing is not named")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.colderWarmer"))
    }

    @MainActor
    func test45_oneWeightComesOffAndFoodIsNotAskedAgain() {
        let app = launch()
        app.openMiniGame("extraWeight")
        XCTAssertTrue(app.waitForLabel("mini.title", "Has it been long since you ate?"))
        app.tapElement("mini.weight.noFood")
        XCTAssertTrue(app.waitForLabel("mini.title", "Little sleep last night?"))
        app.tapElement("mini.weight.yes")
        app.tapElement("mini.weight.yes")
        for _ in 0..<3 { app.tapElement("mini.weight.no") }
        app.tapElement("mini.weight.do.thirst")
        XCTAssertTrue(app.waitForLabel("mini.title", "Drink some water."))
        app.tapElement("mini.weight.other")
        app.tapElement("mini.weight.do.sleep")
        app.tapElement("mini.weight.go")
        app.tapElement("mini.done")

        app.tapElement("mini.row.extraWeight")
        XCTAssertTrue(app.waitForLabel("mini.title", "Little sleep last night?"), "Food is asked about again")
        for _ in 0..<5 { app.tapElement("mini.weight.no") }
        app.tapElement("mini.next")
        XCTAssertTrue(app.waitFor("mini.word.map"), "Nothing found, and no way on")
        app.tapElement("mini.close")

        app.openTab(4)
        app.tapElement("settings.foodQuestionsAgain")
        app.openMiniGame("extraWeight")
        XCTAssertTrue(app.waitForLabel("mini.title", "Has it been long since you ate?"))
    }

    @MainActor
    func test46_stickersComeOffAndTheFeelingGetsItsBecause() {
        let app = launch()
        app.openMiniGame("makesSense")
        for number in 1...4 {
            let sticker = app.node("mini.sense.sticker.\(number)")
            XCTAssertTrue(sticker.waitForExistence(timeout: 10))
            if number % 2 == 0 {
                sticker.tap()
            } else {
                let from = sticker.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 120, dy: 20)))
            }
        }
        app.tapElement("mini.sense.shame")
        app.tapElement("mini.sense.back")
        app.tapElement("mini.sense.anger")
        app.tapElement("mini.sense.reason")
        XCTAssertTrue(app.waitForLabel("mini.title", "It makes sense that you feel anger, because someone crossed a line."))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.makesSense"))
    }

    @MainActor
    func test47_theWordIsFoundOnTheMapAndKeptInTheJournal() {
        let app = launch()
        app.openMiniGame("exactWord")
        let map = app.node("mini.word.map")
        XCTAssertTrue(map.waitForExistence(timeout: 10))
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.86, dy: 0.40))
            .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.13, dy: 0.55)))
        XCTAssertTrue(app.waitForLabel("mini.title", "Shame"), "The map does not follow the finger")
        app.tapElement("mini.word.this")
        app.tapElement("mini.word.save")
        XCTAssertTrue(app.waitForLabel("mini.word.save", "Saved in the journal"))
        app.tapElement("mini.word.done")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")

        app.tapElement("mini.row.exactWord")
        app.tapElement("mini.word.list")
        app.tapElement("mini.word.joy")
        app.tapElement("mini.word.done")
        XCTAssertTrue(app.waitFor("mini.done"))
        XCTAssertFalse(app.node("mini.rate.lighter").exists, "A pleasant feeling is not to be rated")
        app.tapElement("mini.done")

        app.openTab(2)
        XCTAssertTrue(app.staticTexts["Shame"].firstMatch.waitForExistence(timeout: 10), "The word is not in the journal")
    }

    @MainActor
    func test48_activitiesCanBeLeftAtOnceWithoutQuestions() {
        leaveAtOnce(["puzzle", "humming", "quietRoom", "colderWarmer", "extraWeight", "makesSense", "exactWord",
                     "noReply", "camera"])
    }

    @MainActor
    func test49_theOthersCanBeLeftAtOnceWithoutQuestions() {
        leaveAtOnce(["twoTruths", "myPeople", "oneSentence", "repair", "weekAhead", "voiceNote", "byName",
                     "worryBox", "justSound", "tomorrow"])
    }

    @MainActor
    private func leaveAtOnce(_ games: [String]) {
        let app = launch()
        app.openMiniList()
        for id in onlyAsked(games) {
            app.tapElement("mini.row.\(id)")
            XCTAssertTrue(app.waitFor("mini.title"), "\(id) did not open")
            app.tapElement("mini.close")
            XCTAssertTrue(app.waitFor("mini.row.\(id)"), "\(id) did not close")
        }
    }
}

/// The ones that depend on time: they need a fast Mac.
final class MiniTimingUITests: SteadyUITestCase {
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

    /// After "the same" the way to something else changes: a sack to reach into, a small thing without the phone.
    @MainActor
    func test34_theSameNeverLooksLikeAList() {
        for turn in ["1", "2"] {
            let app = launch(["-openMini", "slowerRhythm", "-miniOtherTurn", turn])
            app.tapElement("mini.rhythm.lead")
            XCTAssertTrue(app.waitForLabel("mini.title", "It is slower here.", timeout: 40))
            app.tapElement("mini.rhythm.enough")
            app.tapElement("mini.rate.same")
            if turn == "1" {
                app.tapElement("mini.sack.reach")
                app.tapElement("mini.sack.again")
                app.tapElement("mini.sack.take")
                XCTAssertTrue(app.waitFor("mini.favourite"), "What came out of the sack did not open")
            } else {
                app.tapElement("mini.away.here")
                XCTAssertTrue(app.waitFor("mini.offer"), "No way back to something on the phone")
                app.tapElement("mini.enough")
                XCTAssertTrue(app.waitFor("home.emergency"))
            }
            app.terminate()
        }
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
}

/// The same for the activities about people who hurt.
final class MiniHurtUITests: SteadyUITestCase {
    @MainActor
    func test50_silenceGetsOtherReasonsAndATimeToLook() {
        let app = launch()
        app.openMiniGame("noReply")
        XCTAssertFalse(app.node("mini.silent.next").isEnabled, "One reason is not enough to go on")
        for reason in ["busy", "asleep", "forgot"] { app.tapElement("mini.silent.\(reason)") }
        XCTAssertTrue(app.node("mini.silent.pie").label.contains("4"))
        app.tapElement("mini.silent.forgot")
        XCTAssertTrue(app.node("mini.silent.pie").label.contains("3"), "A reason cannot be taken back")
        app.tapElement("mini.silent.next")
        app.tapElement("mini.wait.when.hour")
        app.tapElement("mini.remind.no")

        app.tapElement("mini.waiting.item")
        app.tapElement("mini.silent.now")
        app.tapElement("mini.silent.answered")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.noReply"))
        XCTAssertFalse(app.node("mini.waiting.item").exists, "It is still waiting")
    }

    @MainActor
    func test51_stillSilentAndFearForSomebodysLife() {
        let app = launch(["-seed", "noReplyReady"])
        app.tapElement("home.waiting")
        app.tapElement("mini.silent.still")
        app.tapElement("mini.silent.stop")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))
        XCTAssertFalse(app.node("home.waiting").exists)

        app.openMiniGame("noReply")
        app.tapElement("mini.silent.busy")
        app.tapElement("mini.silent.life")
        XCTAssertTrue(app.waitFor("mini.help.emergency"))
        app.tapElement("mini.help.back")
        XCTAssertTrue(app.node("mini.silent.pie").label.contains("2"), "The choice was lost")
    }

    @MainActor
    func test52_onlyWhatTheCameraSawStaysOnTheFilm() {
        let app = launch()
        app.openMiniGame("camera")
        type("She left early. She hates me. She said nothing", into: "mini.camera.text", app)
        app.tapElement("mini.camera.start")
        let card = app.node("mini.camera.card")
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        let from = card.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 170, dy: 0)))
        XCTAssertTrue(app.waitForLabel("mini.title", "And this?"), "The card does not follow the finger")
        Thread.sleep(forTimeInterval: 0.6)
        app.tapElement("mini.camera.head")
        Thread.sleep(forTimeInterval: 0.6)
        app.tapElement("mini.camera.fact")
        XCTAssertTrue(app.waitFor("mini.camera.done"))
        XCTAssertTrue(app.staticTexts["She left early."].exists)
        XCTAssertFalse(app.staticTexts["She hates me."].exists, "A thought got onto the film")
        app.tapElement("mini.camera.done")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.camera"))
    }

    @MainActor
    func test53_twoTruthsAreHeldTogether() {
        let app = launch()
        app.openMiniGame("twoTruths")
        app.tapElement("mini.truths.1")
        let circles = app.node("mini.truths.circles")
        XCTAssertTrue(circles.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.6)
        circles.tap()
        XCTAssertTrue(app.waitForLabel("mini.title", "Now bring them together"))
        circles.press(forDuration: 1)
        XCTAssertFalse(app.node("mini.rate.lighter").exists, "A moment is not enough")
        circles.press(forDuration: 4)
        XCTAssertTrue(app.waitForLabel("mini.title", "I love this person and I am angry with them."))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.twoTruths"))
    }

    @MainActor
    func test54_beingHurtLeadsToHelpAndNothingIsLost() {
        let app = launch(["-region", "PL"])
        app.openMiniGame("twoTruths")
        app.tapElement("mini.truths.own")
        type("I miss him", into: "mini.truths.own.a", app)
        type("I am afraid", into: "mini.truths.own.b", app)
        app.tapElement("mini.harm.link")
        XCTAssertTrue(app.waitFor("mini.help.emergency"))
        XCTAssertTrue(app.waitFor("mini.help.violence"), "No line for violence at home")
        app.tapElement("mini.help.back")
        app.tapElement("mini.truths.next")
        app.tapElement("mini.truths.join")
        app.tapElement("mini.truths.join")
        XCTAssertTrue(app.waitForLabel("mini.title", "I miss him and I am afraid."))
    }

    @MainActor
    func test55_wordsAreKeptTurnedHiddenAndDeleted() {
        let app = launch()
        app.openMiniGame("myPeople")
        app.tapElement("mini.people.add")
        type("Sam", into: "mini.people.who", app)
        type("You are easy to talk to", into: "mini.people.what", app)
        app.tapElement("mini.people.save")
        app.tapElement("mini.people.photo")
        let photo = app.node("mini.people.photo")
        XCTAssertTrue(photo.label.contains("easy to talk to"), "The photo does not turn")

        app.tapElement("mini.people.more")
        app.buttons["Put away for a while: Sam"].firstMatch.tap()
        XCTAssertTrue(app.waitForLabel("mini.title", "All photos are put away now"))
        app.tapElement("mini.people.showHidden")
        XCTAssertTrue(app.waitFor("mini.people.photo"))

        app.tapElement("mini.people.more")
        app.buttons["Delete this photo and words"].firstMatch.tap()
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "Deleted without asking")
        delete.tap()
        XCTAssertTrue(app.waitForLabel("mini.title", "Here you collect kind words from your people"))
        XCTAssertFalse(app.node("mini.people.showHidden").exists)
    }

    @MainActor
    func test56_threeWheelsMakeOneSentence() {
        let app = launch()
        app.openMiniGame("oneSentence")
        let wheel = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(wheel.waitForExistence(timeout: 10))
        wheel.adjust(toPickerWheelValue: "you see it differently")
        app.tapElement("mini.sentence.this")
        XCTAssertTrue(app.waitFor("mini.sentence.text"))
        XCTAssertEqual(app.valueOf("mini.sentence.text"),
                       "I understand that you see it differently, and those words hurt me. Can we talk this evening?")
        app.tapElement("mini.copy")
        XCTAssertTrue(app.waitForLabel("mini.copy", "Copied for 10 minutes"))
        app.tapElement("mini.sentence.good")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.oneSentence"))
    }

    @MainActor
    func test57_apologyIsPutTogetherAndThePromiseComesBack() {
        let app = launch(["-seed", "repairReady"])
        app.tapElement("home.waiting")
        app.tapElement("mini.repair.kept")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))
        XCTAssertFalse(app.node("home.waiting").exists, "The promise is still waiting")

        app.openMiniGame("repair")
        app.tapElement("mini.repair.what.1")
        app.tapElement("mini.repair.mine.2")
        type("I will call today", into: "mini.repair.own", app)
        app.tapElement("mini.repair.next")
        XCTAssertTrue(app.waitFor("mini.repair.text"))
        let words = app.valueOf("mini.repair.text") ?? ""
        XCTAssertTrue(words.hasPrefix("Yesterday I lost my temper") && words.hasSuffix("I will call today."), words)
        app.tapElement("mini.repair.remind")
        app.tapElement("mini.wait.when.hour")
        app.tapElement("mini.remind.no")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
    }
}

/// The same for thoughts that go round.
final class MiniThoughtsUITests: SteadyUITestCase {
    @MainActor
    func test60_aPostcardFromTheWeekAsksTheQuestion() {
        let app = launch(["-seed", "postcardReady"])
        app.tapElement("home.waiting")
        XCTAssertTrue(app.waitForLabel("mini.title", "The postcard is back. Do you still want to buy it?"))
        app.tapElement("mini.week.no")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))
        XCTAssertFalse(app.node("home.waiting").exists)

        app.openMiniGame("weekAhead")
        app.tapElement("mini.week.nothing")
        app.tapElement("mini.week.tea")
        app.tapElement("mini.week.home")
        app.tapElement("mini.week.time.evening")
        app.tapElement("mini.week.quiet")
        type("block him", into: "mini.week.own", app)
        app.tapElement("mini.week.next")
        XCTAssertTrue(app.waitForLabel("mini.title", "Looking from there, do you still want to block him?"))
        XCTAssertTrue(app.node("mini.week.card").label.contains("tea by the window"))
        app.tapElement("mini.week.later")
        app.tapElement("mini.remind.no")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
    }

    @MainActor
    func test61_theMessageToAFriendComesBack() {
        // At the usual speed of tests the whole minute is over before a slow Mac makes the second tap.
        let app = launch(["-timeScale", "3"])
        app.openMiniGame("voiceNote")
        app.tapElement("mini.voice.record")
        XCTAssertTrue(app.waitForLabel("mini.voice.record", "Done"))
        Thread.sleep(forTimeInterval: 1)
        app.tapElement("mini.voice.record")
        app.tapElement("mini.voice.play")
        XCTAssertTrue(app.waitForLabel("mini.voice.play", "Listen", timeout: 40))
        app.tapElement("mini.voice.next")
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")

        app.tapElement("mini.row.voiceNote")
        app.tapElement("mini.voice.write")
        type("It was a hard day", into: "mini.voice.text", app)
        app.tapElement("mini.voice.send")
        XCTAssertTrue(app.waitFor("mini.voice.message"))
        app.tapElement("mini.voice.next")
        XCTAssertTrue(app.waitFor("mini.rate.lighter"))
    }

    @MainActor
    func test62_theNameIsAskedOnceAndUnrealLeadsToTheHands() {
        let app = launch()
        app.openMiniGame("byName")
        type("Robin", into: "mini.name.field", app)
        app.tapElement("mini.name.next")
        XCTAssertTrue(app.waitForLabel("mini.title", "What is Robin feeling now?"))
        app.tapElement("mini.name.fear")
        app.tapElement("mini.name.sleep")
        app.tapElement("mini.name.water")
        XCTAssertTrue(app.waitForLabel("mini.title", "Robin feels fear. Needs sleep. Next: drink some water."))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")

        app.tapElement("mini.row.byName")
        XCTAssertTrue(app.waitForLabel("mini.title", "What is Robin feeling now?"), "The name is asked again")
        app.tapElement("mini.name.empty")
        app.tapElement("mini.name.hands")
        XCTAssertTrue(app.waitFor("mini.warm.own"), "Unreal does not lead to the hands")
    }

    @MainActor
    func test63_worriesWaitInOneBoxForTheirHour() {
        let app = launch()
        app.openMiniGame("worryBox")
        type("What if I fail", into: "mini.box.text", app)
        app.tapElement("mini.box.next")
        app.tapElement("mini.box.now.no")
        app.tapElement("mini.box.hour")
        app.tapElement("mini.box.more")
        type("The rent", into: "mini.box.text", app)
        app.tapElement("mini.box.next")
        app.tapElement("mini.box.now.no")
        // The second worry joins the first: no second question about the hour.
        app.tapElement("mini.remind.no")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "mini.waiting.item").count, 1)
    }

    @MainActor
    func test64_atItsHourEveryWorryGetsAnAnswer() {
        let app = launch(["-seed", "boxReady"])
        app.tapElement("home.waiting")
        app.tapElement("mini.box.step")
        type("Ask on Monday", into: "mini.box.plan", app)
        app.tapElement("mini.box.small.done")
        Thread.sleep(forTimeInterval: 0.6)
        app.tapElement("mini.box.tomorrow")
        XCTAssertTrue(app.waitForLabel("mini.title", "Tomorrow at the same time"))
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.emergency"))

        app.openMiniList()
        app.tapElement("mini.waiting.item")
        app.tapElement("mini.box.open")
        app.tapElement("mini.box.drop")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.worryBox"))
        XCTAssertFalse(app.node("mini.waiting.item").exists, "The box is not empty")
    }

    @MainActor
    func test65_theWordFallsApartAndSomeWordsAreRefused() {
        let app = launch()
        app.openMiniGame("justSound")
        type("fat", into: "mini.sound.text", app)
        app.tapElement("mini.sound.this")
        XCTAssertTrue(app.waitForLabel("mini.title", "Let us leave that word"))
        type("dead", into: "mini.sound.text", app)
        app.tapElement("mini.sound.this")
        XCTAssertTrue(app.waitFor("crisis.close"), "No help for a word about death")
        app.tapElement("crisis.close")
        app.tapElement("mini.sound.word.lazy")
        let word = app.node("mini.sound.word")
        XCTAssertTrue(word.waitForExistence(timeout: 10))
        for _ in 0..<40 where word.exists && word.isHittable { word.tap() }
        XCTAssertTrue(app.waitForLabel("mini.title", "It is only a few letters"))
        app.tapElement("mini.rate.lighter")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.justSound"))
    }

    @MainActor
    func test66_theListGoesToSleepAndComesBackInTheMorning() {
        let app = launch(["-seed", "listReady"])
        app.tapElement("home.waiting")
        app.tapElement("mini.tomorrow.task")
        XCTAssertTrue(app.waitForLabel("mini.title", "buy bread"))
        app.tapElement("mini.tomorrow.go")
        XCTAssertTrue(app.waitFor("mini.next"))
        app.tapElement("mini.done")

        app.openMiniList()
        app.tapElement("mini.waiting.item")
        app.tapElement("mini.tomorrow.throw")
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("mini.row.tomorrow"))
        XCTAssertFalse(app.node("mini.waiting.item").exists)

        app.tapElement("mini.row.tomorrow")
        type("9:00 parcel", into: "mini.tomorrow.text", app)
        app.tapElement("mini.tomorrow.add")
        app.tapElement("mini.tomorrow.example")
        app.tapElement("mini.tomorrow.enough")
        XCTAssertTrue(app.waitForLabel("mini.title", "Everything is asleep. You can be too."))
        app.tapElement("mini.remind.no")
        XCTAssertTrue(app.waitFor("mini.waiting.item"))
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
