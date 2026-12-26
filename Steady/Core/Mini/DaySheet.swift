import CoreGraphics
import Foundation

/// 33. Druga połowa. Today's page of a wall calendar, torn at this very moment.
struct DaySheet: Equatable {
    static let size = CGSize(width: 260, height: 390)

    let now: Date
    /// Height at which the page tears: the later it is, the lower. Both parts always stay big enough to hold.
    let cut: CGFloat

    init(now: Date = Date(), calendar: Calendar = .current) {
        self.now = now
        let parts = calendar.dateComponents([.hour, .minute], from: now)
        let hours = CGFloat(parts.hour ?? 12) + CGFloat(parts.minute ?? 0) / 60
        cut = (70 + min(0.62, max(0.3, (hours - 6) / 18)) * 300).rounded()
    }

    /// The torn edge from left to right. The same for both parts, so they fit each other.
    var edge: [CGPoint] {
        (0...26).map { i in
            CGPoint(x: CGFloat(i) * 10, y: cut + (i.isMultiple(of: 2) ? -4 : 5) + CGFloat(sin(Double(i) * 2.7)) * 2)
        }
    }
}
