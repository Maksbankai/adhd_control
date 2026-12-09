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
                filterRow("Intensity", values: IntensityBand.allCases, selected: filter.band, title: { $0.title },
                          id: { "library.filter.band.\($0.rawValue)" }) { filter.band = $0 }
                filterRow("Duration", values: DurationVariant.allCases, selected: filter.duration, title: { $0.title },
                          id: { "library.filter.duration.\($0.rawValue)" }) { filter.duration = $0 }
                filterRow("Type", values: ExerciseKind.allCases, selected: filter.kind, title: { $0.title },
                          id: { "library.filter.kind.\($0.rawValue)" }) { filter.kind = $0 }
                filterRow("Suits", values: FitTag.allCases, selected: filter.suits,
                          title: { $0 == .adhd ? "ADHD-friendly" : "BPD-friendly" },
                          id: { "library.filter.suits.\($0.rawValue)" }) { filter.suits = $0 }
                if filter.isActive {
                    Button("Clear filters") {
                        filter = LibraryFilter(search: filter.search)
                    }
                    .accessibilityIdentifier("library.filter.clear")
                }
            }

            Section("\(results.count) exercises") {
                if results.isEmpty {
                    Text("Nothing matches these filters.")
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
            }
        }
        .searchable(text: $filter.search, prompt: "Search exercises")
        .navigationTitle("Exercises")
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
                        .accessibilityLabel("Favourite")
                }
            }
            Text(exercise.purpose)
                .font(.footnote)
                .foregroundStyle(Color.textSecondary)
            HStack(spacing: Spacing.s) {
                Text("About \(durationText(exercise.typicalSeconds))")
                Text("Evidence: \(exercise.evidence.letter) \(exercise.evidence.title)")
            }
            .font(.caption)
            .foregroundStyle(Color.textSecondary)
        }
        .padding(.vertical, 4)
    }
}

func durationText(_ seconds: Int) -> String {
    if seconds < 60 { return "\(seconds) s" }
    let minutes = Double(seconds) / 60
    if minutes == minutes.rounded() { return "\(Int(minutes)) min" }
    return String(format: "%.1f min", minutes)
}
