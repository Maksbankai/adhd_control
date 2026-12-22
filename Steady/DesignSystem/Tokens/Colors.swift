import SwiftUI
import UIKit

/// One colour token: hex values for light and dark, with optional Increase Contrast overrides.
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

/// Raw palette. Views use `Color.lab.*`. `PaletteContrastTests` checks every text pair against WCAG AA.
enum Palette {
    /// Ground of "Now".
    static let sky = ThemeHex(light: 0xDCE8F4, dark: 0x141A2B)
    /// Ground of Tools, Journal, Settings and every reading screen.
    static let paper = ThemeHex(light: 0xF3F6FA, dark: 0x11141E)
    static let card = ThemeHex(light: 0xFFFFFF, dark: 0x1E2332)
    /// Quiet fills: chips, tracks, secondary tiles.
    static let mist = ThemeHex(light: 0xE4EBF3, dark: 0x2B3246)

    /// The thread, text and filled buttons are all the same ink.
    static let ink = ThemeHex(light: 0x24182F, dark: 0xF3EFF8)
    static let inkSoft = ThemeHex(light: 0x574D65, dark: 0xBDB6CC, lightHighContrast: 0x24182F, darkHighContrast: 0xF3EFF8)
    /// Text on an ink fill.
    static let onInk = ThemeHex(light: 0xFFFFFF, dark: 0x1B1427)
    static let line = ThemeHex(light: 0xD8DFE8, dark: 0x343C52, lightHighContrast: 0x7C7690, darkHighContrast: 0x8F88A6)
    /// Control outlines, at least 3:1 on cards and paper.
    static let outline = ThemeHex(light: 0x7C7690, dark: 0x8F88A6)

    /// A switch that is on. The knob is always white, so dark mode needs a mid tone.
    static let switchOn = ThemeHex(light: 0x24182F, dark: 0x8F88A6)

    /// Danger only: SOS, emergency calls, "yes, there is danger".
    static let danger = ThemeHex(light: 0xC4161C, dark: 0xD62D33)
    static let onDanger = ThemeHex(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let dangerText = ThemeHex(light: 0xB01218, dark: 0xFF9A94)

    /// Field colour by intensity: calm sky at 0, warm peach at 10.
    static let feeling: [(at: Double, color: ThemeHex)] = [
        (0, ThemeHex(light: 0xCFE4F5, dark: 0x13243A)),
        (0.35, ThemeHex(light: 0xE1E2F3, dark: 0x221F3C)),
        (0.65, ThemeHex(light: 0xF7D6CF, dark: 0x3A2036)),
        (1, ThemeHex(light: 0xFFBE94, dark: 0x4E2620))
    ]

    /// Field hex at a level 0...1, for one appearance.
    static func feelingHex(_ level: Double, dark: Bool) -> UInt32 {
        let x = min(max(level, 0), 1)
        for i in 1..<feeling.count where x <= feeling[i].at {
            let a = feeling[i - 1], b = feeling[i]
            let t = (x - a.at) / (b.at - a.at)
            return mix(dark ? a.color.dark : a.color.light, dark ? b.color.dark : b.color.light, t)
        }
        let last = feeling[feeling.count - 1].color
        return dark ? last.dark : last.light
    }

    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let x = Double((a >> shift) & 0xFF), y = Double((b >> shift) & 0xFF)
            return UInt32((x + (y - x) * t).rounded()) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }
}

extension Color {
    /// Semantic colours. The only colours feature views may use.
    static let lab = Lab()

    struct Lab {
        let sky = Color(Palette.sky)
        let paper = Color(Palette.paper)
        let card = Color(Palette.card)
        let mist = Color(Palette.mist)
        let ink = Color(Palette.ink)
        let inkSoft = Color(Palette.inkSoft)
        let onInk = Color(Palette.onInk)
        let line = Color(Palette.line)
        let outline = Color(Palette.outline)
        let switchOn = Color(Palette.switchOn)
        let danger = Color(Palette.danger)
        let onDanger = Color(Palette.onDanger)
        let dangerText = Color(Palette.dangerText)
    }

    init(_ token: ThemeHex) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: token.hex(dark: traits.userInterfaceStyle == .dark,
                                   highContrast: traits.accessibilityContrast == .high))
        })
    }

    /// Field colour for a level 0...1.
    static func feeling(_ level: Double) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: Palette.feelingHex(level, dark: traits.userInterfaceStyle == .dark))
        })
    }

    /// Translucent sheet on top of a field colour (answer rows, quiet pills).
    static let veil = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.12) : UIColor(white: 1, alpha: 0.62)
    })
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// WCAG 2.x contrast maths, used by tests.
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
