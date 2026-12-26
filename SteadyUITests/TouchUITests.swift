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
            app.tapElement("mini.close")
        }
    }

    /// The last pearl of an activity and the pearl of Start are one to the eye: same place, same size.
    @MainActor
    func testTheLastPearlLiesWhereTheOneOnStartDoes() {
        let app = launch(["-countFeedback", "-openMini", "slowerRhythm"])
        app.tapElement("mini.rhythm.lead")
        XCTAssertTrue(app.waitForLabel("mini.title", "It is slower here.", timeout: 40))
        app.tapElement("mini.rhythm.enough")
        app.tapElement("mini.rate.lighter")
        let last = app.node("test.endingPearl")
        XCTAssertTrue(last.waitForExistence(timeout: 10), "No pearl on the last screen")
        Thread.sleep(forTimeInterval: 1)
        let ending = last.frame
        app.tapElement("mini.done")
        XCTAssertTrue(app.waitFor("home.pearl"))
        Thread.sleep(forTimeInterval: 1)
        // The one on Start answers a little outside of itself.
        let start = app.node("home.pearl").frame.insetBy(dx: 12, dy: 12)
        XCTAssertEqual(ending.midX, start.midX, accuracy: 1.5)
        XCTAssertEqual(ending.midY, start.midY, accuracy: 1.5)
        XCTAssertEqual(ending.width, start.width, accuracy: 1.5)
    }

    /// A switch has to silence the drum that already beats, not just change its picture. The finger rests on it
    /// for a moment, as a real one does.
    @MainActor
    func testABeatingDrumGoesSilentAndStill() {
        let app = launch(["-timeScale", "1", "-countFeedback"])
        app.openMiniGame("slowerRhythm")
        app.tapElement("mini.rhythm.lead")
        func played() -> (sound: Int, vibration: Int) {
            let parts = app.node("test.feedback").label.split(separator: ",").compactMap { Int($0) }
            return parts.count == 2 ? (parts[0], parts[1]) : (-1, -1)
        }
        func grows() -> (sound: Bool, vibration: Bool) {
            Thread.sleep(forTimeInterval: 1)
            let first = played()
            Thread.sleep(forTimeInterval: 3)
            let second = played()
            return (second.sound > first.sound, second.vibration > first.vibration)
        }
        var now = grows()
        XCTAssertTrue(now.sound && now.vibration, "The drum does not play")
        app.node("mini.rhythm.sound").press(forDuration: 0.2)
        now = grows()
        XCTAssertFalse(now.sound, "Still sounds")
        XCTAssertTrue(now.vibration)
        app.node("mini.rhythm.vibration").press(forDuration: 0.2)
        now = grows()
        XCTAssertFalse(now.sound || now.vibration, "Still plays")
        app.node("mini.rhythm.sound").press(forDuration: 0.2)
        app.node("mini.rhythm.vibration").press(forDuration: 0.2)
        now = grows()
        XCTAssertTrue(now.sound && now.vibration, "Does not come back")
    }
}
