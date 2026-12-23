import Foundation

/// "Wolniejszy rytm": catches the tempo the person taps and leads it down by a fifth in a minute and a half.
/// Pure logic; the view supplies the clock.
struct RhythmEngine: Equatable {
    static let tapsNeeded = 7
    static let rampSeconds = 90.0
    /// The wristband study used a beat about 20% slower than the pulse (Azevedo 2017).
    static let slowdown = 0.2
    static let guidedBPM = 104.0

    private(set) var taps: [TimeInterval] = []
    private(set) var startBPM: Double?

    var isLeading: Bool { startBPM != nil }
    var tapsLeft: Int { max(0, Self.tapsNeeded - taps.count) }

    /// A finger tap at `time`. A long gap starts the count again; a bounce is ignored.
    mutating func tap(at time: TimeInterval) {
        guard !isLeading else { return }
        if let last = taps.last {
            let gap = time - last
            if gap < 0.12 { return }
            if gap > 2.5 { taps = [] }
        }
        taps.append(time)
        guard taps.count >= Self.tapsNeeded else { return }
        let gaps = zip(taps.dropFirst(), taps).map { $0 - $1 }.sorted()
        lead(from: 60 / gaps[gaps.count / 2])
    }

    /// Starts leading from a tempo: the caught one, or a fixed one for people who would rather not tap.
    mutating func lead(from bpm: Double) {
        startBPM = min(max(bpm, 60), 170)
    }

    /// Tempo after `elapsed` seconds of leading. Never speeds up.
    func bpm(after elapsed: TimeInterval) -> Double {
        guard let startBPM else { return 0 }
        let p = min(max(elapsed / Self.rampSeconds, 0), 1)
        let eased = p * p * (3 - 2 * p)
        return startBPM * (1 - Self.slowdown * eased)
    }

    func progress(after elapsed: TimeInterval) -> Double {
        isLeading ? min(max(elapsed / Self.rampSeconds, 0), 1) : 0
    }
}
