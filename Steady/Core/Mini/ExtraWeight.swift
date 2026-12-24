import Foundation

/// 9. Co dokłada ciężaru. Six things of the body that make a real feeling heavier.
enum ExtraWeight: String, CaseIterable, Identifiable, Sendable {
    case hunger, sleep, thirst, pain, noise, noBreak

    var id: String { rawValue }
    var question: String { L10n.tr("mini.weight.\(rawValue).ask") }
    /// A word that fits on a weight.
    var name: String { L10n.tr("mini.weight.\(rawValue).name") }
    /// One thing to do about it now.
    var action: String { L10n.tr("mini.weight.\(rawValue).do") }

    /// The question about food can be switched off for good (eating disorders) [CR].
    static func questions(asksAboutFood: Bool) -> [ExtraWeight] {
        allCases.filter { asksAboutFood || $0 != .hunger }
    }
}
