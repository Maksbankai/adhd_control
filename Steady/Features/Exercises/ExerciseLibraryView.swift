import SwiftData
import SwiftUI

struct LibraryFilter: Equatable {
    var band: IntensityBand?
    var duration: DurationVariant?
    var kind: ExerciseKind?
    var suits: FitTag?
    var search = ""

    func matches(_ ex: Exercise) -> Bool {
        if let band, !ex.suits(band) { return false }
        if let duration, !ex.durations.contains(duration) { return false }
        if let kind, ex.kind != kind { return false }
        if let suits, !ex.fits.contains(suits) { return false }
        let q = search.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            let hay = (ex.name + " " + ex.purpose).lowercased()
            if !hay.contains(q.lowercased()) { return false }
        }
        return true
    }

    var isActive: Bool { band != nil || duration != nil || kind != nil || suits != nil }
}

struct ExerciseLibraryView: View {
    @Query private var toolkit: [ToolkitItem]
    @State private var filter = LibraryFilter()

    private var favourites: Set<ExerciseID> {
        Set(toolkit.filter { $0.kindRaw == ToolkitItem.favouriteKind }.compactMap(\.exerciseID))
    }

    private var results: [Exercise] {
        ExerciseCatalog.all.filter { filter.matches($0) }
    }

    var body: some View {
        List {
            Section {
                filterRow(L10n.tr("library.filter.intensity"), values: IntensityBand.allCases, selected: filter.band, title: { $0.title },
                          id: { "library.filter.band.\($0.rawValue)" }) { filter.band = $0 }
                filterRow(L10n.tr("library.filter.duration"), values: DurationVariant.allCases, selected: filter.duration, title: { $0.title },
                          id: { "library.filter.duration.\($0.rawValue)" }) { filter.duration = $0 }
                filterRow(L10n.tr("library.filter.type"), values: ExerciseKind.allCases, selected: filter.kind, title: { $0.title },
                          id: { "library.filter.kind.\($0.rawValue)" }) { filter.kind = $0 }
                filterRow(L10n.tr("library.filter.suits"), values: FitTag.allCases, selected: filter.suits,
                          title: { L10n.tr("fit.\($0.rawValue)") },
                          id: { "library.filter.suits.\($0.rawValue)" }) { filter.suits = $0 }
                if filter.isActive {
                    Button(L10n.tr("library.clearFilters")) {
                        filter = LibraryFilter(search: filter.search)
                    }
                    .accessibilityIdentifier("library.filter.clear")
                }
            }

            Section {
                if results.isEmpty {
                    Text(L10n.tr("library.noResults"))
                        .foregroundStyle(Color.textSecondary)
                }
                ForEach(results) { ex in
                    NavigationLink {
                        ExerciseDetailView(exerciseID: ex.id)
                    } label: {
                        ExerciseRow(exercise: ex, isFavourite: favourites.contains(ex.id))
                    }
                    .accessibilityIdentifier("library.row.\(ex.id.rawValue)")
                }
            } header: {
                Text(L10n.plural("library.count", results.count))
            }
        }
        .searchable(text: $filter.search, prompt: L10n.tr("library.search"))
        .navigationTitle(L10n.tr("home.dest.exercises"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func filterRow<T: Hashable>(_ label: String, values: [T], selected: T?,
                                        title: @escaping (T) -> String,
                                        id: @escaping (T) -> String,
                                        set: @escaping (T?) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.textSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s) {
                    ForEach(values, id: \.self) { value in
                        ChipButton(title: title(value), isSelected: selected == value, identifier: id(value)) {
                            set(selected == value ? nil : value)
                        }
                    }
                }
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    let isFavourite: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(exercise.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                if isFavourite {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Color.accentWarm)
                        .accessibilityLabel(L10n.tr("library.favourite"))
                }
            }
            Text(exercise.purpose)
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            HStack(spacing: Spacing.s) {
                Text(L10n.f("library.about", durationText(exercise.typicalSeconds)))
                Text(L10n.f("library.evidence", exercise.evidence.letter, exercise.evidence.title))
            }
            .font(.caption)
            .foregroundStyle(Color.textSecondary)
        }
        .padding(.vertical, 4)
    }
}

func durationText(_ seconds: Int) -> String {
    if seconds < 60 { return L10n.f("unit.seconds", "\(seconds)") }
    let minutes = Double(seconds) / 60
    if minutes == minutes.rounded() { return L10n.f("unit.minutes", "\(Int(minutes))") }
    let formatted = minutes.formatted(.number.precision(.fractionLength(1)).locale(AppLanguage.current.locale))
    return L10n.f("unit.minutes", formatted)
}
