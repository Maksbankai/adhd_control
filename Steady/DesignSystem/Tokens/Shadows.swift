import SwiftUI

/// Three elevation levels only (spec section 5). `overlay` is the system's sheets and covers.
enum Elevation {
    /// Surface + hairline border. Default for cards; the border is drawn by the component.
    case flat
    /// Soft shadow in light mode, none in dark mode (surfaces step up instead).
    /// Only for the Emergency hero card and floating bottom action bars.
    case raised
}

private struct ElevationModifier: ViewModifier {
    let level: Elevation
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        switch level {
        case .flat:
            content
        case .raised:
            content.shadow(color: scheme == .dark ? .clear : Color.black.opacity(0.06), radius: 16, x: 0, y: 6)
        }
    }
}

extension View {
    func elevation(_ level: Elevation) -> some View {
        modifier(ElevationModifier(level: level))
    }
}
