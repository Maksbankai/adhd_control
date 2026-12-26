import XCTest

/// The 10 validation scenarios from docs/05-technical-architecture.md section 9.4.
/// Timers never auto-advance under -uiTesting; every step is finished with a tap.
final class EmergencyScenarioTests: SteadyUITestCase {

    private let regulateIDs: Set<String> = [
        "breathSlowExhale", "breathEasy", "tenseRelease", "letGo", "pulseCounting", "pressPalms",
        "coldCheeks", "breathSigh", "slowStretch"
    ]

    @MainActor
    private func waitForValue(_ app: XCUIApplication, _ id: String, timeout: TimeInterval = 10,
                              where predicate: (String) -> Bool) -> String? {
        let deadline = Date().addingTimeInterval(timeout)
        var last: String?
        while Date() < deadline {
            last = app.valueOf(id, timeout: 2)
            if let last, predicate(last) { return last }
            Thread.sleep(forTimeInterval: 0.3)
        }
        return last
    }

    // 1. Sudden intense anger
    @MainActor
    func test01_suddenAnger() {
        let app = launch(["-profile", "none", "-region", "US"])
        app.startEmergency()
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.answerNoAndRate(9, tag: "anger")

        XCTAssertTrue(app.waitFor("interrupt.next"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.skipInterrupt()

        let exercise = app.valueOf("regulate.exercise")
        XCTAssertNotNil(exercise)
        XCTAssertTrue(regulateIDs.contains(exercise ?? ""), "Not a regulate exercise: \(exercise ?? "nil")")
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.finishExercise()

        app.rate(8)
        XCTAssertTrue(app.waitFor("refocus.exercise"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.finishExercise()

        app.rate(2)
        XCTAssertTrue(app.waitFor("understand.label.angry"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.tapElement("stage.skip")

        XCTAssertTrue(app.waitFor("choose.timeOut"))
        XCTAssertTrue(app.waitFor("choose.timeOutCaveat"))
        XCTAssertTrue(app.node("choose.timeOutCaveat").label.contains("not to control anyone"))
    }

    // 2. ADHD, short flow with a pre-written plan
    @MainActor
    func test02_adhdShortFlow() {
        let app = launch(["-profile", "adhd", "-duration", "quick", "-seed", "ifThenPlan"])
        app.startEmergency()
        app.answerNoAndRate(7)

        XCTAssertTrue(app.waitFor("regulate.exercise"))
        XCTAssertFalse(app.node("interrupt.next").exists, "Quick mode must skip the interrupt screen")
        app.finishExercise()

        app.rate(4)
        // Quick is a first step: at 4+ the app offers to keep going. Decline here.
        XCTAssertTrue(app.waitFor("keepGoing.yes"))
        app.tapElement("keepGoing.no")
        XCTAssertTrue(app.waitFor("choose.plan.0"))
        let plan = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "in an argument")).firstMatch
        XCTAssertTrue(plan.waitForExistence(timeout: 5))
        app.tapElement("choose.plan.0")

        app.tapElement("feedback.helped")
        app.tapElement("done.home")
        XCTAssertTrue(app.waitFor("home.emergency"))
    }

    // 3. BPD, interpersonal distress
    @MainActor
    func test03_bpdInterpersonal() {
        let app = launch(["-profile", "bpd", "-seed", "trustedContact", "-region", "GB"])
        app.startEmergency()
        app.answerNoAndRate(6, tag: "hurt")
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"))
        app.finishExercise()
        app.rate(5)
        XCTAssertTrue(app.waitFor("refocus.exercise"))
        app.finishExercise()
        app.rate(5)

        XCTAssertTrue(app.waitFor("understand.label.hurt"))
        XCTAssertFalse(app.node("understand.reframe.0").exists, "Label only at medium intensity")
        app.tapElement("stage.skip")

        XCTAssertTrue(app.waitFor("choose.textSupport"))
        XCTAssertTrue(app.node("choose.textSupport").label.contains("Sam"))

        app.tapElement("stage.inDanger")
        XCTAssertTrue(app.waitFor("crisis.emergency.call"))
        XCTAssertTrue(app.staticTexts["Sam"].waitForExistence(timeout: 10))
    }

    // 4. Breathing is uncomfortable
    @MainActor
    func test04_breathingUncomfortable() {
        let app = launch(["-profile", "none"])
        app.startEmergency()
        app.answerNoAndRate(8)
        app.skipInterrupt()

        let first = app.valueOf("regulate.exercise") ?? ""
        XCTAssertTrue(first.hasPrefix("breath"), "Default should be breathing, got \(first)")
        app.tapElement("regulate.notBreathing")

        let second = waitForValue(app, "regulate.exercise") { !$0.hasPrefix("breath") } ?? ""
        XCTAssertFalse(second.hasPrefix("breath"), "Still a breath exercise: \(second)")

        app.tapElement("regulate.dizzy")
        XCTAssertTrue(app.waitFor("regulate.breatheNormallyNotice"))
        let third = app.valueOf("regulate.exercise") ?? ""
        XCTAssertFalse(third.hasPrefix("breath"))
        XCTAssertFalse(app.node("regulate.notBreathing").exists)
    }

    // 5. Wants to stop
    @MainActor
    func test05_stopExercise() {
        let app = launch(["-profile", "none"])
        app.startEmergency()
        app.answerNoAndRate(8)
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"), "Exercise did not start")

        app.tapElement("stage.pause")
        XCTAssertTrue(app.waitFor("stage.resume"), "Top-bar Resume missing while paused")
        XCTAssertTrue(app.waitFor("pause.resume"), "Paused overlay Resume button missing")
        app.tapElement("stage.resume")
        XCTAssertTrue(app.waitFor("stage.pause"), "Pause not shown again after resuming")
        app.tapElement("stage.pause")
        app.tapElement("stage.exit")
        app.tapElement("exit.confirm")

        XCTAssertTrue(app.waitFor("home.emergency"), "Did not return Home after leaving")
        app.openTab(3)
        let row = app.node("stats.stoppedEarly")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Stopped early row missing")
        XCTAssertTrue(row.label.contains("Stopped early"))
        XCTAssertTrue(row.label.contains("1"), "Expected 1 stopped-early session, got: \(row.label)")
    }

    // 6. Offline: full flow with bundled data only, then crisis numbers and a journal note
    @MainActor
    func test06_offlineFullFlow() {
        let app = launch(["-region", "GB"])
        app.startEmergency()
        app.answerNoAndRate(5)
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"), "The exercise did not open")
        app.finishExercise()
        app.rate(2)
        XCTAssertTrue(app.waitFor("understand.label.angry"), "The feelings did not open")
        app.tapElement("stage.skip")
        app.tapElement("choose.okForNow")
        app.tapElement("feedback.helped")

        app.tapElement("done.saveNote")
        type("Walked away", into: "journal.note", app)
        app.tapElement("journal.save")
        XCTAssertTrue(app.waitFor("done.noteSaved", timeout: 30), "The end screen does not say that the note is saved")
        app.tapElement("done.home")

        app.tapElement("home.inDanger")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "999")
        XCTAssertEqual(app.valueOf("crisis.line.call.0"), "116 123")
        app.tapElement("crisis.close")

        app.openTab(2)
        let note = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Walked away")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 30), "The note is not in the journal")
    }

    // 7. Exercise made it worse: alternative at once, and down-ranked next time
    @MainActor
    func test07_madeWorse() {
        let app = launch(["-profile", "none"])
        app.startEmergency()
        app.answerNoAndRate(8)
        app.skipInterrupt()

        XCTAssertEqual(app.valueOf("regulate.exercise"), "breathSlowExhale")
        app.tapElement("regulate.madeWorse")
        let alternative = waitForValue(app, "regulate.exercise") { $0 != "breathSlowExhale" }
        XCTAssertNotNil(alternative)
        XCTAssertNotEqual(alternative, "breathSlowExhale")
        app.finishExercise()
        app.rate(2)
        app.tapElement("stage.skip")
        app.tapElement("choose.okForNow")
        app.tapElement("feedback.neutral")
        app.tapElement("done.home")

        // Session 2 in the same launch (in-memory store lives as long as the process).
        app.startEmergency()
        app.answerNoAndRate(8)
        app.skipInterrupt()
        let next = app.valueOf("regulate.exercise")
        XCTAssertNotNil(next)
        XCTAssertNotEqual(next, "breathSlowExhale")
    }

    @MainActor
    func test07b_madeWorse_seeded() {
        let app = launch(["-seed", "worseBreathing"])
        app.startEmergency()
        app.answerNoAndRate(8)
        app.skipInterrupt()
        let value = app.valueOf("regulate.exercise")
        XCTAssertNotNil(value)
        XCTAssertNotEqual(value, "breathSlowExhale")
    }

    @MainActor
    func test07c_feedbackMadeWorseOffersAlternative() {
        let app = launch(["-profile", "none"])
        app.startEmergency()
        app.answerNoAndRate(5)
        app.skipInterrupt()
        app.finishExercise()
        app.rate(2)
        app.tapElement("stage.skip")
        app.tapElement("choose.okForNow")
        app.tapElement("feedback.worse")
        XCTAssertTrue(app.waitFor("alternative.option.0"))
        XCTAssertTrue(app.waitFor("alternative.stop"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.tapElement("alternative.option.0")
        XCTAssertTrue(app.waitFor("regulate.exercise"))
    }

    // 8. Imminent danger
    @MainActor
    func test08_imminentDanger() {
        let app = launch(["-region", "US"])
        app.startEmergency()
        app.tapElement("danger.yes")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911")
        XCTAssertFalse(app.node("pacer").exists)
        XCTAssertFalse(app.node("regulate.exercise").exists)
        XCTAssertEqual(app.valueOf("crisis.line.call.0"), "988")
        // Do not tap: tel: cannot open on the simulator.
        app.tapElement("crisis.back")
        XCTAssertTrue(app.waitFor("intensity.continue"))
    }

    @MainActor
    func test08b_imminentDanger_unknownCountry() {
        let app = launch(["-region", "ZZ"])
        app.startEmergency()
        app.tapElement("danger.notSure")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "112")
        XCTAssertTrue(app.waitFor("crisis.findAHelpline"))
    }

    @MainActor
    func test08c_inDangerFromHome() {
        let app = launch(["-region", "US"])
        app.tapElement("home.inDanger")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911")
        app.tapElement("crisis.close")
        XCTAssertTrue(app.waitFor("home.emergency"))
    }

    // 9. ADHD + BPD: safety plan offered after one unresolved refocus loop
    @MainActor
    func test09_adhdPlusBpd() {
        let app = launch(["-profile", "both"])
        app.startEmergency()
        app.answerNoAndRate(9)
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"))
        app.finishExercise()
        app.rate(9)
        XCTAssertTrue(app.waitFor("refocus.exercise"))
        app.finishExercise()
        app.rate(9)
        XCTAssertTrue(app.waitFor("choose.safetyPlanCard"))
    }

    // 12. Provoked and high: "Get some distance" next to breathing; urge question reaches Stats
    @MainActor
    func test12_provokedHighOffersDistance() {
        let app = launch(["-profile", "none", "-region", "US"])
        app.startEmergency()
        app.tapElement("danger.no")
        app.tapElement("intensity.8")
        app.tapElement("provoked.yes")
        app.tapElement("intensity.continue")

        XCTAssertTrue(app.waitFor("interrupt.next"))
        XCTAssertTrue(app.waitFor("distance.stepAway"), "Distance option missing on Interrupt")
        app.skipInterrupt()

        XCTAssertTrue(app.waitFor("regulate.exercise"), "Breathing/regulate exercise missing")
        XCTAssertTrue(app.waitFor("distance.stepAway"), "Distance option missing on Regulate")
        XCTAssertTrue(app.waitFor("regulate.expectation"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.tapElement("distance.stepAway")

        XCTAssertTrue(app.waitFor("feedback.helped"))
        app.tapElement("feedback.urge.yes")
        app.tapElement("feedback.helped")
        XCTAssertTrue(app.waitFor("done.inDanger"), "Crisis button missing on Done")
        app.tapElement("done.home")

        app.openTab(3)
        let row = app.node("stats.urge.yes")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Urge outcome row missing in Stats")
        XCTAssertTrue(row.label.contains("1"), "Expected 1 avoided urge, got: \(row.label)")
    }

    // 13. Quick is a first step: "Keep going (about 5 min)" continues into a longer regulate
    @MainActor
    func test13_quickKeepGoing() {
        let app = launch(["-profile", "none", "-duration", "quick"])
        app.startEmergency()
        app.answerNoAndRate(7)
        XCTAssertTrue(app.waitFor("regulate.exercise"))
        app.finishExercise()
        app.rate(6)

        XCTAssertTrue(app.waitFor("keepGoing.yes"))
        XCTAssertTrue(app.waitFor("stage.inDanger"))
        app.tapElement("keepGoing.yes")
        XCTAssertTrue(app.waitFor("regulate.exercise"), "Keep going did not start a regulate exercise")
        app.finishExercise()
        app.rate(2)
        XCTAssertTrue(app.waitFor("understand.label.angry"), "Keep going should continue into the full sequence")
    }
}
