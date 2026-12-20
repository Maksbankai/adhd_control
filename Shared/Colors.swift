import SwiftUI
import UIKit

/// One colour token: hex values for light and dark, with optional Increase Contrast overrides.
/// Values come from docs/redesign/01-design-specification.md section 3.
struct ThemeHex: Equatable, Sendable {
    let light: UInt32
    let dark: UInt32
    var lightHighContrast: UInt32? = nil
    var darkHighContrast: UInt32? = nil

    func hex(dark isDark: Bool, highContrast: Bool) -> UInt32 {
        if isDark { return highContrast ? (darkHighContrast ?? dark) : dark }
        return highContrast ? (lightHighContrast ?? light) : light
    }
}

/// Raw palette. Views never read this directly: use `Color.steady.*`.
/// `DesignTokenContrastTests` checks the text/fill pairs in this table against WCAG AA.
enum Palette {
    // "Słoneczny poranek" (Maks chose option 4 on 2026-12-20): warm white, honey yellow, deep amber text.
    static let backgroundPrimary   = ThemeHex(light: 0xFFFBF0, dark: 0x1A1710)
    static let backgroundSecondary = ThemeHex(light: 0xFBF3E2, dark: 0x211D15)
    static let surfacePrimary      = ThemeHex(light: 0xFFFFFF, dark: 0x26221A)
    static let surfaceSecondary    = ThemeHex(light: 0xFBF5E8, dark: 0x2E2920)

    static let textPrimary   = ThemeHex(light: 0x2B2416, dark: 0xF7F1E2)
    static let textSecondary = ThemeHex(light: 0x6A5F48, dark: 0xBDB29A,
                                        lightHighContrast: 0x2B2416, darkHighContrast: 0xF7F1E2)
    /// Non-text only (disabled glyphs, decoration). Never informational text.
    static let textTertiary  = ThemeHex(light: 0xA89D86, dark: 0x857B66)

    /// Soft brand surfaces (orb, chart fills, illustration). Never text.
    static let accentPrimary  = ThemeHex(light: 0xFFD866, dark: 0xFFC93C)
    /// Accent text, icons, active states, control tints, outlines.
    static let accentStrong   = ThemeHex(light: 0x8A5A00, dark: 0xFFD466)
    /// Filled primary actions (main button, hero card, selected chip, widget). Always with `onAccentFill`.
    static let accentFill     = ThemeHex(light: 0xFFC93C, dark: 0xFFC93C)
    static let onAccentFill   = ThemeHex(light: 0x2B2416, dark: 0x2B2416)
    /// Subtle accent backgrounds.
    static let accentSoft     = ThemeHex(light: 0xFFF0C2, dark: 0x3D3418)

    /// Clay decoration (non-text).
    static let accentWarm     = ThemeHex(light: 0xC68A6B, dark: 0xB07A5E)
    /// Clay when it has to carry text or an icon.
    static let accentWarmText = ThemeHex(light: 0x9A5B3C, dark: 0xD9A486)

    /// Danger only: "I'm in danger", emergency calls, critical safety warnings.
    static let danger   = ThemeHex(light: 0xB3261E, dark: 0xC8372E)
    static let onDanger = ThemeHex(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Danger-coloured text, icons and outlines drawn on a surface (outline button, toolbar capsule).
    /// Lighter in dark mode, where the fill red is below 4.5:1 as text.
    static let dangerOnSurface = ThemeHex(light: 0xB3261E, dark: 0xFF8A80)

    static let border       = ThemeHex(light: 0xEFE6D2, dark: 0x3A342A,
                                       lightHighContrast: 0x8F846C, darkHighContrast: 0x7A705C)
    /// Field and control outlines: at least 3:1 against surfaces (WCAG 1.4.11).
    static let borderStrong = ThemeHex(light: 0x8F846C, dark: 0x7A705C)
}

extension Color {
    /// Semantic colour tokens. The only colours feature views may use.
    enum steady {
        static let backgroundPrimary = Color(Palette.backgroundPrimary)
        static let backgroundSecondary = Color(Palette.backgroundSecondary)
        static let surfacePrimary = Color(Palette.surfacePrimary)
        static let surfaceSecondary = Color(Palette.surfaceSecondary)
        static let textPrimary = Color(Palette.textPrimary)
        static let textSecondary = Color(Palette.textSecondary)
        static let textTertiary = Color(Palette.textTertiary)
        static let accentPrimary = Color(Palette.accentPrimary)
        static let accentStrong = Color(Palette.accentStrong)
        static let accentFill = Color(Palette.accentFill)
        static let onAccentFill = Color(Palette.onAccentFill)
        static let accentSoft = Color(Palette.accentSoft)
        static let accentWarm = Color(Palette.accentWarm)
        static let accentWarmText = Color(Palette.accentWarmText)
        static let danger = Color(Palette.danger)
        static let onDanger = Color(Palette.onDanger)
        static let dangerOnSurface = Color(Palette.dangerOnSurface)
        static let border = Color(Palette.border)
        static let borderStrong = Color(Palette.borderStrong)
    }

    init(_ token: ThemeHex) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: token.hex(dark: traits.userInterfaceStyle == .dark,
                                   highContrast: traits.accessibilityContrast == .high))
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

/// WCAG 2.x contrast maths, used by tests and previews.
enum ContrastMath {
    static func luminance(_ hex: UInt32) -> Double {
        func channel(_ v: UInt32) -> Double {
            let c = Double(v) / 255
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel((hex >> 16) & 0xFF)
            + 0.7152 * channel((hex >> 8) & 0xFF)
            + 0.0722 * channel(hex & 0xFF)
    }

    static func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
}
