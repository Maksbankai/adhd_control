import CoreGraphics
import Testing
@testable import Steady

/// WCAG AA for every text and control pair of the design, in both appearances.
struct PaletteContrastTests {
    struct Pair: CustomStringConvertible, Sendable {
        let description: String
        let front: ThemeHex
        let back: ThemeHex
        /// 4.5 for text, 3 for large text and control outlines.
        let minimum: Double
    }

    static let pairs: [Pair] = {
        let grounds = [("sky", Palette.sky), ("paper", Palette.paper), ("card", Palette.card), ("mist", Palette.mist)]
        var all: [Pair] = grounds.flatMap { name, ground in
            [Pair(description: "ink on \(name)", front: Palette.ink, back: ground, minimum: 4.5),
             Pair(description: "inkSoft on \(name)", front: Palette.inkSoft, back: ground, minimum: 4.5)]
        }
        for (name, ground) in grounds.dropLast() {
            all.append(Pair(description: "danger on \(name)", front: Palette.danger, back: ground, minimum: 3))
            all.append(Pair(description: "dangerText on \(name)", front: Palette.dangerText, back: ground, minimum: 4.5))
            all.append(Pair(description: "outline on \(name)", front: Palette.outline, back: ground, minimum: 3))
        }
        all.append(Pair(description: "onInk on ink", front: Palette.onInk, back: Palette.ink, minimum: 4.5))
        all.append(Pair(description: "onDanger on danger", front: Palette.onDanger, back: Palette.danger, minimum: 4.5))
        return all
    }()

    @Test(arguments: pairs)
    func pairMeetsMinimum(_ pair: Pair) {
        for dark in [false, true] {
            for highContrast in [false, true] {
                let ratio = ContrastMath.ratio(pair.front.hex(dark: dark, highContrast: highContrast),
                                               pair.back.hex(dark: dark, highContrast: highContrast))
                #expect(ratio >= pair.minimum, "\(pair) dark=\(dark) high=\(highContrast): \(ratio)")
            }
        }
    }

    /// The field changes colour with the feeling, so text must stay readable at every level,
    /// also on the translucent answer rows (62% white in light, 12% white in dark).
    @Test(arguments: [false, true])
    func inkIsReadableOnEveryFeeling(dark: Bool) {
        for step in 0...20 {
            let field = Palette.feelingHex(Double(step) / 20, dark: dark)
            let row = Palette.mix(field, 0xFFFFFF, dark ? 0.12 : 0.62)
            let ink = Palette.ink.hex(dark: dark, highContrast: false)
            #expect(ContrastMath.ratio(ink, field) >= 7, "level \(step), dark=\(dark)")
            #expect(ContrastMath.ratio(ink, row) >= 7, "row at level \(step), dark=\(dark)")
        }
    }

    @Test func contrastMathMatchesKnownValues() {
        #expect(abs(ContrastMath.ratio(0x000000, 0xFFFFFF) - 21) < 0.01)
        #expect(abs(ContrastMath.ratio(0xFFFFFF, 0xFFFFFF) - 1) < 0.01)
    }
}

/// The drawn thread: same length at any tangle, straight at 0, knotted at 1.
struct ThreadCurveTests {
    private func length(_ points: [CGPoint]) -> Double {
        // Skips the straight tails.
        let core = points.dropFirst().dropLast()
        return zip(core, core.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    @Test(arguments: [0, 0.3, 0.6, 1.0])
    func lengthNeverChanges(tangle: Double) {
        #expect(abs(length(ThreadCurve(tangle: tangle, length: 1200).points()) - 1200) < 0.5)
    }

    @Test func looseThreadIsStraightAndKnotCrossesItself() {
        let loose = ThreadCurve(tangle: 0, length: 1200).points()
        #expect(loose.allSatisfy { abs($0.y) < 0.001 })
        #expect(ThreadCurve.crossings(loose, width: 13, gap: 4).isEmpty)
        let knot = ThreadCurve(tangle: 1, length: 1200).points()
        #expect(ThreadCurve.crossings(knot, width: 13, gap: 4).count >= 3)
    }
}

struct BreathCurveTests {
    /// The dot starts at the bottom, is at the top when the in-breath ends, and is back down at the end.
    @MainActor
    @Test func dotFollowsTheBreath() {
        let runner = ExerciseRunner(exercise: ExerciseCatalog.exercise(.breathSlowExhale), variant: .standard,
                                    pace: .medium, timeScale: 1, autoAdvance: false,
                                    haptics: NoopHaptics(), voice: NoopVoice(), sound: NoopSound())
        #expect(runner.breath(at: 0) == 0)
        #expect(abs(runner.breath(at: runner.pattern.inhale) - 1) < 0.02)
        #expect(runner.breath(at: runner.pattern.inhale / 2) > 0.3)
        #expect(runner.breath(at: runner.pattern.cycleLength) < 0.02)
    }
}
