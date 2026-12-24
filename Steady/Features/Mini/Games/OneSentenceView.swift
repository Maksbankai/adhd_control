import SwiftUI

/// 14. Jedno zdanie. First the other person, then me, then a request: three wheels instead of an empty sheet.
/// The sentence can be changed freely before it is said or copied.
struct OneSentenceView: View {
    static let options = 5
    static let parts = ["you", "me", "we"]

    private enum Step: Hashable {
        case compose, say
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.miniObjectHeight) private var height
    @State private var step = Step.compose
    @State private var picked = [1, 1, 1]
    @State private var sentence = ""
    @State private var copied = false
    @FocusState private var focused: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .compose: compose
            case .say: say
            }
        }
    }

    static func sentence(_ picked: [Int], _ language: AppLanguage? = nil) -> String {
        let words = zip(parts, picked).map { L10n.tr("mini.sentence.\($0).\($1)", language) }
        return L10n.f("mini.sentence.whole", words[0], words[1], words[2], lang: language)
    }

    private var compose: some View {
        MiniScreen(title: L10n.tr("mini.sentence.title"), subtitle: L10n.tr("mini.sentence.sub"), fixed: true) {
            VStack(spacing: Spacing.s) {
                ForEach(0..<3, id: \.self) { part in
                    let key = Self.parts[part]
                    VStack(alignment: .leading, spacing: 0) {
                        Text(L10n.tr("mini.sentence.\(key)"))
                            .font(TextRole.pally(.bold, 18, .headline))
                            .foregroundStyle(Color.steady.textPrimary)
                            .padding(.leading, Spacing.m)
                            .padding(.top, 10)
                            .accessibilityHidden(true)
                        wheel(part, key)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.steady.surfacePrimary.opacity(0.9),
                                in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                }
            }
        } footer: {
            Button(L10n.tr("mini.sentence.this")) {
                sentence = Self.sentence(picked)
                copied = false
                step = .say
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.sentence.this")
            HarmLink()
        }
    }

    @ViewBuilder
    private func wheel(_ part: Int, _ key: String) -> some View {
        let picker = Picker(L10n.tr("mini.sentence.\(key)"), selection: $picked[part]) {
            ForEach(1...Self.options, id: \.self) { option in
                Text(L10n.tr("mini.sentence.\(key).\(option)"))
                    .font(TextRole.nunito(.bold, 18, .body))
                    .minimumScaleFactor(0.6)
                    .tag(option)
            }
        }
        if typeSize.isAccessibilitySize {
            // Large words do not fit on a wheel.
            picker.pickerStyle(.menu).tint(Color.steady.textPrimary)
                .padding(.horizontal, Spacing.xs)
                .accessibilityIdentifier("mini.sentence.\(key)")
        } else {
            picker.pickerStyle(.wheel)
                .frame(height: max(66, min(104, (height - 130) / 3)))
                .clipped()
                .accessibilityIdentifier("mini.sentence.\(key)")
        }
    }

    private var say: some View {
        MiniScreen(title: L10n.tr("mini.sentence.say"), subtitle: L10n.tr("mini.sentence.say.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.sentence.title"), text: $sentence, lines: 3...8,
                      identifier: "mini.sentence.text", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.sentence.good")) {
                focused = false
                flow.finish(L10n.tr("mini.sentence.end"), L10n.tr("mini.sentence.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.sentence.good")
            CopyButton(words: sentence, copied: $copied)
            Button(L10n.tr("mini.sentence.change")) {
                focused = false
                step = .compose
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.sentence.change")
        }
        .onChange(of: sentence) { copied = false }
    }
}

/// Copies and says so. The clipboard forgets it after ten minutes.
struct CopyButton: View {
    let words: String
    @Binding var copied: Bool

    var body: some View {
        Button(L10n.tr(copied ? "mini.copied" : "mini.copy")) {
            MiniClipboard.copy(words.trimmed)
            copied = true
            AccessibilityNotification.Announcement(L10n.tr("mini.copied")).post()
        }
        .buttonStyle(PillButtonStyle(kind: .ghost))
        .disabled(words.trimmed.isEmpty)
        .accessibilityIdentifier("mini.copy")
    }
}

/// A speech bubble with one calm line in it, at rest.
struct SpeechKeepsake: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach([190.0, 220, 140], id: \.self) { width in
                Capsule().fill(MiniPaint.hex(0x9DB8EE)).frame(width: width, height: 14)
            }
        }
        .padding(28)
        .background(MiniPaint.paper, in: UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 6,
                                                                bottomTrailingRadius: 28, topTrailingRadius: 28,
                                                                style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 8)
    }
}
