import XCTest

/// Scenario 10: no diagnosis. Onboarding never requires one, and Emergency screens
/// never show diagnostic labels.
final class OnboardingNoDiagnosisTests: SteadyUITestCase {

    private let forbidden = ["ADHD", "BPD", "borderline", "disorder"]

    @MainActor
    private func assertNoDiagnosticLabels(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        for word in forbidden {
            XCTAssertFalse(app.hasStaticText(containing: word), "Found \"\(word)\" on an Emergency screen",
                           file: file, line: line)
        }
    }

    @MainActor
    func test10_noDiagnosis() {
        let app = launch(["-showOnboarding", "-region", "US"])

        app.tapElement("onboarding.continue")
        app.tapElement("onboarding.consent.save")
        app.tapElement("onboarding.profile.preferNotToSay")
        app.tapElement("onboarding.skip")

        app.startEmergency()
        assertNoDiagnosticLabels(app)
        app.answerNoAndRate(6)
        XCTAssertTrue(app.waitFor("interrupt.next"))
        assertNoDiagnosticLabels(app)
        app.skipInterrupt()
        XCTAssertTrue(app.waitFor("regulate.exercise"))
        assertNoDiagnosticLabels(app)
        app.finishExercise()
        XCTAssertTrue(app.waitFor("intensity.continue"))
        app.rate(3)
        XCTAssertTrue(app.waitFor("understand.label.angry"))
        assertNoDiagnosticLabels(app)
        app.tapElement("stage.skip")
        XCTAssertTrue(app.waitFor("choose.okForNow"))
        assertNoDiagnosticLabels(app)
        app.tapElement("choose.okForNow")
        app.tapElement("feedback.urge.skip")
        XCTAssertTrue(app.waitFor("feedback.helped"))
        assertNoDiagnosticLabels(app)
        app.tapElement("stage.skip")
        app.tapElement("done.home")
        XCTAssertTrue(app.waitFor("home.emergency"))
    }

    @MainActor
    func test10b_onboardingCanBeSkippedWithoutProfile() {
        let app = launch(["-showOnboarding"])
        app.tapElement("onboarding.continue")
        app.tapElement("onboarding.consent.none")
        app.tapElement("onboarding.skip")
        XCTAssertTrue(app.waitFor("home.emergency"))
    }

    @MainActor
    func test11_emergencyReachableDuringOnboarding() {
        let app = launch(["-showOnboarding", "-region", "US"])
        app.tapElement("onboarding.emergency")
        XCTAssertTrue(app.waitFor("danger.no"))
        app.tapElement("danger.yes")
        XCTAssertEqual(app.valueOf("crisis.emergency.call"), "911")
    }
}
