import SwiftUI

/// The one main action of a screen: a full-width ink pill.
struct MainButtonStyle: ButtonStyle {
    var fill: Color = .lab.ink
    var text: Color = .lab.onInk
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isStill) private var isStill

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .type(.button, isEnabled ? text : Color.lab.ink.opacity(0.65))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Space.xl)
            .padding(.vertical, Space.m)
            .frame(maxWidth: .infinity, minHeight: Hit.large)
            .background(isEnabled ? fill : Color.lab.ink.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: Hit.large / 2, style: .continuous))
            .scaleEffect(configuration.isPressed && !isStill ? 0.97 : 1)
            .animation(isStill ? nil : Motion.press, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// Everything next to the main action: a quiet pill in the field's own colour.
struct QuietButtonStyle: ButtonStyle {
    var wide = false
    var text: Color = .lab.ink
    var fill: Color = .veil
    @Environment(\.isStill) private var isStill

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .type(.small, text)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Space.l)
            .padding(.vertical, Space.s)
            .frame(maxWidth: wide ? .infinity : nil, minHeight: 48)
            .background(fill, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .scaleEffect(configuration.isPressed && !isStill ? 0.97 : 1)
            .animation(isStill ? nil : Motion.press, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// Text-only action (skip, clear). Still a 44 pt target.
struct TextButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .type(.small, .lab.ink)
            .underline(true, color: Color.lab.ink.opacity(0.35))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Space.m)
            .frame(minHeight: Hit.minimum)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

/// Press feedback for tiles and rows that draw their own background.
struct PressStyle: ButtonStyle {
    @Environment(\.isStill) private var isStill

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !isStill ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(isStill ? nil : Motion.press, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// A big answer to one question. The whole row is the target.
struct AnswerRow: View {
    let title: String
    var subtitle: String?
    var fill: Color = .veil
    var text: Color = .lab.ink
    var selected = false
    var identifier = ""
    var value = ""
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).type(.heading, text)
                    if let subtitle { Text(subtitle).type(.small, text.opacity(0.85)) }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark").type(.heading, text).accessibilityHidden(true)
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.vertical, Space.m)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: Corner.card, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
        .accessibilityValue(value)
    }
}

/// Round icon button for bars.
struct RoundIconButton: View {
    let icon: String
    let label: String
    let identifier: String
    var fill: Color = .veil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SolarIcon(icon, size: 22)
                .foregroundStyle(Color.lab.ink)
                .frame(minWidth: 48, minHeight: 48)
                .background(fill, in: Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// The only red control outside a danger answer or a call: opens emergency numbers and the safety plan.
struct SOSButton: View {
    var identifier = "nav.inDanger"
    var size: CGFloat = 60
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(L10n.tr("danger.short"))
                .font(.custom("Chillax-Semibold", size: size * 0.3, relativeTo: .headline))
                .foregroundStyle(Color.lab.onDanger)
                .frame(width: size, height: size)
                .background(Color.lab.danger, in: Circle())
        }
        .buttonStyle(PressStyle())
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel(L10n.tr("danger.button"))
        .accessibilityHint(L10n.tr("danger.button.hint"))
        .accessibilityIdentifier(identifier)
    }
}

/// Selectable capsule. Selection is shown by fill and a tick, never by colour alone.
struct Chip: View {
    let title: String
    let isSelected: Bool
    var identifier = ""
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isSelected { Image(systemName: "checkmark").font(.footnote.weight(.bold)).accessibilityHidden(true) }
                Text(title).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .type(.small, isSelected ? .lab.onInk : .lab.ink)
            .padding(.horizontal, Space.l)
            .padding(.vertical, Space.s)
            .frame(minHeight: Hit.minimum)
            .background(isSelected ? Color.lab.ink : Color.lab.mist, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Two or three views of one place.
struct SegmentBar<Value: Hashable>: View {
    let options: [(value: Value, title: String, id: String)]
    @Binding var selection: Value
    @Namespace private var space

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title)
                        .type(.small, on ? .lab.onInk : .lab.ink)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Space.s)
                        .padding(.vertical, Space.s)
                        .frame(maxWidth: .infinity, minHeight: Hit.minimum)
                        .background {
                            if on {
                                Capsule().fill(Color.lab.ink).matchedGeometryEffect(id: "segment", in: space)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier(option.id)
            }
        }
        .padding(4)
        .background(Color.lab.mist, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .calmAnimation(value: selection)
    }
}
