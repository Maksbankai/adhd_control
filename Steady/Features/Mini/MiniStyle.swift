import SwiftUI

/// Paints of the mini activities: the things on screen, not text. Text uses the semantic tokens.
enum MiniPaint {
    static func hex(_ value: UInt32) -> Color { Color(uiColor: UIColor(hex: value)) }

    static let crust = hex(0xE8A254)
    static let crustShade = hex(0xC9803A)
    static let crustMark = hex(0xF7CC8B)
    static let crumb = hex(0xFFF0D2)
    static let board = hex(0xB98A5B)
    static let steel = hex(0xC9D3E0)
    static let paper = hex(0xFFF9F1)
    static let paperFlap = hex(0xFFE9DC)
    static let paperEdge = hex(0xE9C7BB)
    static let rim = hex(0x8A4B22)
    static let rimLight = hex(0xB26A34)
    static let skin = hex(0xFFF8EA)
    static let skinShade = hex(0xF4D9AE)
    /// Where a hot background arrives after cooling down.
    static let coolTop = hex(0xE1E2F3)
    static let coolBottom = hex(0xF3EFF6)
}

/// One screen of an activity: one instruction, one object, the actions at the bottom.
/// Scrolls only when the text does not fit; `fixed` keeps a drag on the object from scrolling.
struct MiniScreen<Object: View, Footer: View>: View {
    let title: String
    var subtitle: String?
    var fixed = false
    @ViewBuilder var object: () -> Object
    @ViewBuilder var footer: () -> Footer

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: Spacing.s) {
                        Text(title)
                            .textRole(.screenTitle)
                            .foregroundStyle(Color.steady.textPrimary)
                            .contentTransition(.opacity)
                            .calmAnimation(Motion.gentle, value: title)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("mini.title")
                        if let subtitle {
                            Text(subtitle)
                                .font(TextRole.nunito(.medium, 17, .body))
                                .foregroundStyle(Color.steady.textPrimary.opacity(0.82))
                                .contentTransition(.opacity)
                                .calmAnimation(Motion.gentle, value: subtitle)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.m)
                    // Words change under a fixed object: it must not move with them.
                    .frame(minHeight: fixed ? 132 : nil, alignment: .top)

                    Spacer(minLength: Spacing.m)
                    object()
                    Spacer(minLength: Spacing.m)

                    VStack(spacing: Spacing.s) { footer() }
                }
                .padding(.horizontal, Spacing.margin)
                .padding(.bottom, Spacing.s)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDisabled(fixed && !typeSize.isAccessibilitySize)
            .scrollDismissesKeyboard(.interactively)
            .scrollClipDisabled()
        }
        .onAppear { AccessibilityNotification.ScreenChanged().post() }
    }
}

/// Moves from one step to the next: the old one lifts away, the new one rises into place.
struct MiniSteps<Step: Hashable, Content: View>: View {
    let step: Step
    @ViewBuilder var content: (Step) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    private var calm: Bool { reduceMotion || sensoryMode }

    private var move: AnyTransition {
        if calm { return .opacity }
        return .asymmetric(insertion: .modifier(active: StepShift(y: 44, scale: 0.98), identity: StepShift()),
                           removal: .modifier(active: StepShift(y: -36, scale: 0.96), identity: StepShift()))
    }

    var body: some View {
        ZStack {
            content(step)
                .id(step)
                .transition(move)
        }
        .animation(calm ? .easeInOut(duration: 0.2) : .spring(response: 0.5, dampingFraction: 0.88), value: step)
    }
}

private struct StepShift: ViewModifier {
    var y: CGFloat = 0
    var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.scaleEffect(scale).offset(y: y).opacity(y == 0 ? 1 : 0)
    }
}

/// A choice in a short list.
struct MiniRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textRole(.button)
            .foregroundStyle(Color.steady.textPrimary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .padding(.horizontal, Spacing.m + 2)
            .padding(.vertical, Spacing.xs)
            .background(Color.steady.surfacePrimary.opacity(0.86),
                        in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .opacity(configuration.isPressed ? Motion.pressedOpacity : 1)
            .scaleEffect(configuration.isPressed ? Motion.pressedScale : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
    }
}

/// A sheet of paper to write on.
struct MiniPaper: View {
    let placeholder: String
    @Binding var text: String
    var lines: ClosedRange<Int> = 1...4
    var identifier: String
    var focused: FocusState<Bool>.Binding

    var body: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .lineLimit(lines)
            .font(TextRole.nunito(.medium, 19, .body))
            .foregroundStyle(Color.steady.textPrimary)
            .focused(focused)
            .privacySensitive()
            .padding(Spacing.m + 4)
            .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
            .contentShape(Rectangle())
            .onTapGesture { focused.wrappedValue = true }
            .accessibilityIdentifier(identifier)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

/// "today at 14:35", in the app language.
enum MiniTime {
    static func when(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let locale = AppLanguage.current.locale
        let time = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: date)).day ?? 0
        switch days {
        case 0: return L10n.f("mini.when.today", time)
        case 1: return L10n.f("mini.when.tomorrow", time)
        case -1: return L10n.f("mini.when.yesterday", time)
        default:
            let day = date.formatted(Date.FormatStyle().day().month(.wide).locale(locale))
            return L10n.f("mini.when.day", day, time)
        }
    }
}

private struct MiniPausedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The app is in the background or the crisis screen is on top: beats and animations wait.
    var miniPaused: Bool {
        get { self[MiniPausedKey.self] }
        set { self[MiniPausedKey.self] = newValue }
    }
}
