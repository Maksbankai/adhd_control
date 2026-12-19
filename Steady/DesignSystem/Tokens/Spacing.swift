import SwiftUI

/// 4 pt based spacing scale (spec section 5).
enum Spacing {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let sm: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
    /// Screen side margin.
    static let margin: CGFloat = 20
    static let cardPadding: CGFloat = 16
    static let cardPaddingLarge: CGFloat = 20
    static let sectionGap: CGFloat = 24
}

/// Minimum sizes for tap targets.
enum HitTarget {
    static let minimum: CGFloat = 44
    static let primary: CGFloat = 56
    /// Primary action inside Emergency Mode steps.
    static let emergencyPrimary: CGFloat = 60
    static let heroMinHeight: CGFloat = 220
}
