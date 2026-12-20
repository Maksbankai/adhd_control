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

    @Test func readsAppGroupsFromProvisioningProfile() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>Entitlements</key><dict>
        <key>com.apple.security.application-groups</key>
        <array><string>group.com.maksbankai.steady.ABCDE12345</string></array>
        </dict></dict></plist>
        """
        var blob = Data([0x30, 0x80, 0x06, 0x09])
        blob.append(xml.data(using: .utf8)!)
        blob.append(Data([0x00, 0x00, 0xA0]))
        #expect(WidgetShared.groups(inProvisioningProfile: blob) == ["group.com.maksbankai.steady.ABCDE12345"])
        #expect(WidgetShared.groups(inProvisioningProfile: Data("junk".utf8)).isEmpty)
    }
}

