import UIKit
import UniformTypeIdentifiers

enum MiniClipboard {
    /// This phone only, and gone from the clipboard after ten minutes.
    static func copy(_ words: String) {
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: words]],
                                      options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)])
    }
}

