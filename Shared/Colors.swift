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
    // Steady 3, palette "Krem i miód" from Tokens.generated.swift. Light theme only for now, so the
    // dark values repeat the light ones (the app also forces .light; widgets follow the system).
    private static func one(_ hex: UInt32, highContrast: UInt32? = nil) -> ThemeHex {
        ThemeHex(light: hex, dark: hex, lightHighContrast: highContrast, darkHighContrast: highContrast)
    }

    static let backgroundPrimary   = one(Tokens.Hex.bg)
    static let backgroundSecondary = one(Tokens.Hex.bg2)
    static let surfacePrimary      = one(Tokens.Hex.surface)
    static let surfaceSecondary    = one(Tokens.Hex.bg2)

    static let textPrimary   = one(Tokens.Hex.ink)
    static let textSecondary = one(Tokens.Hex.ink2, highContrast: Tokens.Hex.ink)
    /// Non-text only (disabled glyphs, decoration). Never informational text.
    static let textTertiary  = one(0xA89D86)

    /// Soft brand surfaces (pearl glow, chart fills, illustration). Never text.
    static let accentPrimary  = one(Tokens.Hex.glow)
    /// Accent text, icons, active states, control tints, outlines.
    static let accentStrong   = one(Tokens.Hex.accentInk)
    /// Filled primary actions (main pill, hero, selected chip, widget). Always with `onAccentFill`.
    static let accentFill     = one(Tokens.Hex.accent)
    static let onAccentFill   = one(Tokens.Hex.onAccent)
    /// Bottom edge of the sticker pill: accent darkened 30%. Non-text.
    static let accentEdge     = one(0xB38D2A)
    /// Subtle accent backgrounds (selected chip, hot orbit target, icon tiles).
    static let accentSoft     = one(Tokens.Hex.soft)

    /// Clay decoration (non-text).
    static let accentWarm     = one(0xC68A6B)
    /// Clay when it has to carry text or an icon.
    static let accentWarmText = one(0x9A5B3C)

    /// Full-screen stage gradient for exercises and Emergency Mode.
    static let stageFrom = one(Tokens.Hex.stageFrom)
    static let stageTo   = one(Tokens.Hex.stageTo)
    /// The pearl's gradient stops and glow.
    static let pearl1 = one(Tokens.Hex.pearl1)
    static let pearl2 = one(Tokens.Hex.pearl2)
    static let pearl3 = one(Tokens.Hex.pearl3)

    /// Danger only: "I'm in danger", emergency calls, critical safety warnings.
    static let danger   = one(Tokens.Hex.danger)
    static let onDanger = one(Tokens.Hex.onDanger)
    /// Danger-coloured text, icons and outlines drawn on a surface (SOS pill).
    static let dangerOnSurface = one(Tokens.Hex.danger)

    /// Hairlines between editorial rows and around surfaces.
    static let border       = one(0xE6DED2, highContrast: 0x8F846C)
    /// Field and control outlines: at least 3:1 against surfaces (WCAG 1.4.11).
    static let borderStrong = one(0x8F846C)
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
        static let accentEdge = Color(Palette.accentEdge)
        static let accentSoft = Color(Palette.accentSoft)
        static let accentWarm = Color(Palette.accentWarm)
        static let accentWarmText = Color(Palette.accentWarmText)
        static let stageFrom = Color(Palette.stageFrom)
        static let stageTo = Color(Palette.stageTo)
        static let pearl1 = Color(Palette.pearl1)
        static let pearl2 = Color(Palette.pearl2)
        static let pearl3 = Color(Palette.pearl3)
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
