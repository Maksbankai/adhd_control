import SwiftUI

/// Progress as dots, not percentages.
struct ProgressDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(count, 1), id: \.self) { i in
                Circle()
                    .fill(i <= index ? Color.steady.accentStrong : Color.steady.borderStrong)
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("progress.step", "\(min(index + 1, count))", "\(count)"))
    }
}
