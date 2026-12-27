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

    func waitForElementToGo(_ id: String, timeout: TimeInterval = 10) -> Bool {
        node(id).waitForNonExistence(timeout: timeout)
    }

    /// Waits until the element's accessibility label equals the text (labels update after
    /// a language switch without a relaunch).
    func waitForLabel(_ id: String, _ label: String, timeout: TimeInterval = 10) -> Bool {
        let el = node(id)
        guard el.waitForExistence(timeout: timeout) else { return false }
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: el)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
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

    // MARK: - Tabs

    /// Tab order: 0 Home, 1 Toolkit, 2 Journal, 3 Insights, 4 Settings.
    /// Tapped by position because the labels depend on the app language.
    func openTab(_ index: Int, file: StaticString = #filePath, line: UInt = #line) {
        let bar = tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 15), "Tab bar missing", file: file, line: line)
        let button = bar.buttons.element(boundBy: index)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Tab \(index) missing", file: file, line: line)
        button.tap()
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

    /// Polish is the app default. Existing scenarios assert English copy, so they pin
    /// English with `-appLanguage en`; pass `language: nil` to launch in the default (Polish).
    @MainActor
    func launch(_ extra: [String] = [], language: String? = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + (language.map { ["-appLanguage", $0] } ?? []) + extra
        // The same way to offer something else in every test, unless the test asks for another one.
        if !extra.contains("-miniOtherTurn") { app.launchArguments += ["-miniOtherTurn", "0"] }
        app.launch()
        return app
    }

    @MainActor
    func type(_ words: String, into id: String, _ app: XCUIApplication) {
        let field = app.node(id)
        XCTAssertTrue(field.waitForExistence(timeout: 15), "\(id) is missing")
        // A tap that lands while a sheet is still arriving is dropped on a slow Mac,
        // and typing without the cursor fails the whole test.
        let hasCursor = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<3 {
            field.tap()
            let cursor = XCTNSPredicateExpectation(predicate: hasCursor, object: field)
            if XCTWaiter().wait(for: [cursor], timeout: 8) == .completed { break }
        }
        field.typeText(words)
    }

    /// CI names the activities that changed (LEAVE_GAMES), so that a test over all of them opens only those.
    func onlyAsked(_ games: [String]) -> [String] {
        let asked = (ProcessInfo.processInfo.environment["LEAVE_GAMES"] ?? "").split(separator: ",").map(String.init)
        return asked.isEmpty ? games : games.filter(asked.contains)
    }
}
