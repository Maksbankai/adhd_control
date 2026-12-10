import XCTest

/// Polish is the default language; English can be chosen in Settings and applies at once.
final class LocalizationUITests: SteadyUITestCase {

    @MainActor
    func test14_defaultLanguageIsPolish() {
        let app = launch(["-region", "PL"], language: nil)

        XCTAssertTrue(app.waitForLabel("home.emergency", "Muszę się uspokoić"),
                      "Home button is not Polish: \(app.node("home.emergency").label)")

        app.startEmergency()
        XCTAssertTrue(app.waitForLabel("danger.question", "Czy tobie lub komuś innemu grozi teraz niebezpieczeństwo?"),
                      "Danger check is not Polish: \(app.node("danger.question").label)")
        XCTAssertEqual(app.node("danger.yes").label, "Tak")
        XCTAssertEqual(app.node("danger.no").label, "Nie")
        XCTAssertEqual(app.node("danger.notSure").label, "Nie wiem")

        // Crisis screen in Polish, with the number from crisis_resources.json.
        app.tapElement("danger.yes")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "112")
        XCTAssertTrue(app.waitForLabel("crisis.emergency.call", "Zadzwoń pod 112"),
                      "Crisis call button is not Polish: \(app.node("crisis.emergency.call").label)")
    }

    @MainActor
    func test15_switchToEnglishInSettings() {
        let app = launch(language: nil)
        XCTAssertTrue(app.waitForLabel("home.emergency", "Muszę się uspokoić"))

        app.tapElement("home.settings")
        XCTAssertTrue(app.waitFor("settings.language.en"), "Language picker missing in Settings")
        app.tapElement("settings.language.en")

        // Applies immediately, no relaunch.
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10),
                      "Settings title did not switch to English")
        XCTAssertTrue(app.node("settings.language.en").isSelected, "English chip not selected")

        app.navigationBars["Settings"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.waitForLabel("home.emergency", "I need to calm down"),
                      "Home button is not English: \(app.node("home.emergency").label)")

        app.startEmergency()
        XCTAssertTrue(app.waitForLabel("danger.question", "Are you or anyone else in danger right now?"))
        XCTAssertEqual(app.node("danger.yes").label, "Yes")
    }
}
