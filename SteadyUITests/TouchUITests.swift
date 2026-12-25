import XCTest

/// Real touches on the small things inside the activities, on the newest iOS as well.
final class TouchUITests: SteadyUITestCase {
    @MainActor
    func testEveryThingInTheRoomAnswers() {
        continueAfterFailure = true
        let app = launch(["-timeScale", "1"])
        app.openMiniGame("quietRoom")
        XCTAssertTrue(app.waitFor("mini.room.lamp"))
        Thread.sleep(forTimeInterval: 1)
        // Where it answers is where it is drawn: a tap on an element would go wherever the element is.
        let areas = ["window": CGRect(x: 22, y: 40, width: 144, height: 172), "lamp": CGRect(x: 254, y: 52, width: 116, height: 220),
                     "tv": CGRect(x: 46, y: 256, width: 162, height: 124), "sweater": CGRect(x: 210, y: 274, width: 108, height: 126),
                     "phone": CGRect(x: 60, y: 382, width: 122, height: 88), "candle": CGRect(x: 184, y: 401, width: 110, height: 69)]
        let window = app.node("mini.room.window").frame
        let scale = window.width / 144
        for (thing, area) in areas {
            let frame = app.node("mini.room.\(thing)").frame
            XCTAssertEqual(frame.minX, window.minX + (area.minX - 22) * scale, accuracy: 3, "\(thing) is not under its picture")
            XCTAssertEqual(frame.minY, window.minY + (area.minY - 40) * scale, accuracy: 3, "\(thing) is not under its picture")
        }
        for thing in ["phone", "candle", "window", "lamp", "tv", "sweater"] {
            let node = app.node("mini.room.\(thing)")
            let frame = node.frame
            node.tap()
            Thread.sleep(forTimeInterval: 0.8)
            XCTAssertEqual(app.valueOf("mini.room.\(thing)"), "Off", "\(thing) does not react, frame \(frame)")
        }
    }

    @MainActor
    func testSoundAndVibrationSwitchOff() {
        continueAfterFailure = true
        let app = launch(["-timeScale", "1"])
        for (game, prefix) in [("slowerRhythm", "mini.rhythm"), ("humming", "mini.hum")] {
            app.openMiniGame(game)
            for toggle in ["sound", "vibration"] {
                let id = "\(prefix).\(toggle)"
                guard app.waitFor(id, timeout: 5) else { XCTFail("\(id) is not there"); continue }
                Thread.sleep(forTimeInterval: 1)
                let before = app.valueOf(id)
                app.node(id).tap()
                Thread.sleep(forTimeInterval: 0.6)
                XCTAssertNotEqual(app.valueOf(id), before, "\(id) does not react, frame \(app.node(id).frame)")
                app.node(id).tap()
                Thread.sleep(forTimeInterval: 0.6)
                XCTAssertEqual(app.valueOf(id), before, "\(id) does not switch back")
            }
            if game == "slowerRhythm" {
                // The same while the drum is beating.
                app.tapElement("mini.rhythm.lead")
                Thread.sleep(forTimeInterval: 2)
                let before = app.valueOf("mini.rhythm.sound")
                app.node("mini.rhythm.sound").tap()
                Thread.sleep(forTimeInterval: 0.6)
                XCTAssertNotEqual(app.valueOf("mini.rhythm.sound"), before, "Sound does not react while it beats")
                app.node("mini.rhythm.sound").tap()
            }
            app.tapElement("mini.close")
        }
    }
}
