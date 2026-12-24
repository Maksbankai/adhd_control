import SwiftUI
import WidgetKit

/// Names in the widget gallery follow the phone's language: the gallery is outside the app.
private func gallery(_ pl: String, _ en: String) -> String {
    Locale.current.language.languageCode?.identifier == "en" ? en : pl
}

/// The pearl, standing still.
private struct WidgetPearl: View {
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(RadialGradient(colors: [.white, Color.steady.pearl1, Color.steady.pearl2, Color.steady.pearl3],
                                             center: UnitPoint(x: 0.36, y: 0.3), startRadius: 0, endRadius: size * 0.75))
                Circle().fill(RadialGradient(colors: [.white.opacity(0.95), .white.opacity(0)],
                                             center: UnitPoint(x: 0.34, y: 0.28), startRadius: 0, endRadius: size * 0.3))
            }
            .frame(width: size, height: size)
            .shadow(color: Color.steady.accentPrimary.opacity(0.5), radius: size * 0.12, y: size * 0.1)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Pearl (small, Lock Screen)

/// One tap to a random mini activity.
struct PearlWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Pearl", provider: SnapshotProvider()) { entry in
            PearlWidgetView(entry: entry)
        }
        .configurationDisplayName(gallery("Perła", "Pearl"))
        .description(gallery("Losowa mini aktywność na teraz.", "A random mini activity for now."))
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct PearlWidgetView: View {
    let entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryCircular {
                PearlLockView()
            } else {
                PearlSmallView(title: entry.snapshot.strings.pearlTitle)
            }
        }
        .containerBackground(for: .widget) { PearlWidgetBackground() }
        .widgetURL(WidgetLinks.random)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.snapshot.strings.pearlTitle)
    }
}

struct PearlWidgetBackground: View {
    var body: some View {
        LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo], startPoint: .top, endPoint: .bottom)
    }
}

struct PearlSmallView: View {
    let title: String

    var body: some View {
        VStack(spacing: Spacing.s) {
            WidgetPearl()
            Text(title)
                .font(.custom("Pally-Bold", size: 15, relativeTo: .headline))
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The Lock Screen draws in one colour: a disc and the light on the pearl are enough.
struct PearlLockView: View {
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            Circle()
                .fill(RadialGradient(colors: [.white, .white.opacity(0.35)], center: UnitPoint(x: 0.36, y: 0.3),
                                     startRadius: 1, endRadius: 34))
                .padding(11)
        }
    }
}

// MARK: - Mini (medium)

/// The first three favourite activities.
struct MiniWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Mini", provider: SnapshotProvider()) { entry in
            MiniWidgetView(entry: entry)
        }
        .configurationDisplayName("Mini")
        .description(gallery("Twoje trzy ulubione aktywności.", "Your three favourite activities."))
        .supportedFamilies([.systemMedium])
    }
}

struct MiniWidgetView: View {
    let entry: SnapshotEntry

    var body: some View {
        Group {
            if entry.snapshot.minis.isEmpty {
                HStack(spacing: Spacing.m) {
                    WidgetPearl().frame(width: 74, height: 74)
                    Text(entry.snapshot.strings.noMini)
                        .font(.custom("Nunito-SemiBold", size: 16, relativeTo: .callout))
                        .foregroundStyle(Color.steady.textPrimary)
                        .minimumScaleFactor(0.7)
                }
                .widgetURL(WidgetLinks.random)
            } else {
                HStack(spacing: Spacing.s) {
                    ForEach(entry.snapshot.minis) { mini in
                        Link(destination: WidgetLinks.mini(mini.id)) { tile(mini) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .containerBackground(for: .widget) { Color.steady.backgroundPrimary }
    }

    private func tile(_ mini: WidgetSnapshot.Mini) -> some View {
        VStack(spacing: Spacing.s) {
            Image("Solar/\(mini.icon)-bold-duotone")
                .resizable()
                .scaledToFit()
                .frame(width: 34, height: 34)
            Text(mini.title)
                .font(.custom("Nunito-Bold", size: 14, relativeTo: .subheadline))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(Color.steady.textPrimary)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: UIColor(hex: mini.colour)), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mini.title)
        .accessibilityAddTraits(.isLink)
    }
}

// MARK: - Waiting (small)

struct WaitingEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

/// Turns over by itself: "tomorrow" becomes "today", and the time becomes "ready", without the app.
struct WaitingProvider: TimelineProvider {
    private var snapshot: WidgetSnapshot { WidgetSnapshot.load() ?? SnapshotProvider.fallback }

    func placeholder(in context: Context) -> WaitingEntry {
        WaitingEntry(date: Date(), snapshot: SnapshotProvider.fallback)
    }

    func getSnapshot(in context: Context, completion: @escaping (WaitingEntry) -> Void) {
        completion(WaitingEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WaitingEntry>) -> Void) {
        let snapshot = snapshot
        let entries = snapshot.waitingChanges(from: Date()).map { WaitingEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .never))
    }
}

/// Only the time of the next thing, never what it is.
struct WaitingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Waiting", provider: WaitingProvider()) { entry in
            WaitingWidgetView(entry: entry)
        }
        .configurationDisplayName(gallery("Czeka", "Waiting"))
        .description(gallery("Kiedy wraca to, co odłożone. Bez szczegółów.", "When what you put aside comes back. No details."))
        .supportedFamilies([.systemSmall])
    }
}

struct WaitingWidgetView: View {
    let entry: WaitingEntry

    private var strings: WidgetSnapshot.Strings { entry.snapshot.strings }
    private var time: String? { entry.snapshot.waitingText(at: entry.date) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            WidgetPearl().frame(width: 40, height: 40).opacity(time == nil ? 0.55 : 1)
            Spacer(minLength: 0)
            Text(time == nil ? strings.waitingNone : strings.waitingTitle)
                .font(.custom("Nunito-SemiBold", size: 15, relativeTo: .subheadline))
                .foregroundStyle(Color.steady.textSecondary)
            if let time {
                Text(time)
                    .font(.custom("Pally-Bold", size: 20, relativeTo: .title3))
                    .foregroundStyle(Color.steady.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .containerBackground(for: .widget) { Color.steady.backgroundPrimary }
        .widgetURL(WidgetLinks.waiting)
        .accessibilityElement(children: .combine)
    }
}
