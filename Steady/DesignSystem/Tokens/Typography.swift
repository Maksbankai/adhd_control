import SwiftUI

/// Text roles. Chillax for the few large words, Nunito for everything that is read.
/// Every role scales with Dynamic Type. Without the font files SwiftUI falls back to the system font.
enum TextRole {
    /// The one word on a breathing or stop screen.
    case giant
    /// Screen titles and crisis questions.
    case title
    /// Exercise instructions.
    case instruction
    case heading
    case row
    case body
    case small
    case button
    case digits

    var font: Font {
        switch self {
        case .giant: return .custom("Chillax-Semibold", size: 52, relativeTo: .largeTitle)
        case .title: return .custom("Chillax-Semibold", size: 33, relativeTo: .largeTitle)
        case .instruction: return .custom("Chillax-Medium", size: 27, relativeTo: .title)
        case .heading: return .custom("Chillax-Semibold", size: 21, relativeTo: .title3)
        case .row: return .custom("Nunito-Bold", size: 18, relativeTo: .headline)
        case .body: return .custom("Nunito-Medium", size: 17, relativeTo: .body)
        case .small: return .custom("Nunito-SemiBold", size: 15, relativeTo: .subheadline)
        case .button: return .custom("Chillax-Semibold", size: 20, relativeTo: .title3)
        case .digits: return .custom("Chillax-Semibold", size: 28, relativeTo: .title).monospacedDigit()
        }
    }

    var lineSpacing: CGFloat {
        switch self {
        case .giant, .title, .digits, .button: return 0
        case .instruction, .heading, .row, .small: return 2
        case .body: return 4
        }
    }
}

extension View {
    /// Font and line spacing of a role in the given colour.
    func type(_ role: TextRole, _ color: Color = .lab.ink) -> some View {
        font(role.font).lineSpacing(role.lineSpacing).foregroundStyle(color)
    }
}
