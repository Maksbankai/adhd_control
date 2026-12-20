import SwiftUI

/// Corner radii, always used with `.continuous` corners (spec section 5).
enum Radius {
    /// Fields, small buttons, intensity cells.
    static let control: CGFloat = 14
    /// Standard cards.
    static let card: CGFloat = 22
    /// Emergency hero card, Safety card.
    static let cardLarge: CGFloat = 30
    /// Pre-redesign primary button radius; kept until all screens move to the new buttons.
    static let button: CGFloat = 28
}

extension Shape where Self == RoundedRectangle {
    static var controlShape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.control, style: .continuous) }
    static var cardShape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.card, style: .continuous) }
    static var cardLargeShape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous) }
}
