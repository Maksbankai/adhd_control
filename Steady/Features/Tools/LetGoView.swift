import SwiftUI

/// "Let go of a thought": write it, and its letters leave along the thread as the knot opens.
/// Nothing is saved anywhere.
struct LetGoView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isStill) private var isStill
    @State private var thought = ""
    @State private var leaving = ""
    @State private var released = false
    @State private var start: Date?
    @FocusState private var focused: Bool

    private static let duration = 4.0

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            HStack(alignment: .top, spacing: Space.m) {
                Text(L10n.tr(released ? "letGo.released" : "letGo.title"))
                    .type(.title)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(released ? "thought.released" : "thought.title")
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(Color.lab.ink)
                        .frame(width: 48, height: 48)
                        .background(Color.veil, in: Circle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(L10n.tr("common.close"))
                .accessibilityIdentifier("thought.close")
            }
            ZStack {
                ThreadView(tangle: released ? 0 : min(1, 0.45 + Double(thought.count) / 160), ground: .feeling(0.5))
                    .calmAnimation(released ? .easeInOut(duration: Self.duration * 0.7) : Motion.untangle, value: released)
                    .calmAnimation(.easeOut(duration: 0.5), value: thought.count)
                if let start { letters(from: start) }
            }
            .frame(maxHeight: .infinity)
            .padding(.horizontal, -Space.margin)
            if released {
                Button(L10n.tr("letGo.another")) {
                    released = false
                    start = nil
                    focused = true
                }
                .buttonStyle(QuietButtonStyle(wide: true))
                .accessibilityIdentifier("thought.another")
                Button(L10n.tr("common.done")) { dismiss() }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityIdentifier("thought.done")
            } else {
                TextField(L10n.tr("letGo.placeholder"), text: $thought, axis: .vertical)
                    .lineLimit(1...4)
                    .labField()
                    .focused($focused)
                    .accessibilityIdentifier("thought.field")
                Text(L10n.tr("letGo.note")).type(.small).fixedSize(horizontal: false, vertical: true)
                Button(L10n.tr("letGo.button"), action: release)
                    .buttonStyle(MainButtonStyle())
                    .disabled(thought.trimmed.isEmpty)
                    .accessibilityIdentifier("thought.release")
            }
        }
        .frame(maxWidth: 620)
        .padding(.horizontal, Space.margin)
        .padding(.vertical, Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.feeling(0.5).ignoresSafeArea())
        .calmAnimation(value: released)
        .accessibilityAction(.escape) { dismiss() }
    }

    private func release() {
        focused = false
        leaving = String(thought.trimmed.prefix(90))
        thought = ""
        released = true
        start = isStill ? nil : Date()
        env.haptics.play(.tap)
        AccessibilityNotification.Announcement(L10n.tr("letGo.released")).post()
    }

    /// Letters travel to the right along the opening thread and fade out near the edge.
    private func letters(from start: Date) -> some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSince(start)
            Canvas { canvas, size in
                let characters = Array(leaving)
                guard time < Self.duration + 1 else { return }
                let step = min(17, size.width * 0.8 / CGFloat(max(characters.count, 1)))
                for (index, character) in characters.enumerated() {
                    let delay = 1.4 * Double(characters.count - 1 - index) / Double(max(characters.count, 1))
                    let progress = min(1, max(0, (time - delay) / (Self.duration - 1.4)))
                    let eased = progress * progress * (3 - 2 * progress)
                    let from = CGFloat(index) * step + size.width * 0.1
                    let x = from + (size.width + 30 - from) * eased
                    let wave = sin(Double(x) / 38 + time * 2) * 16 * (1 - eased)
                    var layer = canvas
                    layer.opacity = 1 - max(0, (eased - 0.55) / 0.45)
                    layer.draw(Text(String(character)).font(.custom("Chillax-Semibold", size: 24))
                        .foregroundStyle(Color.lab.ink),
                               at: CGPoint(x: x, y: size.height / 2 - 34 + wave))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
