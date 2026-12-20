import Testing
@testable import Steady

/// Guards the WCAG AA pairs listed in docs/redesign/01-design-specification.md section 3.4.
struct DesignTokenContrastTests {
    struct Pair: CustomStringConvertible, Sendable {
        let name: String
        let fg: ThemeHex
        let bg: ThemeHex
        let minimum: Double
        var description: String { name }
    }

    /// 4.5 = normal text, 3.0 = large text or non-text UI parts.
    static let pairs: [Pair] = [
        Pair(name: "textPrimary on backgroundPrimary", fg: Palette.textPrimary, bg: Palette.backgroundPrimary, minimum: 4.5),
        Pair(name: "textPrimary on backgroundSecondary", fg: Palette.textPrimary, bg: Palette.backgroundSecondary, minimum: 4.5),
        Pair(name: "textPrimary on surfacePrimary", fg: Palette.textPrimary, bg: Palette.surfacePrimary, minimum: 4.5),
        Pair(name: "textPrimary on surfaceSecondary", fg: Palette.textPrimary, bg: Palette.surfaceSecondary, minimum: 4.5),
        Pair(name: "textPrimary on accentSoft", fg: Palette.textPrimary, bg: Palette.accentSoft, minimum: 4.5),
        Pair(name: "textSecondary on backgroundPrimary", fg: Palette.textSecondary, bg: Palette.backgroundPrimary, minimum: 4.5),
        Pair(name: "textSecondary on backgroundSecondary", fg: Palette.textSecondary, bg: Palette.backgroundSecondary, minimum: 4.5),
        Pair(name: "textSecondary on surfacePrimary", fg: Palette.textSecondary, bg: Palette.surfacePrimary, minimum: 4.5),
        Pair(name: "textSecondary on surfaceSecondary", fg: Palette.textSecondary, bg: Palette.surfaceSecondary, minimum: 4.5),
        Pair(name: "accentStrong on backgroundPrimary", fg: Palette.accentStrong, bg: Palette.backgroundPrimary, minimum: 4.5),
        Pair(name: "accentStrong on backgroundSecondary", fg: Palette.accentStrong, bg: Palette.backgroundSecondary, minimum: 4.5),
        Pair(name: "accentStrong on surfacePrimary", fg: Palette.accentStrong, bg: Palette.surfacePrimary, minimum: 4.5),
        Pair(name: "accentStrong on accentSoft", fg: Palette.accentStrong, bg: Palette.accentSoft, minimum: 4.5),
        Pair(name: "onAccentFill on accentFill", fg: Palette.onAccentFill, bg: Palette.accentFill, minimum: 4.5),
        Pair(name: "accentStrong on surfaceSecondary", fg: Palette.accentStrong, bg: Palette.surfaceSecondary, minimum: 4.5),
        Pair(name: "textPrimary on stageFrom", fg: Palette.textPrimary, bg: Palette.stageFrom, minimum: 4.5),
        Pair(name: "textPrimary on stageTo", fg: Palette.textPrimary, bg: Palette.stageTo, minimum: 4.5),
        Pair(name: "textSecondary on accentSoft", fg: Palette.textSecondary, bg: Palette.accentSoft, minimum: 4.5),
        Pair(name: "accentWarmText on backgroundPrimary", fg: Palette.accentWarmText, bg: Palette.backgroundPrimary, minimum: 4.5),
        Pair(name: "accentWarmText on surfacePrimary", fg: Palette.accentWarmText, bg: Palette.surfacePrimary, minimum: 4.5),
        Pair(name: "onDanger on danger", fg: Palette.onDanger, bg: Palette.danger, minimum: 4.5),
        Pair(name: "dangerOnSurface on backgroundPrimary", fg: Palette.dangerOnSurface, bg: Palette.backgroundPrimary, minimum: 4.5),
        Pair(name: "dangerOnSurface on surfacePrimary", fg: Palette.dangerOnSurface, bg: Palette.surfacePrimary, minimum: 4.5),
        Pair(name: "danger fill vs backgroundPrimary (non-text)", fg: Palette.danger, bg: Palette.backgroundPrimary, minimum: 3.0),
        Pair(name: "danger fill vs surfacePrimary (non-text)", fg: Palette.danger, bg: Palette.surfacePrimary, minimum: 3.0),
        Pair(name: "borderStrong vs surfacePrimary (non-text)", fg: Palette.borderStrong, bg: Palette.surfacePrimary, minimum: 3.0),
        Pair(name: "borderStrong vs backgroundPrimary (non-text)", fg: Palette.borderStrong, bg: Palette.backgroundPrimary, minimum: 3.0),
        Pair(name: "accentStrong control vs backgroundPrimary (non-text)", fg: Palette.accentStrong, bg: Palette.backgroundPrimary, minimum: 3.0),
    ]

    @Test(arguments: pairs)
    func pairMeetsMinimumInBothThemes(_ pair: Pair) {
        for dark in [false, true] {
            for highContrast in [false, true] {
                let ratio = ContrastMath.ratio(pair.fg.hex(dark: dark, highContrast: highContrast),
                                               pair.bg.hex(dark: dark, highContrast: highContrast))
                #expect(ratio >= pair.minimum,
                        "\(pair.name) dark=\(dark) hc=\(highContrast): \(ratio) < \(pair.minimum)")
            }
        }
    }

    @Test func accentPrimaryIsNeverReadableTextOnLightBackgrounds() {
        // Documents the rule rather than allowing it: the soft brand yellow is never readable text on light paper.
        let ratio = ContrastMath.ratio(Palette.accentPrimary.light, Palette.backgroundPrimary.light)
        #expect(ratio < 4.5)
    }

    @Test func contrastMathMatchesKnownValues() {
        #expect(abs(ContrastMath.ratio(0x000000, 0xFFFFFF) - 21) < 0.01)
        #expect(abs(ContrastMath.ratio(0xFFFFFF, 0xFFFFFF) - 1) < 0.01)
    }
}
