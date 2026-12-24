import SwiftUI
import WidgetKit

// MARK: - Timeline

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

/// Reads the snapshot the app wrote. The app reloads timelines when it changes, so one
/// entry with `.never` is enough; missing data falls back to neutral built-in text.
struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: Self.fallback)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: Date(), snapshot: WidgetSnapshot.load() ?? Self.fallback))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let entry = SnapshotEntry(date: Date(), snapshot: WidgetSnapshot.load() ?? Self.fallback)
        completion(Timeline(entries: [entry], policy: .never))
    }

    static var fallback: WidgetSnapshot {
        let code = Locale.current.language.languageCode?.identifier == "en" ? "en" : "pl"
        return WidgetSnapshot.fallback(languageCode: code)
    }
}

enum WidgetLinks {
    static let emergency = URL(string: "\(AppLink.scheme)://emergency")!
    static let toolkit = URL(string: "\(AppLink.scheme)://toolkit")!
    static let random = URL(string: "\(AppLink.scheme)://mini/random")!
    static let waiting = URL(string: "\(AppLink.scheme)://waiting")!
    static func mini(_ id: String) -> URL {
        URL(string: "\(AppLink.scheme)://mini/\(id)") ?? random
    }
    static func exercise(_ id: String) -> URL {
        URL(string: "\(AppLink.scheme)://exercise/\(id)") ?? toolkit
    }
}

// MARK: - Quick Calm (small)

struct QuickCalmWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuickCalm", provider: SnapshotProvider()) { entry in
            QuickCalmView(entry: entry)
        }
        .configurationDisplayName("Quick Calm")
        .description("Steady")
        .supportedFamilies([.systemSmall])
    }
}

struct QuickCalmView: View {
    let entry: SnapshotEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Steady")
                .font(.custom("Pally-Bold", size: 13, relativeTo: .caption))
                .foregroundStyle(Color.steady.onAccentFill.opacity(0.85))
            Spacer(minLength: 0)
            Text(entry.snapshot.strings.calmTitle)
                .font(.custom("Pally-Bold", size: 17, relativeTo: .headline))
                .foregroundStyle(Color.steady.onAccentFill)
                .fixedSize(horizontal: false, vertical: true)
            Text(entry.snapshot.strings.calmSubtitle)
                .font(.caption)
                .foregroundStyle(Color.steady.onAccentFill.opacity(0.9))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.steady.accentFill }
        .widgetURL(WidgetLinks.emergency)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - My Toolkit (medium)

struct MyToolkitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MyToolkit", provider: SnapshotProvider()) { entry in
            MyToolkitView(entry: entry)
        }
        .configurationDisplayName("My Toolkit")
        .description("Steady")
        .supportedFamilies([.systemMedium])
    }
}

struct MyToolkitView: View {
    let entry: SnapshotEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text(entry.snapshot.strings.toolkitTitle)
                    .font(.headline)
                    .foregroundStyle(Color.steady.textPrimary)
                Spacer(minLength: Spacing.s)
                Link(destination: WidgetLinks.emergency) {
                    Image(systemName: "wind")
                        .font(.headline)
                        .foregroundStyle(Color.steady.accentStrong)
                        .accessibilityLabel(entry.snapshot.strings.calmTitle)
                }
            }
            if entry.snapshot.shortcuts.isEmpty {
                Text(entry.snapshot.strings.noFavourites)
                    .font(.subheadline)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(entry.snapshot.shortcuts) { shortcut in
                    Link(destination: WidgetLinks.exercise(shortcut.id)) {
                        Label(shortcut.title, systemImage: shortcut.symbol)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Color.steady.textPrimary)
                            .lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
            Link(destination: WidgetLinks.toolkit) {
                Text(entry.snapshot.strings.openToolkit)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.steady.accentStrong)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { Color.steady.backgroundPrimary }
        .widgetURL(WidgetLinks.toolkit)
    }
}
