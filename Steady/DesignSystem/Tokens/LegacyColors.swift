import SwiftUI

// Phase 2 bridge: the names used by screens before the redesign, mapped onto the new
// semantic tokens so every screen picks up the new palette at once. Screens move to
// `Color.steady.*` as they are redesigned (Phases 4-6); delete this file at the end of Phase 6.
extension Color {
    static let bgBase = Color.steady.backgroundPrimary
    static let bgSurface = Color.steady.surfacePrimary
    static let bgSunken = Color.steady.backgroundSecondary
    static let textPrimary = Color.steady.textPrimary
    static let textSecondary = Color.steady.textSecondary
    static let calmPrimary = Color.steady.accentStrong
    static let calmPrimaryText = Color.steady.onAccentStrong
    static let calmSoft = Color.steady.accentSoft
    static let accentWarm = Color.steady.accentWarmText
    static let dangerBg = Color.steady.danger
    static let dangerText = Color.steady.onDanger
    static let divider = Color.steady.border
}
