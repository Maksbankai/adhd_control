import SwiftUI

enum MiniBoardSpace {
    /// Coordinates of the whole drawing, for things that move while they are dragged.
    static let name = "mini.board"
}

/// A drawing with a size of its own, scaled into the room the phone leaves for it. Fingers inside it are
/// measured in the points of the drawing, whatever the scale.
struct MiniBoard<Content: View>: View {
    let size: CGSize
    /// Room the buttons below need beyond the usual two.
    var reserve: CGFloat = 0
    @ViewBuilder var content: () -> Content

    @Environment(\.miniObjectHeight) private var height

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / size.width, geo.size.height / size.height)
            ZStack(alignment: .topLeading) { content() }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .coordinateSpace(.named(MiniBoardSpace.name))
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(height: min(size.height * 1.1, max(180, height - reserve)))
    }
}

/// Ready answers and a place for one's own words. Words about death or hurting oneself lead to people first.
struct ChipsOrOwn: View {
    let options: [String]
    let placeholder: String
    /// Beginning of the identifiers, e.g. "mini.half".
    let identifier: String
    var limit = 40
    let onPick: (String) -> Void

    @Environment(AppEnvironment.self) private var env
    @State private var own = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: Spacing.s) {
            ChipLayout {
                ForEach(Array(options.enumerated()), id: \.offset) { index, words in
                    Button(words) { pick(words) }
                        .buttonStyle(ChipStyle())
                        .accessibilityIdentifier("\(identifier).option.\(index)")
                }
            }
            MiniPaper(placeholder: placeholder, text: $own, lines: 1...2, identifier: "\(identifier).own", focused: $focused)
            if !own.trimmed.isEmpty {
                Button(L10n.tr("common.next")) {
                    if WordGuard.check(own) == .danger {
                        hideKeyboard()
                        env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                    } else {
                        pick(String(own.trimmed.prefix(limit)))
                    }
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("\(identifier).next")
            }
        }
    }

    private func pick(_ words: String) {
        focused = false
        own = ""
        env.haptics.play(.tap)
        onPick(words)
    }
}
