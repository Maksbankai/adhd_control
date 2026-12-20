import SwiftUI

/// Text roles from spec section 4. Dynamic Type text styles only, no fixed sizes.
enum TextRole: CaseIterable {
    case display, screenTitle, sectionTitle, cardTitle, stepInstruction
    case body, bodyEmphasis, secondary, metadata, warning, number, button

    var font: Font {
        switch self {
        case .display: return .system(.largeTitle, design: .rounded, weight: .bold)
        case .screenTitle: return .system(.largeTitle, design: .default, weight: .bold)
        case .sectionTitle: return .system(.title3, design: .default, weight: .semibold)
        case .cardTitle: return .system(.headline, design: .default, weight: .semibold)
        case .stepInstruction: return .system(.title2, design: .default, weight: .semibold)
        case .body: return .system(.body)
        case .bodyEmphasis: return .system(.body, design: .default, weight: .semibold)
        case .secondary: return .system(.subheadline)
        case .metadata: return .system(.footnote)
        case .warning: return .system(.callout, design: .default, weight: .medium)
        case .number: return .system(.title, design: .rounded, weight: .medium).monospacedDigit()
        case .button: return .system(.headline, design: .default, weight: .semibold)
        }
    }

    /// Extra line spacing so lines sit at about 1.3x or more.
    var lineSpacing: CGFloat {
        switch self {
        case .display, .screenTitle, .number: return 0
        case .sectionTitle, .cardTitle, .button: return 2
        case .stepInstruction, .body, .bodyEmphasis, .warning: return 4
        case .secondary, .metadata: return 3
        }
    }
}

extension View {
    /// Applies a text role's font and line spacing. Colour stays explicit at the call site.
    func textRole(_ role: TextRole) -> some View {
        font(role.font).lineSpacing(role.lineSpacing)
    }
}
