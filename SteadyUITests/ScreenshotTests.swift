import XCTest

/// Walks through the screens in Polish and writes PNG files to /tmp/steady-shots on the Mac.
/// CI runs it at normal and at very large text (SHOT_MODE names the folder).
final class ScreenshotTests: SteadyUITestCase {
    private var index = 0
    private var part = ""

    @MainActor
    private func shot(_ name: String, settle: TimeInterval = 0.7) {
        Thread.sleep(forTimeInterval: settle)
        index += 1
        let mode = ProcessInfo.processInfo.environment["SHOT_MODE"] ?? "light"
        let folder = URL(fileURLWithPath: "/tmp/steady-shots/\(mode)", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(String(format: "%@%02d-%@.png", part, index, name))
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    @MainActor
    func testA_places() {
        part = "a"
        let app = launch(["-region", "PL", "-seed", "ifThenPlan,trustedContact,journal"], language: nil)
        XCTAssertTrue(app.waitFor("home.emergency"))
        shot("start")
        for (tab, name) in [(1, "zestaw"), (2, "dziennik"), (3, "przeglad"), (4, "ustawienia")] {
            app.openTab(tab)
            shot(name)
        }
    }

    @MainActor
    func testB_pearlAndRhythm() {
        part = "b"
        let app = launch(["-region", "PL", "-timeScale", "6"], language: nil)
        app.tapElement("home.pearl")
        XCTAssertTrue(app.waitFor("mini.draw.me"))
        shot("perla", settle: 1.5)
        app.tapElement("mini.draw.strong")
        shot("rytm-start", settle: 1.2)
        app.tapElement("mini.rhythm.lead")
        shot("rytm-prowadzi", settle: 2)
        app.tapElement("mini.favourite")
        shot("ulubione", settle: 0.5)
        shot("rytm-wolniej", settle: 16)
        app.tapElement("mini.rhythm.enough")
        shot("wynik", settle: 1.2)
        app.tapElement("mini.rate.worse")
        shot("gorzej", settle: 1.2)
        app.tapElement("mini.enough")
        shot("ciezko", settle: 1.2)
        app.tapElement("mini.done")
        app.tapElement("home.release")
        shot("napisz-i-pusc", settle: 2.5)
    }

    @MainActor
    func testC_letter() {
        part = "c"
        let app = launch(["-region", "PL", "-seed", "letterReady,miniFavourites"], language: nil)
        XCTAssertTrue(app.waitFor("home.waiting"))
        shot("start-czeka", settle: 1.5)
        app.openMiniList()
        shot("zestaw-mini")
        app.openMiniGame("waitingRoom")
        shot("list", settle: 1.2)
        let field = app.node("mini.wait.text")
        field.tap()
        field.typeText("Super, znowu wszystko na mojej glowie.")
        shot("list-pisanie")
        app.tapElement("mini.wait.next")
        shot("ile-czeka", settle: 1.2)
        app.tapElement("mini.wait.when.hour")
        shot("czeka", settle: 1.2)
        app.tapElement("mini.remind.ask")
        shot("czeka-z-przypomnieniem", settle: 1)
        app.tapElement("mini.remind.done")
        app.tapElement("mini.waiting.item")
        shot("wrocilo", settle: 1.2)
        app.tapElement("mini.wait.rewrite")
        shot("inaczej", settle: 1.2)
        app.tapElement("mini.wait.rewrite.old")
        app.tapElement("mini.wait.rewrite.copy")
        app.tapElement("mini.rate.lighter")
        shot("koniec", settle: 1.2)
    }

    @MainActor
    func testD_loaf() {
        part = "d"
        let app = launch(["-region", "PL", "-timeScale", "1"], language: nil)
        app.openMiniGame("cutting")
        shot("krojenie", settle: 1.2)
        app.tapElement("mini.cut.room")
        shot("noz", settle: 1.2)
        app.tapElement("mini.cut.cut")
        shot("kawalek", settle: 1.6)
        app.tapElement("mini.cut.cut")
        XCTAssertTrue(app.waitFor("mini.cut.enough"))
        Thread.sleep(forTimeInterval: 1)
        app.tapElement("mini.cut.cut")
        shot("okruszek", settle: 1.8)
        app.tapElement("mini.cut.go")
        shot("dwie-minuty", settle: 3)
        app.tapElement("mini.cut.done")
        shot("zaczete", settle: 1.2)
    }
}
