import SwiftUI

/// Large, full-width primary action (at least 60 pt tall).
struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = .calmPrimary
    var textColor: Color = .calmPrimaryText

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity, minHeight: 60)
            .padding(.horizontal, Spacing.m)
            .background(tint, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Secondary action: outlined, at least 52 pt tall.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, Spacing.m)
            .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .stroke(Color.divider, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Small rounded control used in the stage top bar.
struct ChromeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.textPrimary)
            .padding(.horizontal, 12)
            .frame(minWidth: 44, minHeight: 44)
            .background(Color.bgSurface, in: Capsule())
            .overlay(Capsule().stroke(Color.divider, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Selectable capsule chip.
struct ChipButton: View {
    let title: String
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.body)
                .foregroundStyle(isSelected ? Color.calmPrimaryText : Color.textPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(isSelected ? Color.calmPrimary : Color.calmSoft, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "I'm in danger": icon plus text, high contrast, the only red in the app.
struct InDangerButton: View {
    let identifier: String
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(L10n.tr("danger.button"), systemImage: "exclamationmark.triangle.fill")
                .font(compact ? Font.subheadline.weight(.bold) : Font.headline)
                .foregroundStyle(Color.dangerText)
                .padding(.horizontal, 14)
                .frame(minHeight: compact ? 44 : 52)
                .frame(maxWidth: compact ? nil : .infinity)
                .background(Color.dangerBg, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.tr("danger.button"))
        .accessibilityHint(L10n.tr("danger.button.hint"))
        .accessibilityIdentifier(identifier)
    }
}

/// Card container.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .background(Color.bgSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// Progress as dots, not percentages.
struct ProgressDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(count, 1), id: \.self) { i in
                Circle()
                    .fill(i <= index ? Color.calmPrimary : Color.divider)
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("progress.step", "\(min(index + 1, count))", "\(count)"))
    }
}

/// 0-10 buttons in rows instead of a slider: easier for motor control, VoiceOver and UI tests.
struct IntensityPicker: View {
    @Binding var selection: Int?
    var idPrefix = "intensity"
    var previous: Int? = nil

    private let rows: [[Int]] = [[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10]]

    var body: some View {
        VStack(spacing: Spacing.s) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: Spacing.s) {
                    ForEach(row, id: \.self) { value in
                        Button {
                            selection = value
                        } label: {
                            Text("\(value)")
                                .font(.title2.weight(.medium).monospacedDigit())
                                .foregroundStyle(selection == value ? Color.calmPrimaryText : Color.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(selection == value ? Color.calmPrimary : Color.bgSurface,
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(previous == value ? Color.accentWarm : Color.divider,
                                                lineWidth: previous == value ? 2 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.f("intensity.valueLabel", "\(value)"))
                        .accessibilityAddTraits(selection == value ? .isSelected : [])
                        .accessibilityIdentifier("\(idPrefix).\(value)")
                    }
                }
            }
            HStack {
                Text(L10n.tr("intensity.scaleLow"))
                Spacer()
                Text(L10n.tr("intensity.scaleHigh"))
            }
            .font(.footnote)
            .foregroundStyle(Color.textSecondary)
        }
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
