import Foundation
import SwiftData

/// 38. Nić. Up to four things that have been the person's own for years. Kept only if they ask for it;
/// a new thread takes the place of the old one.
@Model
final class KeptThread {
    var id: UUID = UUID()
    /// One bead a line.
    var text: String = ""
    var createdAt: Date = Date()

    var beads: [String] { TextLines.split(text) }

    init(_ beads: [String], now: Date = Date()) {
        self.id = UUID()
        self.text = TextLines.join(beads)
        self.createdAt = now
    }
}

@MainActor
enum ThreadStore {
    static func current(_ context: ModelContext) -> KeptThread? {
        let all = (try? context.fetch(FetchDescriptor<KeptThread>())) ?? []
        return all.max { $0.createdAt < $1.createdAt }
    }

    static func keep(_ beads: [String], _ context: ModelContext) {
        remove(context)
        context.insert(KeptThread(beads))
        try? context.save()
    }

    static func remove(_ context: ModelContext) {
        for thread in (try? context.fetch(FetchDescriptor<KeptThread>())) ?? [] { context.delete(thread) }
        try? context.save()
    }
}
