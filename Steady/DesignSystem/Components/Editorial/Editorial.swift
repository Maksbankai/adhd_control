import SwiftUI

// Steady 3 editorial building blocks (spec §3): typography does the structure, thin lines instead of stacked
// cards. Used by Zestaw, Dziennik, Przegląd, Ustawienia and Mój plan.

/// Small kicker above a big Pally title. Put it at the top of the screen's scroll content.
struct ScreenHeader: View {
    let title: String
    var kicker: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let kicker {
                Text(kicker)
                    .textRole(.caption)
                    .foregroundStyle(Color.steady.textSecondary)
            }
            Text(title)
                .textRole(.display)
                .foregroundStyle(Color.steady.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.m)
        .accessibilityElement(children: .combine)
    }
}

/// Section label inside an editorial list (e.g. "Oddech", "Ulubione").
struct EditorialSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(TextRole.pally(.bold, 15, .subheadline))
            .foregroundStyle(Color.steady.accentStrong)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.xs)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Thin separator between editorial rows: 1 pt ink at 12 %.
struct EditorialDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.steady.textPrimary.opacity(0.12))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// What sits in the left column of an editorial row.
enum EditorialLeading {
    case none
    /// "01", "02"… in accentInk.
    case number(Int)
    /// Big day number with a small weekday/month under it (journal).
    case date(day: String, caption: String)
    /// Solar icon base name, drawn Bold Duotone in accentInk.
    case icon(String)
}

/// One editorial row: leading column, Pally title, optional Nunito subtitle, trailing metadata and accessory.
/// Wrap in a Button or NavigationLink yourself, or pass `action`.
struct EditorialRow<Trailing: View>: View {
    var leading: EditorialLeading = .none
    let title: String
    var subtitle: String?
    var meta: String?
    var showsChevron = false
    @ViewBuilder var trailing: () -> Trailing

    @Environment(\.dynamicTypeSize) private var typeSize

    /// At the largest sizes a second column would break words in the first one.
    private var stacked: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            leadingView
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .textRole(.listItem)
                    .foregroundStyle(Color.steady.textPrimary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(TextRole.nunito(.regular, 15, .subheadline))
                        .foregroundStyle(Color.steady.textSecondary)
                        .lineLimit(stacked ? nil : 3)
                }
                if stacked, let meta {
                    Text(meta)
                        .textRole(.caption)
                        .foregroundStyle(Color.steady.textSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Spacing.s)
            if !stacked, let meta {
                Text(meta)
                    .textRole(.caption)
                    .foregroundStyle(Color.steady.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            trailing()
            if showsChevron {
                Image.solar("alt-arrow-right-linear")
                    .resizable()
                    .frame(width: 16, height: 16)
                    .foregroundStyle(Color.steady.textSecondary)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, minHeight: HitTarget.minimum, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var leadingView: some View {
        switch leading {
        case .none:
            EmptyView()
        case .number(let n):
            Text(String(format: "%02d", n))
                .font(TextRole.pally(.bold, 15, .subheadline))
                .foregroundStyle(Color.steady.accentStrong)
                .monospacedDigit()
                .frame(minWidth: 24, alignment: .leading)
                .accessibilityHidden(true)
        case .date(let day, let caption):
            VStack(alignment: .leading, spacing: 0) {
                Text(day)
                    .font(TextRole.pally(.bold, 24, .title2))
                    .foregroundStyle(Color.steady.textPrimary)
                    .monospacedDigit()
                Text(caption)
                    .textRole(.caption)
                    .foregroundStyle(Color.steady.textSecondary)
            }
            .frame(minWidth: 40, alignment: .leading)
        case .icon(let name):
            Image.solar("\(name)-bold-duotone")
                .resizable()
                .frame(width: 22, height: 22)
                .foregroundStyle(Color.steady.accentStrong)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                .accessibilityHidden(true)
        }
    }
}

extension EditorialRow where Trailing == EmptyView {
    init(leading: EditorialLeading = .none, title: String, subtitle: String? = nil, meta: String? = nil,
         showsChevron: Bool = false) {
        self.init(leading: leading, title: title, subtitle: subtitle, meta: meta, showsChevron: showsChevron) {
            EmptyView()
        }
    }
}

/// `bg2` track with a white thumb that slides between options (spec §3 SegmentedPill).
struct SegmentedPill<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    var identifier: String?

    @Namespace private var thumb
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    withAnimation((reduceMotion || sensoryMode) ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
                        selection = option.value
                    }
                } label: {
                    Text(option.title)
                        .font(TextRole.nunito(selected ? .bold : .medium, 15, .subheadline))
                        .foregroundStyle(selected ? Color.steady.textPrimary : Color.steady.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(Color.steady.surfacePrimary)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                    .matchedGeometryEffect(id: "thumb", in: thumb)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.steady.backgroundSecondary, in: Capsule())
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier ?? "")
    }
}

extension View {
    /// Editorial screen chrome: cream background, the big title lives in the content (ScreenHeader), so the
    /// navigation bar shows only the back button and the SOS pill. `title` is still set for the back button
    /// and VoiceOver.
    func editorialScreen(title: String) -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Color.steady.backgroundPrimary.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            }
            .contentMargins(.bottom, Spacing.xl, for: .scrollContent)
    }
}
