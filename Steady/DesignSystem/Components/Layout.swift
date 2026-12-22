import SwiftUI

/// A calm reading screen: big title, scrolling content, room for the floating bar.
struct Screen<Content: View>: View {
    let title: String
    var ground: Color = .lab.paper
    /// Root screens have no navigation bar.
    var isRoot = false
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                TitleText(title).accessibilityIdentifier("screen.title")
                content
            }
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Space.margin)
            .padding(.top, isRoot ? Space.xl : Space.s)
            .padding(.bottom, Space.xl)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Content fades out behind the floating bar instead of showing around it.
            Color.clear
                .frame(height: Space.bottomBar)
                .background {
                    LinearGradient(stops: [.init(color: ground.opacity(0), location: 0),
                                           .init(color: ground.opacity(0.96), location: 0.4),
                                           .init(color: ground, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea(edges: .bottom)
                }
                .allowsHitTesting(false)
        }
        .statusBarShade(isRoot ? ground : nil)
        .background(ground.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The large title is part of the content; the bar keeps only the back button.
            ToolbarItem(placement: .principal) { Text(verbatim: "").accessibilityHidden(true) }
        }
        .toolbar(isRoot ? .hidden : .visible, for: .navigationBar)
    }
}

/// Large heading. Long Polish words may break at a hyphen when the text is very large;
/// VoiceOver and tests get the plain words.
struct TitleText: View {
    let title: String
    var role: TextRole = .title
    var color: Color = .lab.ink

    init(_ title: String, role: TextRole = .title, color: Color = .lab.ink) {
        self.title = title
        self.role = role
        self.color = color
    }

    var body: some View {
        Text(title.softHyphenated)
            .type(role, color)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isHeader)
    }
}

extension String {
    /// The long words our titles use, with invisible break points.
    var softHyphenated: String {
        [("bezpieczeń", "bezpie\u{AD}czeń"), ("bezpieczniejsz", "bezpiecz\u{AD}niejsz"), ("ostrzegawcz", "ostrze\u{AD}gawcz")]
            .reduce(self) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
    }
}

extension View {
    /// Keeps scrolled content from showing behind the clock on screens without a navigation bar.
    @ViewBuilder func statusBarShade(_ ground: Color?) -> some View {
        if let ground {
            safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 0).background(ground.opacity(0.96), ignoresSafeAreaEdges: .top)
            }
        } else {
            self
        }
    }
}

/// White group of rows with hairlines between them.
struct Panel<Content: View>: View {
    var title: String?
    var note: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, note: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.note = note
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let title {
                Text(title)
                    .type(.heading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(rows) { row in
                        row
                        if row.id != rows.last?.id {
                            Rectangle().fill(Color.lab.line).frame(height: 1).padding(.leading, Space.l)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.lab.card, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
            if let note { Note(note) }
        }
    }
}

struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(.small, .lab.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One line inside a `Panel`: optional picture, title, a quiet second line, something at the end.
struct Row<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String?
    var chevron = false
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, chevron: Bool = false,
         @ViewBuilder leading: () -> Leading = { EmptyView() },
         @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.subtitle = subtitle
        self.chevron = chevron
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: Space.m) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(title).type(.row)
                if let subtitle, !subtitle.isEmpty { Text(subtitle).type(.small, .lab.inkSoft) }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
            if chevron { SolarIcon("alt-arrow-right-linear", size: 18).foregroundStyle(Color.lab.inkSoft) }
        }
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.m)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Knot on a field-coloured tile: how strong a feeling an exercise is for.
struct KnotTile: View {
    let level: Double
    var size: CGFloat = 52

    var body: some View {
        ThreadGlyph(tangle: level, ground: .feeling(level), width: 3.5)
            .frame(width: size, height: size)
            .background(Color.feeling(level))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous))
    }
}

/// Left-to-right wrapping row for chips.
struct Flow: Layout {
    var spacing: CGFloat = Space.s

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0,
                      height: rows.last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews) {
            var x = bounds.minX
            for item in row.items {
                subviews[item.index].place(at: CGPoint(x: x, y: bounds.minY + row.y),
                                           proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
        }
    }

    private struct Line {
        var items: [(index: Int, size: CGSize)] = []
        var y: CGFloat = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, _ subviews: Subviews) -> [Line] {
        var lines: [Line] = [Line()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            var line = lines[lines.count - 1]
            if !line.items.isEmpty, line.width + spacing + size.width > width {
                lines.append(Line(y: line.y + line.height + spacing))
                line = lines[lines.count - 1]
            }
            line.width += (line.items.isEmpty ? 0 : spacing) + size.width
            line.height = max(line.height, size.height)
            line.items.append((index, size))
            lines[lines.count - 1] = line
        }
        return lines
    }
}

extension View {
    /// Filled text field, at least 52 pt high.
    func labField(_ fill: Color = .lab.card) -> some View {
        self
            .type(.body)
            .padding(.horizontal, Space.l)
            .padding(.vertical, Space.m)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: Corner.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Corner.small, style: .continuous)
                    .strokeBorder(Color.lab.outline.opacity(0.7), lineWidth: 1)
            }
    }
}
