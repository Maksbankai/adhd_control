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
}
