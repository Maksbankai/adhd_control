import SwiftUI

/// "To nie ocena", as if underlined with a honey marker. Under a guess that turned out different,
/// so the difference does not read as a failure.
struct NotAGradeNote: View {
    let text: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var drawn: CGFloat = 0

    var body: some View {
        VStack(spacing: Spacing.s) {
            Text(L10n.tr("mini.notAGrade"))
                .font(TextRole.pally(.bold, 30, .title))
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 9)
                .background(alignment: .bottom) {
                    MarkerLine()
                        .trim(from: 0, to: drawn)
                        .stroke(Color.steady.accentFill, style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
                        .frame(height: 9)
                        .padding(.horizontal, 2)
                }
                .accessibilityIdentifier("mini.notAGrade")
            Text(text)
                .font(TextRole.nunito(.medium, 17, .body))
                .foregroundStyle(Color.steady.textPrimary.opacity(0.85))
                .multilineTextAlignment(.center)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            withAnimation(reduceMotion || sensoryMode ? nil : .easeOut(duration: 0.6).delay(0.5)) { drawn = 1 }
        }
    }
}

/// One stroke by hand, not quite straight.
private struct MarkerLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 4, y: rect.midY + 2))
        path.addCurve(to: CGPoint(x: rect.maxX - 4, y: rect.midY - 1),
                      control1: CGPoint(x: rect.width * 0.35, y: rect.midY - 5),
                      control2: CGPoint(x: rect.width * 0.65, y: rect.midY + 5))
        return path
    }
}

/// "Let me know": a quiet offer on a screen whose main action is something else. Turns into the answer.
struct RemindLink: View {
    let itemID: UUID
    let title: String

    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var answer: Bool?

    private var isOn: Bool { answer ?? (MiniStore.item(itemID, context)?.wantsReminder == true) }

    var body: some View {
        if isOn || answer == false {
            Text(L10n.tr(isOn ? "mini.remind.on" : "mini.remind.denied"))
                .font(TextRole.nunito(.bold, 16, .callout))
                .foregroundStyle(Color.steady.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: HitTarget.minimum)
                .accessibilityIdentifier("mini.remind.note")
        } else {
            Button(title) {
                Task { answer = await env.reminders.remind(about: [itemID], context) }
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.remind.ask")
        }
    }
}

/// A sticky note with one thing to do.
struct DeskNote: View {
    let text: String
    var colour = 0
    var isBig = false

    static let colours = [0xFF9E80, 0xFFD166, 0x9CC2FF, 0xF7B1CC, 0xC5B0F8, 0xFFFFFF].map { MiniPaint.hex($0) }

    var body: some View {
        Text(text)
            .font(isBig ? TextRole.pally(.bold, 27, .title) : TextRole.nunito(.bold, 17, .body))
            .foregroundStyle(MiniPaint.ink)
            .multilineTextAlignment(.leading)
            .lineLimit(isBig ? 5 : 3)
            .minimumScaleFactor(0.6)
            .privacySensitive()
            .padding(isBig ? 22 : 13)
            .frame(maxWidth: .infinity, minHeight: isBig ? 150 : 82, alignment: .leading)
            .background(Self.colours[colour % Self.colours.count],
                        in: UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4,
                                                   bottomTrailingRadius: 22, topTrailingRadius: 4, style: .continuous))
            .shadow(color: .black.opacity(0.1), radius: 7, y: 4)
    }
}
