import XCTest

@MainActor
extension XCUIApplication {
    /// Any element with this accessibility identifier, whatever its type.
    func node(_ id: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Waits for the element, scrolls it into view if needed, then taps it.
    func tapElement(_ id: String, timeout: TimeInterval = 15,
                    file: StaticString = #filePath, line: UInt = #line) {
        let el = node(id)
        XCTAssertTrue(el.waitForExistence(timeout: timeout), "Missing element \(id)", file: file, line: line)
        var attempts = 0
        while !el.isHittable && attempts < 6 {
            swipeUp(velocity: .slow)
            attempts += 1
        }
        el.tap()
    }

    func waitFor(_ id: String, timeout: TimeInterval = 15) -> Bool {
        node(id).waitForExistence(timeout: timeout)
    }

    func valueOf(_ id: String, timeout: TimeInterval = 15) -> String? {
        let el = node(id)
        guard el.waitForExistence(timeout: timeout) else { return nil }
        return el.value as? String
    }

    /// True if any static text on screen contains the word (case-insensitive).
    func hasStaticText(containing word: String) -> Bool {
        staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", word)).count > 0
    }

    // MARK: - Emergency helpers

    func startEmergency(file: StaticString = #filePath, line: UInt = #line) {
        tapElement("home.emergency", file: file, line: line)
        // A tap that lands while the freshly launched app is still settling can be dropped.
        // If the cover did not open and Home is still interactive, tap once more.
        if !waitFor("danger.no", timeout: 5) {
            let button = node("home.emergency")
            if button.exists && button.isHittable { button.tap() }
        }
        XCTAssertTrue(waitFor("danger.no"), "Danger check did not appear", file: file, line: line)
    }

    /// From the danger check: answers No, rates, optionally tags, continues.
    func answerNoAndRate(_ value: Int, tag: String? = nil) {
        tapElement("danger.no")
        rate(value, tag: tag)
    }

    func rate(_ value: Int, tag: String? = nil) {
        tapElement("intensity.\(value)")
        if let tag { tapElement("tag.\(tag)") }
        tapElement("intensity.continue")
    }

    /// Finishes the current regulate/refocus exercise with the always-visible button.
    func finishExercise() {
        tapElement("exercise.done")
    }

    func skipInterrupt() {
        tapElement("interrupt.next")
    }
}

class SteadyUITestCase: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + extra
        app.launch()
        return app
    }
}
