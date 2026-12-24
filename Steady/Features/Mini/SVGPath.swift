import SwiftUI

extension Path {
    /// Reads the path commands M L H V C Q Z, in both cases: enough for the drawings of the mini activities.
    init(svg text: String) {
        self.init()
        var numbers: [CGFloat] = []
        var command: Character = "M"
        var at = CGPoint.zero
        var start = CGPoint.zero

        func arity(_ c: Character) -> Int {
            switch c.uppercased() {
            case "H", "V": return 1
            case "Q": return 4
            case "C": return 6
            case "Z": return 0
            default: return 2
            }
        }

        func point(_ i: Int, _ relative: Bool) -> CGPoint {
            CGPoint(x: numbers[i] + (relative ? at.x : 0), y: numbers[i + 1] + (relative ? at.y : 0))
        }

        func run(_ path: inout Path) {
            let relative = command.isLowercase
            switch command.uppercased() {
            case "M":
                at = point(0, relative)
                start = at
                path.move(to: at)
                // More pairs after a move are lines.
                command = relative ? "l" : "L"
            case "L":
                at = point(0, relative)
                path.addLine(to: at)
            case "H":
                at.x = numbers[0] + (relative ? at.x : 0)
                path.addLine(to: at)
            case "V":
                at.y = numbers[0] + (relative ? at.y : 0)
                path.addLine(to: at)
            case "Q":
                let end = point(2, relative)
                path.addQuadCurve(to: end, control: point(0, relative))
                at = end
            case "C":
                let end = point(4, relative)
                path.addCurve(to: end, control1: point(0, relative), control2: point(2, relative))
                at = end
            default:
                break
            }
            numbers = []
        }

        var token = ""
        func endNumber(_ path: inout Path) {
            if let value = Double(token) {
                numbers.append(CGFloat(value))
                if numbers.count == arity(command) { run(&path) }
            }
            token = ""
        }

        for c in text {
            if c.isLetter {
                endNumber(&self)
                command = c
                if c == "z" || c == "Z" {
                    closeSubpath()
                    at = start
                }
            } else if c.isNumber || c == "." && !token.contains(".") {
                token.append(c)
            } else {
                endNumber(&self)
                if c == "-" || c == "." { token = String(c) }
            }
        }
        endNumber(&self)
    }
}
