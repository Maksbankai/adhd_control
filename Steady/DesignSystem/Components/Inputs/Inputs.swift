import SwiftUI

/// Selectable capsule chip; selection shows a checkmark as well as colour.
struct ChipButton: View {
    let title: String
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.footnote.weight(.bold))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .textRole(.body)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(isSelected ? Color.steady.accentStrong : Color.steady.textPrimary)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .frame(minHeight: HitTarget.minimum)
            .background(isSelected ? Color.steady.accentSoft : Color.steady.backgroundSecondary, in: Capsule())
            .overlay {
                if isSelected {
                    Capsule().strokeBorder(Color.steady.accentStrong, lineWidth: 1)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 0-10 buttons in rows instead of a slider: easier for motor control, VoiceOver and UI tests.
struct IntensityPicker: View {
    @Binding var selection: Int?
    var idPrefix = "intensity"
    var previous: Int? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    init(selection: Binding<Int?>, idPrefix: String = "intensity", previous: Int? = nil) {
        self._selection = selection
        self.idPrefix = idPrefix
        self.previous = previous
    }

    private var perRow: Int { typeSize.isAccessibilitySize ? 3 : 4 }

    private var rows: [[Int]] {
        let n = perRow
        return stride(from: 0, to: 11, by: n).map { start in
            Array(start..<min(start + n, 11))
        }
    }

    var body: some View {
        VStack(spacing: Spacing.s) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: Spacing.s) {
                    ForEach(row, id: \.self) { value in
                        cell(value)
                    }
                    ForEach(0..<(perRow - row.count), id: \.self) { _ in
                        Color.clear
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .accessibilityHidden(true)
                    }
                }
            }
            HStack(alignment: .top) {
                Text(L10n.tr("intensity.scaleLow"))
                Spacer(minLength: Spacing.s)
                Text(L10n.tr("intensity.scaleHigh"))
                    .multilineTextAlignment(.trailing)
            }
            .textRole(.metadata)
            .foregroundStyle(Color.steady.textSecondary)
        }
    }

    private func cell(_ value: Int) -> some View {
        let isSelected = selection == value
        let isPrevious = previous == value
        return Button {
            selection = value
        } label: {
            Text("\(value)")
                .textRole(.number)
                .foregroundStyle(isSelected ? Color.steady.onAccentStrong : Color.steady.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(isSelected ? Color.steady.accentStrong : Color.steady.surfacePrimary,
                            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                        .strokeBorder(isPrevious ? Color.steady.accentWarmText : Color.steady.borderStrong,
                                      lineWidth: isPrevious ? 2 : 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(L10n.f("intensity.valueLabel", "\(value)"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("\(idPrefix).\(value)")
    }
}

/// Wrapping flow of chips without a lazy container (all items exist for UI tests).
struct FlowRows<Item: Hashable, ItemView: View>: View {
    let items: [Item]
    var perRow = 3
    @ViewBuilder let itemView: (Item) -> ItemView

    private var rows: [[Item]] {
        stride(from: 0, to: items.count, by: max(1, perRow)).map { start in
            Array(items[start..<min(start + max(1, perRow), items.count)])
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: Spacing.s) {
                    ForEach(row, id: \.self) { item in
                        itemView(item)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }
}

/// Text field look: surface fill, strong border, 44 pt minimum height.
struct SteadyTextFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .foregroundStyle(Color.steady.textPrimary)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.s)
            .frame(minHeight: HitTarget.minimum)
            .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(Color.steady.borderStrong, lineWidth: 1)
            }
    }
}

extension View {
    /// Applies the Steady field style to a TextField or TextEditor.
    func steadyField() -> some View {
        modifier(SteadyTextFieldStyle())
    }
}
