import Foundation
import SwiftData
import Testing
@testable import Steady

@MainActor
@Suite("Widget snapshot", .serialized)
struct WidgetSnapshotTests {

    @Test func roundTripsThroughAFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("snapshot-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let snapshot = WidgetSnapshot(languageCode: "en",
                                      strings: WidgetSnapshot.fallback(languageCode: "en").strings,
                                      shortcuts: [.init(id: "breathSlowExhale", title: "Breathing", symbol: "wind")])
        try snapshot.save(to: url)
        #expect(WidgetSnapshot.load(from: url) == snapshot)
    }

    @Test func missingOrForeignDataGivesNil() throws {
        #expect(WidgetSnapshot.load(from: nil) == nil)
        #expect(WidgetSnapshot.decode(Data("{}".utf8)) == nil)
        var future = WidgetSnapshot.fallback(languageCode: "pl")
        future.version = WidgetSnapshot.currentVersion + 1
        #expect(WidgetSnapshot.decode(try future.encoded()) == nil)
    }

    @Test func fallbackIsPolishUnlessEnglish() {
        #expect(WidgetSnapshot.fallback(languageCode: "pl").strings.calmTitle == "Muszę się uspokoić")
        #expect(WidgetSnapshot.fallback(languageCode: "de").languageCode == "pl")
        #expect(WidgetSnapshot.fallback(languageCode: "en").strings.calmTitle == "I need to calm down")
    }

    @Test func containsOnlyFavouriteExercisesNeverPlans() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        context.insert(ToolkitItem(kind: ToolkitItem.planKind, title: "PRIVATE PLAN",
                                   ifCue: "secret cue", thenAction: "secret action"))
        for (index, id) in [ExerciseID.breathSlowExhale, .pulseCounting, .tenseRelease, .letGo].enumerated() {
            let item = ToolkitItem(kind: ToolkitItem.favouriteKind, exerciseID: id)
            item.sortIndex = index
            context.insert(item)
        }
        try context.save()

        let snapshot = WidgetSnapshotWriter.makeSnapshot(context: context, language: .en)
        #expect(snapshot.shortcuts.map(\.id) == ["breathSlowExhale", "pulseCounting", "tenseRelease"])
        let json = String(decoding: try snapshot.encoded(), as: UTF8.self)
        #expect(!json.contains("PRIVATE PLAN"))
        #expect(!json.contains("secret"))
        #expect(snapshot.strings.calmTitle == "I need to calm down")
    }
}
