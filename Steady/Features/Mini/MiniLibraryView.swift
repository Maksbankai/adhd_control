import SwiftData
import SwiftUI

/// Zestaw, Mini: what waits for the person, their favourites, and every activity by moment.
struct MiniLibraryView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Query private var states: [MiniState]
    @Query(sort: \ReturnItem.dueAt) private var waiting: [ReturnItem]
    /// The row under a dragged favourite.
    @State private var dropTarget: MiniGameID?

    private var favourites: [MiniGameID] { MiniStore.favourites(in: states) }
    private var items: [ReturnItem] { waiting.filter { $0.gameID != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !items.isEmpty { waitingSection }
            favouritesSection
            ForEach(MiniMoment.allCases, id: \.self) { moment in
                let games = MiniCatalog.all.filter { $0.moment == moment }
                if !games.isEmpty {
                    EditorialSectionTitle(title: moment.title)
                    ForEach(games) { game in
                        EditorialDivider()
                        row(game, identifier: "mini.row.\(game.id.rawValue)")
                    }
                    EditorialDivider()
                }
            }
        }
    }

    // MARK: Waiting

    private var waitingSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("mini.waiting.title"))
            ForEach(items) { item in
                if let game = item.gameID.map(MiniCatalog.game) {
                    EditorialDivider()
                    Button { env.openMini(.item(item.id)) } label: {
                        EditorialRow(leading: .icon(game.icon), title: game.name,
                                     subtitle: L10n.f("mini.waiting.saved", MiniTime.when(item.createdAt)),
                                     meta: item.isDue() ? L10n.tr("mini.waiting.ready") : MiniTime.when(item.dueAt),
                                     showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("mini.waiting.item")
                    .contextMenu {
                        Button(L10n.tr("common.delete"), role: .destructive) { drop(item) }
                    }
                    .accessibilityAction(named: Text(L10n.tr("common.delete"))) { drop(item) }
                    if item.isStale() { stale(item) }
                }
            }
            EditorialDivider()
        }
    }

    /// Two weeks untouched: asks once more, and never throws anything away on its own.
    private func stale(_ item: ReturnItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L10n.tr("mini.waiting.stale"))
                .textRole(.secondary)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Spacing.s) {
                Button(L10n.tr("mini.waiting.throw")) { drop(item) }
                    .accessibilityIdentifier("mini.waiting.throw")
                Button(L10n.tr("mini.waiting.keep")) {
                    item.keptAt = Date()
                    try? context.save()
                }
                .accessibilityIdentifier("mini.waiting.keep")
            }
            .buttonStyle(TertiaryButtonStyle())
            .padding(.leading, -Spacing.sm)
        }
        .padding(.bottom, Spacing.s)
    }

    private func drop(_ item: ReturnItem) {
        MiniStore.remove(item, context)
        env.reminders.sync(context)
    }

    // MARK: Favourites

    private var favouritesSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialSectionTitle(title: L10n.tr("toolkit.favourites"))
            if favourites.isEmpty {
                Text(L10n.tr("mini.favourites.empty"))
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Spacing.s)
            } else {
                ForEach(favourites, id: \.self) { id in
                    EditorialDivider()
                    row(MiniCatalog.game(id), identifier: "mini.favourite.\(id.rawValue)")
                        .background(dropTarget == id ? Color.steady.accentSoft : .clear)
                        .draggable(id.rawValue)
                        .dropDestination(for: String.self) { dropped, _ in
                            guard let moved = dropped.first.flatMap(MiniGameID.init(rawValue:)) else { return false }
                            place(moved, at: id)
                            return true
                        } isTargeted: { over in
                            if over { dropTarget = id } else if dropTarget == id { dropTarget = nil }
                        }
                        .accessibilityActions {
                            if id != favourites.first {
                                Button(L10n.tr("mini.favourites.up")) { move(id, by: -1) }
                            }
                            if id != favourites.last {
                                Button(L10n.tr("mini.favourites.down")) { move(id, by: 1) }
                            }
                        }
                }
                EditorialDivider()
                if favourites.count > 1 {
                    Text(L10n.tr("mini.favourites.hint"))
                        .textRole(.metadata)
                        .foregroundStyle(Color.steady.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, Spacing.s)
                }
            }
        }
    }

    private func place(_ moved: MiniGameID, at target: MiniGameID) {
        MiniStore.reorderFavourites(MiniStore.moved(moved, to: target, in: favourites), context)
    }

    private func move(_ id: MiniGameID, by step: Int) {
        guard let index = favourites.firstIndex(of: id), favourites.indices.contains(index + step) else { return }
        place(id, at: favourites[index + step])
    }

    // MARK: Row

    /// The situation comes first in importance: people look for how they feel, not for a name.
    private func row(_ game: MiniGame, identifier: String) -> some View {
        Button { env.openMini(.game(game.id)) } label: {
            EditorialRow(leading: .icon(game.icon), title: game.name, subtitle: game.situation,
                         meta: game.duration, showsChevron: true)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
