import SwiftUI

/// Large primary action: filled, at least 60 pt tall, multiline centred label.
struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = Color.steady.accentFill
    var textColor: Color = Color.steady.onAccentFill

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textRole(.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(textColor)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: HitTarget.emergencyPrimary)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .background(tint, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .scaleEffect(configuration.isPressed ? Motion.pressedScale : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// Secondary action: surface fill, strong border, accent label, at least 52 pt tall.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textRole(.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.steady.accentStrong)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(Color.steady.borderStrong, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .scaleEffect(configuration.isPressed ? Motion.pressedScale : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// Text-only action in the accent colour, at least 44 pt tall.
struct TertiaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textRole(.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.steady.accentStrong)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.sm)
            .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// Small capsule control used in the stage top bar.
struct ChromeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.steady.textPrimary)
            .padding(.horizontal, Spacing.sm)
            .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
            .background(Color.steady.surfacePrimary, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.steady.border, lineWidth: 1) }
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// Visual variant of the danger button.
enum DangerButtonStyleKind {
    case filled
    case outline
}

/// "I'm in danger": icon plus text. Danger red is reserved for this and other danger actions.
struct InDangerButton: View {
    let identifier: String
    var compact = false
    var style: DangerButtonStyleKind = .filled
    let action: () -> Void

    init(identifier: String,
         compact: Bool = false,
         style: DangerButtonStyleKind = .filled,
         action: @escaping () -> Void) {
        self.identifier = identifier
        self.compact = compact
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Label(L10n.tr("danger.button"), systemImage: "exclamationmark.triangle.fill")
                .font(compact ? Font.subheadline.weight(.bold) : Font.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(style == .filled ? Color.steady.onDanger : Color.steady.dangerOnSurface)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.s)
                .frame(minHeight: compact ? HitTarget.minimum : 52)
                .frame(maxWidth: compact ? nil : .infinity)
                .background(style == .filled ? Color.steady.danger : Color.steady.surfacePrimary, in: Capsule())
                .overlay {
                    if style == .outline {
                        Capsule().strokeBorder(Color.steady.dangerOnSurface, lineWidth: 1.5)
                    }
                }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(L10n.tr("danger.button"))
        .accessibilityHint(L10n.tr("danger.button.hint"))
        .accessibilityIdentifier(identifier)
    }
}

/// Plain press feedback (scale and opacity) with no other styling.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .scaleEffect(configuration.isPressed ? Motion.pressedScale : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// Steady 3 pill (spec §3 PrimaryPill / GhostPill / DangerPill): full width, 56 pt (64 at AX sizes).
/// The primary pill is a quiet "sticker": a 3 pt darker bottom edge that shrinks to 1 pt when pressed.
struct PillButtonStyle: ButtonStyle {
    enum Kind { case primary, ghost, danger }
    var kind: Kind = .primary

    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let edge: CGFloat = kind == .ghost ? 0 : (pressed ? 1 : 3)
        configuration.label
            .textRole(.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: typeSize.isAccessibilitySize ? 64 : HitTarget.primary)
            .background {
                ZStack {
                    if kind != .ghost {
                        Capsule().fill(edgeColor).offset(y: edge)
                    }
                    Capsule().fill(fill)
                    if kind == .ghost {
                        Capsule().strokeBorder(Color.steady.textPrimary.opacity(0.12), lineWidth: 1)
                    }
                }
            }
            .offset(y: kind == .ghost ? 0 : (pressed ? 2 : 0))
            .padding(.bottom, kind == .ghost ? 0 : 3)
            .calmAnimation(Motion.quick, value: pressed)
    }

    private var fill: Color {
        switch kind {
        case .primary: return Color.steady.accentFill
        case .ghost: return Color.steady.surfacePrimary
        case .danger: return Color.steady.danger
        }
    }

    private var edgeColor: Color {
        kind == .danger ? Color.steady.danger.opacity(0.7) : Color.steady.accentEdge
    }

    private var foreground: Color {
        switch kind {
        case .primary: return Color.steady.onAccentFill
        case .ghost: return Color.steady.textPrimary
        case .danger: return Color.steady.onDanger
        }
    }
}
