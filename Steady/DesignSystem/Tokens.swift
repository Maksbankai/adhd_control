import SwiftUI
import UIKit

// Semantic colour tokens from docs/04-UX-spec.md section 8.1 (light / dark).
extension Color {
    static let bgBase = Color(light: 0xF6F4EF, dark: 0x14181C)
    static let bgSurface = Color(light: 0xFFFFFF, dark: 0x1E252B)
    static let bgSunken = Color(light: 0xECE9E1, dark: 0x0F1316)
    static let textPrimary = Color(light: 0x1D2A33, dark: 0xEEF1F3)
    static let textSecondary = Color(light: 0x4B5A64, dark: 0xB4C0C8)
    static let calmPrimary = Color(light: 0x2F6F73, dark: 0x6FC3C6)
    static let calmPrimaryText = Color(light: 0xFFFFFF, dark: 0x0F1316)
    static let calmSoft = Color(light: 0xD8ECEC, dark: 0x1F3A3C)
    static let accentWarm = Color(light: 0xB26A3C, dark: 0xE3A27A)
    static let dangerBg = Color(light: 0xB3261E, dark: 0xF2B8B5)
    static let dangerText = Color(light: 0xFFFFFF, dark: 0x410E0B)
    static let divider = Color(light: 0xD7D3C9, dark: 0x2E383F)

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}

enum Spacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    static let margin: CGFloat = 20
}

enum Radius {
    static let card: CGFloat = 20
    static let button: CGFloat = 28
}
