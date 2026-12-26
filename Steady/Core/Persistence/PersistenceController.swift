import Foundation
import SwiftData

@MainActor
enum PersistenceController {
    static let modelTypes: [any PersistentModel.Type] = [
        EmergencySession.self, StageResult.self, ExerciseFeedback.self, JournalEntry.self,
        TriggerItem.self, ToolkitItem.self, UserProfile.self, CrisisPlan.self, TrustedContact.self,
        MiniState.self, ReturnItem.self, Keepsake.self, Guess.self, GoodMoment.self,
        KeptThread.self
    ]

    static var schema: Schema { Schema(modelTypes) }

    /// Store lives in its own folder: Application Support/Store/Steady.store
    static func storeDirectory() throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true)
        return base.appendingPathComponent("Store", isDirectory: true)
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        if inMemory {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try ModelContainer(for: schema, configurations: config)
        }
        let dir = try storeDirectory()
        try makeContainerDirectory(dir)
        let config = ModelConfiguration("Steady", schema: schema,
                                        url: dir.appendingPathComponent("Steady.store"),
                                        allowsSave: true,
                                        cloudKitDatabase: ModelConfiguration.CloudKitDatabase.none)
        let container = try ModelContainer(for: schema, configurations: config)
        protectFiles(in: dir)
        return container
    }

    /// Creates the store folder with Complete file protection and excludes it from backups.
    static func makeContainerDirectory(_ dir: URL) throws {
        let fm = FileManager.default
        if !fm.fileExists(atPath: dir.path) {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true,
                                   attributes: [.protectionKey: FileProtectionType.complete])
        }
        try? fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: dir.path)
        var mutableDir = dir
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? mutableDir.setResourceValues(values)
    }

    /// Sets Complete protection on .store, -wal and -shm explicitly; does not rely on inheritance.
    /// Called after opening the store and again whenever the app becomes active.
    static func protectFiles(in dir: URL) {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
        for url in files {
            try? fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        }
    }

    static func protectStoreFiles() {
        guard let dir = try? storeDirectory() else { return }
        protectFiles(in: dir)
    }

    static func removeStoreFiles() throws {
        let dir = try storeDirectory()
        if FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.removeItem(at: dir)
        }
    }
}

@MainActor
enum ProfileStore {
    /// Fetch-or-create the singleton profile.
    static func current(_ context: ModelContext) -> UserProfile {
        let descriptor = FetchDescriptor<UserProfile>()
        if let existing = (try? context.fetch(descriptor))?.first { return existing }
        let profile = UserProfile()
        context.insert(profile)
        try? context.save()
        return profile
    }

    static func crisisPlan(_ context: ModelContext) -> CrisisPlan {
        if let existing = (try? context.fetch(FetchDescriptor<CrisisPlan>()))?.first { return existing }
        let plan = CrisisPlan()
        context.insert(plan)
        try? context.save()
        return plan
    }

    static func favourites(_ context: ModelContext) -> Set<ExerciseID> {
        let items = (try? context.fetch(FetchDescriptor<ToolkitItem>())) ?? []
        return Set(items.filter { $0.kindRaw == ToolkitItem.favouriteKind }.compactMap(\.exerciseID))
    }

    static func isFavourite(_ id: ExerciseID, context: ModelContext) -> Bool {
        favourites(context).contains(id)
    }

    static func toggleFavourite(_ id: ExerciseID, context: ModelContext) {
        let items = (try? context.fetch(FetchDescriptor<ToolkitItem>())) ?? []
        let matches = items.filter { $0.kindRaw == ToolkitItem.favouriteKind && $0.exerciseIDRaw == id.rawValue }
        if matches.isEmpty {
            let count = items.filter { $0.kindRaw == ToolkitItem.favouriteKind }.count
            context.insert(ToolkitItem(kind: ToolkitItem.favouriteKind,
                                       title: ExerciseCatalog.exercise(id).name,
                                       exerciseID: id, sortIndex: count))
        } else {
            for item in matches { context.delete(item) }
        }
        try? context.save()
    }

    static func feedbackStats(_ context: ModelContext, now: Date = Date()) -> [ExerciseID: ExerciseStats] {
        let all = (try? context.fetch(FetchDescriptor<ExerciseFeedback>())) ?? []
        return HistorySummarizer.summarize(all.compactMap(\.snapshot), now: now)
    }
}

@MainActor
enum DataEraser {
    /// Deletes every record and resets the profile (onboarding shows again).
    static func deleteAll(in context: ModelContext) throws {
        try deleteAll(StageResult.self, in: context)
        try deleteAll(EmergencySession.self, in: context)
        try deleteAll(ExerciseFeedback.self, in: context)
        try deleteAll(JournalEntry.self, in: context)
        try deleteAll(TriggerItem.self, in: context)
        try deleteAll(ToolkitItem.self, in: context)
        try deleteAll(CrisisPlan.self, in: context)
        try deleteAll(TrustedContact.self, in: context)
        try deleteAll(MiniState.self, in: context)
        try deleteAll(ReturnItem.self, in: context)
        try deleteAll(Keepsake.self, in: context)
        try deleteAll(Guess.self, in: context)
        try deleteAll(GoodMoment.self, in: context)
        try deleteAll(KeptThread.self, in: context)
        // The profile object stays alive (views may still hold it); its values are reset.
        let profiles = try context.fetch(FetchDescriptor<UserProfile>())
        if let first = profiles.first {
            first.resetToDefaults()
            for extra in profiles.dropFirst() { context.delete(extra) }
        } else {
            context.insert(UserProfile())
        }
        try context.save()
    }

    private static func deleteAll<T: PersistentModel>(_ type: T.Type, in context: ModelContext) throws {
        let items = try context.fetch(FetchDescriptor<T>())
        for item in items { context.delete(item) }
    }
}
