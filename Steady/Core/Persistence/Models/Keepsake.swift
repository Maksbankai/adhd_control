import Foundation
import SwiftData

/// 13. Moi ludzie. Real words somebody wrote to the person, with a photo if they like.
/// Collected on a quiet day, read on a bad one. Stays until the person deletes it.
@Model
final class Keepsake {
    var id: UUID = UUID()
    var person: String = ""
    var words: String = ""
    /// A small JPEG inside the protected store, never a link to the photo library.
    var photo: Data?
    /// Put out of sight after a quarrel or a loss, without throwing it away.
    var isHidden: Bool = false
    var createdAt: Date = Date()

    init(person: String, words: String, photo: Data? = nil) {
        self.id = UUID()
        self.person = person
        self.words = words
        self.photo = photo
        self.createdAt = Date()
    }
}
