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
    static let tray = hex(0xDCCDB4)
    static let trayCell = hex(0xE9DDC8)
    static let pieces = [0xF2875B, 0xFFC93C, 0x6FA8DC, 0x86BB84, 0xB58ADB, 0xEE9BB5].map { hex($0) }
    /// Weights on the scale: white words on them read at 4.5:1 or more.
    static let weights = [0xC2502B, 0x4F5BD5, 0x1B72A8, 0xB5486E, 0x8F6A00, 0x3B7F54].map { hex($0) }
    /// Other reasons on the circle, next to the dark one.
    static let reasons = [0x4C8DF6, 0x7C5CE0, 0x22A699, 0xF2A23A, 0xE877AE, 0x8AB547].map { hex($0) }
    /// Two paints that make a third one where they lie on each other.
    static let truths = [hex(0xFFB48A), hex(0x9CC8F2)]
    static let lens = hex(0x262335)
    static let record = hex(0xFF5A4D)
    static let string = hex(0xE0A100)
    static let stringTrail = hex(0x3E8F7F)
    static let ink = hex(0x2B2416)
    static let nightTop = hex(0x1A1F40)
    static let nightBottom = hex(0x0D1024)
    static let moonlight = hex(0xFFE9C4)
    static let leafGreen = hex(0x5B8560)
    static let leafDark = hex(0x3B5B45)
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
    /// The longest words this screen will show; their room is kept from the start.
    var longest: (title: String, subtitle: String)?
    @ViewBuilder var object: () -> Object
    @ViewBuilder var footer: () -> Footer

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.miniInk) private var ink
    @State private var contentHeight: CGFloat = 0
    /// The tallest words so far. The object makes room for them once and does not grow back.
    @State private var wordsHeight: CGFloat = 132

    /// Buttons below and the gaps.
    private static var around: CGFloat { 2 * Spacing.m + 128 }

    /// A screen under a finger is no scroll view, unless the words do not fit. iOS 27 shifts where a scroll view
    /// below a bar feels touches: small things in it stopped answering.
    private func scrolls(in room: CGFloat) -> Bool {
        !fixed || typeSize.isAccessibilitySize || contentHeight > room + 1
    }

    var body: some View {
        GeometryReader { geo in
            if scrolls(in: geo.size.height) {
                ScrollView { column(geo.size.height) }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                    .scrollClipDisabled()
                    .scrollEdgeEffectHidden(true, for: .all)
            } else {
                column(geo.size.height)
            }
        }
        .onAppear { AccessibilityNotification.ScreenChanged().post() }
    }

    private func column(_ height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                if let longest { words(longest.title, longest.subtitle).hidden().accessibilityHidden(true) }
                words(title, subtitle)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Spacing.m)
            // Words change under a fixed object: it must not move with them.
            .frame(minHeight: fixed ? 132 : nil, alignment: .top)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if fixed, !typeSize.isAccessibilitySize { wordsHeight = max(wordsHeight, height) }
            }

            Spacer(minLength: Spacing.m)
            object()
                .environment(\.miniObjectHeight, max(230, height - Self.around - wordsHeight))
            Spacer(minLength: Spacing.m)

            VStack(spacing: Spacing.s) { footer() }
        }
        .padding(.horizontal, Spacing.margin)
        .padding(.bottom, Spacing.s)
        .frame(maxWidth: .infinity, minHeight: height)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
    }

    private func words(_ title: String, _ subtitle: String?) -> some View {
        VStack(spacing: Spacing.s) {
            Text(title.tidyLines)
                .textRole(.screenTitle)
                .foregroundStyle(ink)
                .contentTransition(.opacity)
                .calmAnimation(Motion.gentle, value: title)
                .accessibilityLabel(title)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("mini.title")
            if let subtitle {
                Text(subtitle.tidyLines)
                    .font(TextRole.nunito(.medium, 17, .body))
                    .foregroundStyle(ink.opacity(0.82))
                    .contentTransition(.opacity)
                    .calmAnimation(Motion.gentle, value: subtitle)
                    .accessibilityLabel(subtitle)
            }
        }
    }
}

extension EnvironmentValues {
    /// Room left for the object of the activity, so drawings fit a small phone too.
    @Entry var miniObjectHeight: CGFloat = 400
    /// Words written straight on the background: dark, or light at night.
    @Entry var miniInk: Color = Color.steady.textPrimary
}

/// Sound or vibration of an activity, on or off.
struct MiniToggle: View {
    @Binding var isOn: Bool
    let on: String
    let off: String
    let label: String
    let identifier: String

    var body: some View {
        Button { isOn.toggle() } label: { roundIcon(isOn ? on : off, size: 22) }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(L10n.tr(label))
            .accessibilityValue(L10n.tr(isOn ? "mini.on" : "mini.off"))
            .accessibilityIdentifier(identifier)
    }

    static func sound(_ isOn: Binding<Bool>, identifier: String) -> MiniToggle {
        MiniToggle(isOn: isOn, on: "volume-loud-linear", off: "volume-cross-linear", label: "mini.sound",
                   identifier: identifier)
    }

    static func vibration(_ isOn: Binding<Bool>, identifier: String) -> MiniToggle {
        MiniToggle(isOn: isOn, on: "smartphone-vibration-linear", off: "smartphone-linear", label: "mini.vibration",
                   identifier: identifier)
    }
}

/// Words in rows, as many as fit in each, every row centred.
struct ChipLayout: Layout {
    var spacing: CGFloat = 8

    private func rows(_ width: CGFloat, _ subviews: Subviews) -> [(items: [(index: Int, size: CGSize)], size: CGSize)] {
        var rows: [(items: [(index: Int, size: CGSize)], size: CGSize)] = []
        for (index, view) in subviews.enumerated() {
            // Rounded up: a hair too little width would cut the last letters off.
            let exact = view.sizeThatFits(.unspecified)
            let ideal = CGSize(width: exact.width.rounded(.up) + 1, height: exact.height)
            let size = ideal.width > width ? view.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
            if let last = rows.last, last.size.width + spacing + size.width <= width {
                rows[rows.count - 1].items.append((index, size))
                rows[rows.count - 1].size.width += spacing + size.width
                rows[rows.count - 1].size.height = max(last.size.height, size.height)
            } else {
                rows.append(([(index, size)], size))
            }
        }
        return rows
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 350
        let rows = rows(width, subviews)
        return CGSize(width: width, height: rows.map(\.size.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(bounds.width, subviews) {
            var x = bounds.midX - row.size.width / 2
            for item in row.items {
                subviews[item.index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += row.size.height + spacing
        }
    }
}

struct ChipStyle: ButtonStyle {
    /// Colour of the same thing in the picture.
    var dot: Color?
    var isOn = false

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            if let dot {
                Circle().strokeBorder(dot, lineWidth: isOn ? 8 : 3).frame(width: 16, height: 16)
            }
            configuration.label
        }
            .font(TextRole.nunito(.bold, 17, .body))
            .foregroundStyle(Color.steady.textPrimary)
            .padding(.horizontal, Spacing.m)
            .frame(minHeight: 48)
            .background(Color.steady.surfacePrimary.opacity(0.9), in: Capsule())
            .overlay { Capsule().strokeBorder(Color.steady.textPrimary, lineWidth: isOn ? 2 : 0) }
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .calmAnimation(Motion.quick, value: configuration.isPressed)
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
        // The placeholder is a text of its own, because one inside the field never takes a second line.
        ZStack(alignment: .topLeading) {
            Text(placeholder)
                .foregroundStyle(Color.steady.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(text.isEmpty ? 1 : 0)
                .accessibilityHidden(true)
            TextField("", text: $text, axis: .vertical)
                .lineLimit(lines)
                .focused(focused)
                .accessibilityLabel(placeholder)
                .accessibilityIdentifier(identifier)
        }
            .font(TextRole.nunito(.medium, 19, .body))
            .foregroundStyle(Color.steady.textPrimary)
            .privacySensitive()
            .padding(Spacing.m + 4)
            .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
            .contentShape(Rectangle())
            .onTapGesture { focused.wrappedValue = true }
    }
}

extension String {
    /// Polish typography: "a", "i", "w" and other one-letter words do not end a line, they go with the next word.
    var tidyLines: String {
        var result = "", word = 0
        for character in self {
            if character == " ", word == 1, result.last?.isLetter == true {
                result.append("\u{00A0}")
            } else {
                result.append(character)
            }
            word = character.isWhitespace ? 0 : word + 1
        }
        return result
    }
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var capitalizedFirst: String { self.prefix(1).uppercased() + dropFirst() }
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
