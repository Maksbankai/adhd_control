import SwiftUI

/// Text roles (docs/redesign/05-design-specification.md §2.2). Sizes come from Tokens.generated.swift;
/// every role scales with Dynamic Type through `relativeTo:`. Pally for display, Nunito for text.
/// If a font file is missing (a local build without Scripts/fetch-fonts.sh) SwiftUI falls back to the system font.
enum TextRole: CaseIterable {
    case homeTitle, display, screenTitle, sectionTitle, cardTitle, stepInstruction, statement, listItem, numeral
    case body, bodyEmphasis, secondary, metadata, warning, number, button, label, caption

    var font: Font {
        switch self {
        case .homeTitle: return Self.pally(.bold, Tokens.TypeScale.homeTitle.size, .largeTitle)
        case .display: return Self.pally(.bold, Tokens.TypeScale.display.size, .largeTitle)
        case .screenTitle: return Self.pally(.bold, Tokens.TypeScale.title.size, .title)
        case .sectionTitle: return Self.pally(.bold, 20, .title3)
        case .cardTitle: return Self.pally(.bold, Tokens.TypeScale.listItem.size, .headline)
        case .stepInstruction: return Self.pally(.bold, 22, .title2)
        case .statement: return Self.pally(.bold, Tokens.TypeScale.statement.size, .title3)
        case .listItem: return Self.pally(.bold, Tokens.TypeScale.listItem.size, .headline)
        case .numeral: return Self.pally(.bold, Tokens.TypeScale.numeral.size, .largeTitle).monospacedDigit()
        case .body: return Self.nunito(.regular, Tokens.TypeScale.body.size, .body)
        case .bodyEmphasis: return Self.nunito(.bold, Tokens.TypeScale.body.size, .body)
        case .secondary: return Self.nunito(.medium, 15, .subheadline)
        case .metadata: return Self.nunito(.medium, Tokens.TypeScale.caption.size, .footnote)
        case .warning: return Self.nunito(.semibold, 16, .callout)
        case .number: return Self.pally(.medium, 28, .title).monospacedDigit()
        case .button: return Self.nunito(.bold, 17, .headline)
        case .label: return Self.nunito(.bold, Tokens.TypeScale.label.size, .callout)
        case .caption: return Self.nunito(.medium, Tokens.TypeScale.caption.size, .footnote)
        }
    }

    /// Extra line spacing so text lines sit near the token line-height.
    var lineSpacing: CGFloat {
        switch self {
        case .homeTitle, .display, .screenTitle, .numeral, .number: return 0
        case .sectionTitle, .cardTitle, .button, .listItem, .label, .statement: return 2
        case .stepInstruction, .body, .bodyEmphasis, .warning: return 5
        case .secondary, .metadata, .caption: return 3
        }
    }

    enum Weight { case regular, medium, semibold, bold }

    static func pally(_ weight: Weight, _ size: CGFloat, _ style: Font.TextStyle) -> Font {
        let name: String
        switch weight {
        case .regular: name = "Pally-Regular"
        case .medium: name = "Pally-Medium"
        case .semibold, .bold: name = "Pally-Bold"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    static func nunito(_ weight: Weight, _ size: CGFloat, _ style: Font.TextStyle) -> Font {
        let name: String
        switch weight {
        case .regular: name = "Nunito-Regular"
        case .medium: name = "Nunito-Medium"
        case .semibold: name = "Nunito-SemiBold"
        case .bold: name = "Nunito-Bold"
        }
        return .custom(name, size: size, relativeTo: style)
    }
}

extension View {
    /// Applies a text role's font and line spacing. Colour stays explicit at the call site.
    func textRole(_ role: TextRole) -> some View {
        font(role.font).lineSpacing(role.lineSpacing)
    }
}
