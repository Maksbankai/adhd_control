import SwiftUI

/// Label content for a NavigationLink or list row: icon tile, title, optional secondary line.
struct NavigationRow: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String
    var showsChevron: Bool = false

    init(title: String, subtitle: String? = nil, systemImage: String, showsChevron: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.showsChevron = showsChevron
    }

    var body: some View {
        HStack(spacing: Spacing.sm) {
            IconTile(systemImage: systemImage)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title)
                    .textRole(.body)
                    .foregroundStyle(Color.steady.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .textRole(.secondary)
                        .foregroundStyle(Color.steady.textSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.steady.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Section title in sentence case, exposed to VoiceOver as a header.
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .textRole(.sectionTitle)
            .foregroundStyle(Color.steady.textPrimary)
            .textCase(nil)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Compact danger capsule for the navigation bar; icon only when text is too large.
struct DangerToolbarItem: View {
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // Small "SOS" pill: always there, never shouting over the screen's content.
            // VoiceOver still reads the full "I'm in danger" label below.
            HStack(spacing: 5) {
                Image.solar("danger-circle-bold")
                    .resizable()
                    .frame(width: 16, height: 16)
                Text(L10n.tr("danger.short"))
            }
            .font(TextRole.nunito(.bold, 14, .footnote))
            .lineLimit(1)
            .foregroundStyle(Color.steady.dangerOnSurface)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(Color.steady.surfacePrimary, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.steady.dangerOnSurface, lineWidth: 1.5) }
            .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(L10n.tr("danger.button"))
        .accessibilityHint(L10n.tr("danger.button.hint"))
        .accessibilityIdentifier(identifier)
    }
}

extension View {
    /// Adds the persistent SOS pill to the trailing navigation bar.
    func dangerAccess(identifier: String, action: @escaping () -> Void) -> some View {
        toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                DangerToolbarItem(identifier: identifier, action: action)
            }
        }
    }
}
