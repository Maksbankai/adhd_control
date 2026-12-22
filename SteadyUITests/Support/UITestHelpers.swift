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

    enum Tab: String, CaseIterable { case now, tools, journal }

    func openTab(_ tab: Tab, file: StaticString = #filePath, line: UInt = #line) {
        tapElement("tab.\(tab.rawValue)", file: file, line: line)
    }

    func openPatterns() {
        openTab(.journal)
        tapElement("journal.segment.patterns")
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

    /// From the danger check: answers No and goes through the first rating's pages.
    /// `isQuick` has no feeling page; the "is it about a person" page only comes at 7 and above.
    func answerNoAndRate(_ value: Int, tag: String? = nil, isQuick: Bool = false, provoked: String = "skip") {
        tapElement("danger.no")
        rate(value)
        if !isQuick { tapElement(tag.map { "tag.\($0)" } ?? "tag.skip") }
        if value >= 7 { tapElement("provoked.\(provoked)") }
    }

    func rate(_ value: Int) {
        tapElement("intensity.\(value)")
        tapElement("intensity.continue")
    }

    /// Ends the current exercise: timed ones have a Done button, step by step ones are skipped.
    func finishExercise(_ prefix: String = "regulate") {
        XCTAssertTrue(waitFor("\(prefix).exercise"))
        if node("exercise.done").exists {
            tapElement("exercise.done")
        } else {
            tapElement("\(prefix).change")
            tapElement("stage.skip")
        }
    }

    /// Picks the "It helped" style answer after passing the optional questions before it.
    func answerFeedback(_ rating: String, urge: String = "skip") {
        if waitFor("feedback.intensity.continue", timeout: 2) { tapElement("feedback.intensity.continue") }
        tapElement("feedback.urge.\(urge)")
        tapElement("feedback.\(rating)")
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
        app.launch()
        return app
    }
}
