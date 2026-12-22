import XCTest

/// Walks through every screen in Polish and writes PNG files to /tmp/steady-shots on the Mac.
/// CI runs it in light, dark and very large text (SHOT_MODE names the folder).
final class ScreenshotTests: SteadyUITestCase {
    private var index = 0
    private var part = ""

    @MainActor
    private func shot(_ name: String) {
        // Lets a cover or keyboard settle.
        Thread.sleep(forTimeInterval: 0.7)
        index += 1
        let mode = ProcessInfo.processInfo.environment["SHOT_MODE"] ?? "light"
        let folder = URL(fileURLWithPath: "/tmp/steady-shots/\(mode)", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(String(format: "%@%02d-%@.png", part, index, name))
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    @MainActor
    private func scrollShots(_ app: XCUIApplication, _ name: String, pages: Int) {
        shot(name)
        for page in 0..<pages {
            app.swipeUp(velocity: .slow)
            shot("\(name)-\(page + 2)")
        }
    }

    @MainActor
    func testA_crisisPath() {
        part = "a"
        let app = launch(["-profile", "none", "-region", "PL", "-seed", "ifThenPlan,trustedContact"], language: nil)
        XCTAssertTrue(app.waitFor("home.emergency"))
        shot("now")
        app.startEmergency()
        shot("danger")
        app.tapElement("danger.no")
        XCTAssertTrue(app.waitFor("intensity.8"))
        shot("level-empty")
        app.tapElement("intensity.8")
        shot("level-8")
        app.tapElement("intensity.continue")
        XCTAssertTrue(app.waitFor("tag.skip"))
        shot("tags")
        app.tapElement("tag.anger")
        XCTAssertTrue(app.waitFor("provoked.yes"))
        shot("provoked")
        app.tapElement("provoked.yes")
        XCTAssertTrue(app.waitFor("interrupt.next"))
        shot("stop")
        app.tapElement("distance.open")
        shot("distance")
        app.tapElement("sheet.close")
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"))
        shot("breathing")
        app.tapElement("regulate.change")
        shot("change")
        app.tapElement("regulate.notBreathing")
        shot("regulate-other")
        app.tapElement("stage.pause")
        shot("paused")
        app.tapElement("pause.resume")
        app.finishExercise()
        XCTAssertTrue(app.waitFor("intensity.continue"))
        shot("level-again")
        app.rate(7)
        XCTAssertTrue(app.waitFor("refocus.exercise"))
        shot("refocus")
        app.finishExercise("refocus")
        app.rate(2)
        XCTAssertTrue(app.waitFor("understand.label.angry"))
        shot("word")
        app.tapElement("understand.label.angry")
        shot("urge")
        app.tapElement("understand.urge.shout")
        shot("need")
        app.tapElement("understand.need.space")
        shot("facts")
        app.tapElement("understand.next")
        shot("reframe")
        app.tapElement("understand.reframe.0")
        XCTAssertTrue(app.waitFor("choose.okForNow"))
        scrollShots(app, "choose", pages: 1)
        app.tapElement("choose.break")
        shot("break")
        app.tapElement("sheet.close")
        app.tapElement("choose.okForNow")
        shot("feedback-1")
        if app.node("feedback.intensity.continue").exists { app.tapElement("feedback.intensity.continue") }
        app.tapElement("feedback.urge.partly")
        shot("feedback-helped")
        app.tapElement("feedback.helped")
        XCTAssertTrue(app.waitFor("done.home"))
        shot("done")
    }

    @MainActor
    func testB_places() {
        part = "b"
        let app = launch(["-profile", "none", "-region", "PL",
                          "-seed", "ifThenPlan,trustedContact,journal"], language: nil)
        app.openTab(.tools)
        scrollShots(app, "tools", pages: 2)
        app.tapElement("tools.words")
        shot("words")
        app.openTab(.tools)
        app.swipeDown(velocity: .fast)
        app.tapElement("tools.safetyPlan")
        shot("plan")
        app.tapElement("plan.warningSigns.row")
        shot("plan-field")
        app.tapElement("editor.close")
        app.openTab(.tools)
        app.tapElement("tools.people")
        shot("people")
        app.tapElement("contact.new")
        shot("person")
        app.tapElement("editor.close")
        app.openTab(.tools)
        app.tapElement("tools.stage.regulate")
        shot("stage-list")
        app.tapElement("library.row.coldCheeks")
        scrollShots(app, "exercise", pages: 1)
        app.openTab(.tools)
        app.tapElement("tools.library")
        shot("library")
        app.openTab(.tools)
        app.tapElement("toolkit.addPlan")
        scrollShots(app, "if-then", pages: 1)
        app.tapElement("editor.close")
        app.swipeDown(velocity: .fast)
        app.tapElement("tools.letGo")
        shot("let-go")
        app.tapElement("thought.close")

        app.openTab(.journal)
        shot("journal")
        app.tapElement("journal.add")
        scrollShots(app, "note", pages: 1)
        app.tapElement("editor.close")
        app.tapElement("journal.segment.patterns")
        scrollShots(app, "patterns", pages: 2)
        app.tapElement("journal.triggers")
        shot("triggers")

        app.openTab(.now)
        app.tapElement("home.settings")
        scrollShots(app, "settings", pages: 3)
        app.tapElement("nav.inDanger")
        scrollShots(app, "crisis", pages: 2)
    }

    @MainActor
    func testC_onboarding() {
        part = "c"
        let app = launch(["-showOnboarding", "-region", "PL"], language: nil)
        XCTAssertTrue(app.waitFor("onboarding.continue"))
        shot("welcome")
        app.tapElement("onboarding.continue")
        shot("data")
        app.tapElement("onboarding.consent.save")
        shot("about")
        app.tapElement("onboarding.next")
        shot("safety")
    }

    /// Every player once, from the library.
    @MainActor
    func testD_players() {
        part = "d"
        let app = launch(["-profile", "none"], language: nil)
        for (stage, id) in [("regulate", "pulseCounting"), ("refocus", "colourHunt"), ("refocus", "grounding54321")] {
            app.openTab(.now)
            app.openTab(.tools)
            if !app.node("tools.stage.\(stage)").exists { app.openTab(.tools) }
            app.tapElement("tools.stage.\(stage)")
            app.tapElement("library.row.\(id)")
            app.tapElement("exercise.start")
            shot(id)
            app.tapElement("library.exit")
        }
    }
}
