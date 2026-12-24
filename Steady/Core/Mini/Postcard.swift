import Foundation

/// 8. Ja za tydzień. A postcard from one good moment of the coming week.
struct Postcard: Codable, Hashable {
    enum Place: String, Codable, CaseIterable {
        case home, city, forest, water
    }

    var what = ""
    var place: Place?
    var isEvening = false
    var sound: String?
    /// What tempts right now: "buy it", "quit it".
    var wish = ""

    static let week: TimeInterval = 7 * 86_400

    /// The way it waits in the store for a week.
    var stored: String {
        (try? JSONEncoder().encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    init(what: String = "", place: Place? = nil, isEvening: Bool = false, sound: String? = nil, wish: String = "") {
        self.what = what
        self.place = place
        self.isEvening = isEvening
        self.sound = sound
        self.wish = wish
    }

    init?(stored: String) {
        guard let card = try? JSONDecoder().decode(Postcard.self, from: Data(stored.utf8)) else { return nil }
        self = card
    }
}
