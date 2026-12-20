import SwiftUI

extension View {
    /// Rounded fill with an optional inside border, using continuous corners.
    func steadySurface(_ fill: Color, radius: CGFloat, stroke: Color? = nil, lineWidth: CGFloat = 1) -> some View {
        self
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                if let stroke {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(stroke, lineWidth: lineWidth)
                }
            }
    }
}

/// Rounded square icon tile: soft accent background, strong accent symbol.
struct IconTile: View {
    let systemImage: String
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3.weight(.semibold))
            .foregroundStyle(Color.steady.accentStrong)
            .frame(width: size, height: size)
            .background(Color.steady.accentSoft, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Standard card container: surface fill, hairline border.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.cardPadding)
        .steadySurface(Color.steady.surfacePrimary, radius: Radius.card, stroke: Color.steady.border)
    }
}

/// The Emergency card on Home: strong accent fill, large display title, raised shadow.
struct HeroCard: View {
    let title: String
    let subtitle: String
    let identifier: String
    var actionTitle: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(title)
                    .textRole(.display)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .textRole(.body)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let actionTitle {
                    Label(actionTitle, systemImage: "arrow.right")
                        .labelStyle(TrailingIconLabelStyle())
                        .font(.headline)
                        .padding(.top, Spacing.xs)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Color.steady.onAccentFill)
            .frame(maxWidth: .infinity, minHeight: HitTarget.heroMinHeight, alignment: .bottomLeading)
            .padding(Spacing.cardPaddingLarge)
            .background {
                ZStack(alignment: .topTrailing) {
                    Color.steady.accentFill
                    Circle()
                        .fill(Color.steady.accentPrimary.opacity(0.3))
                        .frame(width: 200, height: 200)
                        .offset(x: 70, y: -70)
                        .accessibilityHidden(true)
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous))
            }
            .elevation(.raised)
            .contentShape(RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier)
    }
}

/// Safety plan entry card on Home: soft accent fill, shield icon, chevron.
struct SafetyPlanCard: View {
    let title: String
    let status: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.m) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.title2)
                    .foregroundStyle(Color.steady.accentStrong)
                    .frame(width: HitTarget.minimum, height: HitTarget.minimum)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(title)
                        .textRole(.cardTitle)
                        .foregroundStyle(Color.steady.textPrimary)
                    Text(status)
                        .textRole(.secondary)
                        .foregroundStyle(Color.steady.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Spacing.s)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.steady.accentStrong)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: HitTarget.primary, alignment: .leading)
            .padding(Spacing.cardPaddingLarge)
            .steadySurface(Color.steady.accentSoft, radius: Radius.cardLarge)
            .contentShape(RoundedRectangle(cornerRadius: Radius.cardLarge, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier)
    }
}

/// Exercise list card: icon tile, title, metadata and an optional favourite star.
struct ExerciseCard: View {
    let title: String
    let metadata: String
    let systemImage: String
    let isFavourite: Bool
    let favouriteLabel: String
    let identifier: String
    let action: () -> Void
    var onToggleFavourite: (() -> Void)?

    init(title: String,
         metadata: String,
         systemImage: String,
         isFavourite: Bool = false,
         favouriteLabel: String = "",
         identifier: String,
         action: @escaping () -> Void,
         onToggleFavourite: (() -> Void)? = nil) {
        self.title = title
        self.metadata = metadata
        self.systemImage = systemImage
        self.isFavourite = isFavourite
        self.favouriteLabel = favouriteLabel
        self.identifier = identifier
        self.action = action
        self.onToggleFavourite = onToggleFavourite
    }

    var body: some View {
        HStack(spacing: Spacing.s) {
            Button(action: action) {
                HStack(spacing: Spacing.sm) {
                    IconTile(systemImage: systemImage)
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(title)
                            .textRole(.cardTitle)
                            .foregroundStyle(Color.steady.textPrimary)
                        Text(metadata)
                            .textRole(.metadata)
                            .foregroundStyle(Color.steady.textSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: HitTarget.primary, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier(identifier)

            if let onToggleFavourite {
                Button(action: onToggleFavourite) {
                    Image(systemName: isFavourite ? "star.fill" : "star")
                        .font(.title3)
                        .foregroundStyle(isFavourite ? Color.steady.accentStrong : Color.steady.textSecondary)
                        .frame(width: HitTarget.minimum, height: HitTarget.minimum)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(favouriteLabel)
                .accessibilityAddTraits(isFavourite ? .isSelected : [])
                .accessibilityIdentifier("\(identifier).favourite")
            }
        }
        .padding(Spacing.cardPadding)
        .steadySurface(Color.steady.surfacePrimary, radius: Radius.card, stroke: Color.steady.border)
    }
}

/// Tile for the 2-column Toolkit grid.
struct ToolkitTile: View {
    let title: String
    let systemImage: String
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                IconTile(systemImage: systemImage)
                Text(title)
                    .textRole(.cardTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .padding(Spacing.cardPadding)
            .steadySurface(Color.steady.surfacePrimary, radius: Radius.card, stroke: Color.steady.border)
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier(identifier)
    }
}

/// Title first, icon after ("Start →").
struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}
