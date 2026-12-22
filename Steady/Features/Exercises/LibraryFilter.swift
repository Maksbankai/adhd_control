import Foundation

struct LibraryFilter: Equatable, Hashable {
    var stage: ExerciseStage?
    var band: IntensityBand?
    var duration: DurationVariant?
    var kind: ExerciseKind?
    var suits: FitTag?
    var search = ""

    func matches(_ ex: Exercise) -> Bool {
        if let stage, ex.stage != stage { return false }
        if let band, !ex.suits(band) { return false }
        if let duration, !ex.durations.contains(duration) { return false }
        if let kind, ex.kind != kind { return false }
        if let suits, !ex.fits.contains(suits) { return false }
        let q = search.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty, !(ex.name + " " + ex.purpose).localizedCaseInsensitiveContains(q) { return false }
        return true
    }

    /// Conditions chosen in the filter menu (the stage comes from the tile that opened the list).
    var activeCount: Int {
        [band != nil, duration != nil, kind != nil, suits != nil].filter { $0 }.count
    }
}

extension ExerciseStage {
    /// How tangled the thread usually is when these exercises help.
    var level: Double {
        switch self {
        case .regulate: return 0.9
        case .refocus: return 0.62
        case .understand: return 0.4
        case .choose: return 0.2
        case .later: return 0
        }
    }
}

func durationText(_ seconds: Int) -> String {
    if seconds < 60 { return L10n.f("unit.seconds", "\(seconds)") }
    // Half minutes are precise enough.
    let minutes = (Double(seconds) / 30).rounded() / 2
    if minutes == minutes.rounded() { return L10n.f("unit.minutes", "\(Int(minutes))") }
    let formatted = minutes.formatted(.number.precision(.fractionLength(1)).locale(AppLanguage.current.locale))
    return L10n.f("unit.minutes", formatted)
}

enum Disclaimer {
    static var text: String { text(nil) }
    static func text(_ lang: AppLanguage?) -> String { L10n.tr("disclaimer.text", lang) }
}
