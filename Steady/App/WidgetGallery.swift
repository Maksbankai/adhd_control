import SwiftData
import SwiftUI

/// Every widget at its real size, drawn from the same snapshot the widget extension would get.
/// Only for screenshots (launch argument -widgetGallery); the app never leads here.
struct WidgetGallery: View {
    @Environment(\.modelContext) private var context
    private let small = CGSize(width: 170, height: 170)
    private let medium = CGSize(width: 364, height: 170)

    var body: some View {
        let filled = WidgetSnapshotWriter.makeSnapshot(context: context)
        let empty = WidgetSnapshot.fallback(languageCode: filled.languageCode)
        ScrollView {
            VStack(spacing: Spacing.m) {
                HStack(spacing: Spacing.m) {
                    tile(small, honey: true) { PearlSmallView(title: filled.strings.pearlTitle) }
                    tile(small) { WaitingWidgetView(entry: WaitingEntry(date: Date(), snapshot: filled)) }
                }
                tile(medium) { MiniWidgetView(entry: SnapshotEntry(date: Date(), snapshot: filled)) }
                HStack(spacing: Spacing.m) {
                    tile(small) { WaitingWidgetView(entry: WaitingEntry(date: Date(), snapshot: empty)) }
                    PearlLockView()
                        .frame(width: 76, height: 76)
                        .padding(47)
                        .background(Color(white: 0.25), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                tile(medium) { MiniWidgetView(entry: SnapshotEntry(date: Date(), snapshot: empty)) }
            }
            .padding(Spacing.m)
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.86).ignoresSafeArea())
        .preferredColorScheme(.light)
    }

    private func tile(_ size: CGSize, honey: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        content()
            .padding(16)
            .frame(width: size.width, height: size.height)
            .background {
                if honey { PearlWidgetBackground() } else { Color.steady.backgroundPrimary }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
