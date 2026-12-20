import Foundation
import SwiftData
import WidgetKit

/// Builds the widget snapshot from the store and hands it to the widget extension.
@MainActor
enum WidgetSnapshotWriter {
    static func makeSnapshot(context: ModelContext, language: AppLanguage = .current) -> WidgetSnapshot {
        let items = (try? context.fetch(FetchDescriptor<ToolkitItem>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? []
        let shortcuts = items
            .filter { $0.kindRaw == ToolkitItem.favouriteKind }
            .compactMap(\.exerciseID)
            .prefix(WidgetShared.maxShortcuts)
            .map { id -> WidgetSnapshot.Shortcut in
                let exercise = ExerciseCatalog.exercise(id)
                return WidgetSnapshot.Shortcut(id: id.rawValue, title: exercise.name(language),
                                               symbol: HomeView.symbol(for: exercise.kind))
            }
        let strings = WidgetSnapshot.Strings(
            calmTitle: L10n.tr("home.emergency.label", language),
            calmSubtitle: L10n.tr("widget.calm.subtitle", language),
            toolkitTitle: L10n.tr("home.toolkit.title", language),
            openToolkit: L10n.tr("widget.toolkit.open", language),
            noFavourites: L10n.tr("widget.toolkit.empty", language))
        return WidgetSnapshot(languageCode: language.rawValue, strings: strings, shortcuts: Array(shortcuts))
    }

    /// Writes the snapshot if it changed and asks WidgetKit to refresh.
    static func write(context: ModelContext) {
        let snapshot = makeSnapshot(context: context)
        guard snapshot != WidgetSnapshot.load() else { return }
        do {
            try snapshot.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            // The widget keeps showing its last or fallback content; nothing else depends on this.
        }
    }
}
