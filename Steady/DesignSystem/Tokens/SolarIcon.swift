import SwiftUI

/// Solar icons from the asset catalog (Scripts/gen-icons.py). Template images: tint with foregroundStyle.
/// Solar Icon Set by 480 Design, CC BY 4.0.
extension Image {
    static func solar(_ name: String) -> Image {
        Image("Solar/\(name)")
    }
}
