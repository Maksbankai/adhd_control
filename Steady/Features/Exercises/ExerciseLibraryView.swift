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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
                    .buttonStyle(TertiaryButtonStyle())
                    .accessibilityIdentifier("library.filter.clear")
                    .listRowBackground(Color.steady.surfacePrimary)
                }
            }

            Section {
                if results.isEmpty {
                    Text(L10n.tr("library.noResults"))
                        .textRole(.body)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.steady.surfacePrimary)
                }
                ForEach(results) { ex in
                    NavigationLink {
                        ExerciseDetailView(exerciseID: ex.id)
                    } label: {
                        ExerciseRow(exercise: ex, isFavourite: favourites.contains(ex.id))
                    }
                    .accessibilityIdentifier("library.row.\(ex.id.rawValue)")
                    .listRowBackground(Color.steady.surfacePrimary)
                }
            } header: {
                Text(L10n.plural("library.count", results.count))
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .textCase(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.steady.backgroundPrimary.ignoresSafeArea())
        .searchable(text: $filter.search, prompt: L10n.tr("library.search"))
        .navigationTitle(L10n.tr("home.dest.exercises"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func filterRow<T: Hashable>(_ label: String, values: [T], selected: T?,
                                        title: @escaping (T) -> String,
                                        id: @escaping (T) -> String,
                                        set: @escaping (T?) -> Void) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label)
                .textRole(.secondary)
                .fontWeight(.semibold)
                .foregroundStyle(Color.steady.textSecondary)
                .textCase(nil)
                .fixedSize(horizontal: false, vertical: true)
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    chips(values: values, selected: selected, title: title, id: id, set: set)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s) {
                        chips(values: values, selected: selected, title: title, id: id, set: set)
                    }
                }
            }
        }
        .listRowBackground(Color.steady.surfacePrimary)
    }

    @ViewBuilder
    private func chips<T: Hashable>(values: [T], selected: T?,
                                    title: @escaping (T) -> String,
                                    id: @escaping (T) -> String,
                                    set: @escaping (T?) -> Void) -> some View {
        ForEach(values, id: \.self) { value in
            ChipButton(title: title(value), isSelected: selected == value, identifier: id(value)) {
                set(selected == value ? nil : value)
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    let isFavourite: Bool

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            IconTile(systemImage: HomeView.symbol(for: exercise.kind))
            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                    Text(exercise.name)
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if isFavourite {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.steady.accentWarmText)
                            .accessibilityLabel(L10n.tr("library.favourite"))
                    }
                }
                Text(exercise.purpose)
                    .textRole(.secondary)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.s) { metadata }
                    VStack(alignment: .leading, spacing: Spacing.xxs) { metadata }
                }
                .textRole(.metadata)
                .foregroundStyle(Color.steady.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.xs)
    }

    @ViewBuilder
    private var metadata: some View {
        Text(L10n.f("library.about", durationText(exercise.typicalSeconds)))
        Text(L10n.f("library.evidence", exercise.evidence.letter, exercise.evidence.title))
    }
}

func durationText(_ seconds: Int) -> String {
    if seconds < 60 { return L10n.f("unit.seconds", "\(seconds)") }
    let minutes = Double(seconds) / 60
    if minutes == minutes.rounded() { return L10n.f("unit.minutes", "\(Int(minutes))") }
    let formatted = minutes.formatted(.number.precision(.fractionLength(1)).locale(AppLanguage.current.locale))
    return L10n.f("unit.minutes", formatted)
}
