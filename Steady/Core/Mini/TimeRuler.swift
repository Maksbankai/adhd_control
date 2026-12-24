import Foundation

/// 24. Ile to potrwa. A ruler made of the person's own guesses: the sense of time is not repaired, only measured.
enum TimeRuler {
    struct Pair: Equatable {
        var expected: Double
        var actual: Double
    }

    /// Fewer than this says nothing about "usually".
    static let enough = 3
    static let longest = 180

    /// What such a guess usually turns into, in minutes. nil: too few guesses, or no real difference.
    static func usual(for minutes: Int, history: [Pair]) -> Int? {
        let ratios = history.filter { $0.expected > 0 && $0.actual > 0 }.map { $0.actual / $0.expected }.sorted()
        guard ratios.count >= enough else { return nil }
        let middle = ratios.count / 2
        let median = ratios.count % 2 == 1 ? ratios[middle] : (ratios[middle - 1] + ratios[middle]) / 2
        let result = rounded(Double(minutes) * median)
        return isClose(Double(minutes), Double(result)) ? nil : result
    }

    /// Two minutes or a tenth either way is the same.
    static func isClose(_ expected: Double, _ actual: Double) -> Bool {
        abs(actual - expected) <= max(2, expected * 0.1)
    }

    /// To five minutes from twenty on: more precision would only pretend.
    private static func rounded(_ minutes: Double) -> Int {
        minutes < 20 ? max(1, Int(minutes.rounded())) : Int((minutes / 5).rounded()) * 5
    }

    /// Follows a finger around the dial: going past the hour adds one, going back takes it away.
    static func turned(_ minutes: Int, toMinuteOnDial minute: Int) -> Int {
        var change = minute - minutes % 60
        if change > 30 { change -= 60 }
        if change < -30 { change += 60 }
        return min(max(minutes + change, 1), longest)
    }

    static func text(_ minutes: Int, lang: AppLanguage? = nil) -> String {
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return L10n.f("mini.time.minutes", "\(rest)", lang: lang) }
        if rest == 0 { return L10n.f("mini.time.hours", "\(hours)", lang: lang) }
        return L10n.f("mini.time.both", "\(hours)", "\(rest)", lang: lang)
    }
}

/// 30. Zgadnij, czy będzie miło. What to say about a guess of pleasure, never whether it was a good guess.
enum JoyOutcome: String, CaseIterable {
    case better, worse, low, same

    /// Below this it was a hard day, whatever the guess was.
    static let little = 4

    init(expected: Int, actual: Int) {
        if actual > expected {
            self = .better
        } else if actual < Self.little {
            self = .low
        } else {
            self = actual < expected ? .worse : .same
        }
    }
}
