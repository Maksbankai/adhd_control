import Foundation

/// A place on the board, or a cell of a piece counted from its top left corner.
struct PuzzleCell: Hashable, Sendable {
    var x: Int
    var y: Int
}

struct PuzzlePiece: Identifiable, Equatable, Sendable {
    let id: Int
    /// The cells as they are turned now.
    var cells: [PuzzleCell]
    /// Top left corner on the board; nil while it lies below the frame.
    var place: PuzzleCell?
    /// Where and how it was cut out, so a hint always works.
    let homeCells: [PuzzleCell]
    let homePlace: PuzzleCell

    var width: Int { (cells.map(\.x).max() ?? 0) + 1 }
    var height: Int { (cells.map(\.y).max() ?? 0) + 1 }

    mutating func turn() {
        let h = height
        cells = cells.map { PuzzleCell(x: h - 1 - $0.y, y: $0.x) }
    }

    /// The board cells it covers.
    var covered: [PuzzleCell] {
        guard let place else { return [] }
        return cells.map { PuzzleCell(x: place.x + $0.x, y: place.y + $0.y) }
    }

    var isHome: Bool { place == homePlace && Set(cells) == Set(homeCells) }
}

/// 2. Układanka. The frame is cut into pieces, so every puzzle can be finished. No score, no clock on
/// screen, no way to lose.
struct PuzzleEngine: Sendable {
    static let columns = 5
    static let rows = 4

    private(set) var pieces: [PuzzlePiece] = []

    init<R: RandomNumberGenerator>(using rng: inout R) {
        pieces = Self.cut(using: &rng).enumerated().map { index, cells in
            let left = cells.map(\.x).min() ?? 0, top = cells.map(\.y).min() ?? 0
            let shape = cells.map { PuzzleCell(x: $0.x - left, y: $0.y - top) }
            var piece = PuzzlePiece(id: index, cells: shape, place: nil, homeCells: shape,
                                    homePlace: PuzzleCell(x: left, y: top))
            for _ in 0..<Int.random(in: 0...3, using: &rng) { piece.turn() }
            return piece
        }
    }

    var isDone: Bool { pieces.allSatisfy { $0.place != nil } }

    func fits(_ id: Int, at place: PuzzleCell) -> Bool {
        let taken = Set(pieces.filter { $0.id != id }.flatMap(\.covered))
        return pieces[id].cells.allSatisfy { cell in
            let spot = PuzzleCell(x: place.x + cell.x, y: place.y + cell.y)
            return Self.board.contains(spot) && !taken.contains(spot)
        }
    }

    /// False when there is no room: the piece stays below the frame.
    @discardableResult
    mutating func put(_ id: Int, at place: PuzzleCell) -> Bool {
        guard fits(id, at: place) else {
            pieces[id].place = nil
            return false
        }
        pieces[id].place = place
        return true
    }

    mutating func lift(_ id: Int) { pieces[id].place = nil }

    mutating func turn(_ id: Int) {
        pieces[id].place = nil
        pieces[id].turn()
    }

    /// Puts a piece (the given one, or the first that is not there yet) where it was cut out and moves away
    /// whatever lies there. Returns its id.
    @discardableResult
    mutating func hint(_ id: Int? = nil) -> Int? {
        guard let index = pieces.firstIndex(where: { !$0.isHome && (id == nil || $0.id == id) }) else { return nil }
        pieces[index].cells = pieces[index].homeCells
        pieces[index].place = pieces[index].homePlace
        let covered = Set(pieces[index].covered)
        for other in pieces.indices where other != index && !covered.isDisjoint(with: pieces[other].covered) {
            pieces[other].place = nil
        }
        return pieces[index].id
    }

    // MARK: Cutting

    private static let board = Set((0..<rows).flatMap { y in (0..<columns).map { PuzzleCell(x: $0, y: y) } })

    private static func neighbours(_ cell: PuzzleCell) -> [PuzzleCell] {
        [PuzzleCell(x: cell.x + 1, y: cell.y), PuzzleCell(x: cell.x - 1, y: cell.y),
         PuzzleCell(x: cell.x, y: cell.y + 1), PuzzleCell(x: cell.x, y: cell.y - 1)].filter(board.contains)
    }

    /// Pieces of four; a leftover of one or two joins the piece next to it.
    static func cut<R: RandomNumberGenerator>(using rng: inout R) -> [[PuzzleCell]] {
        var owner: [PuzzleCell: Int] = [:]
        var parts: [[PuzzleCell]] = []
        for y in 0..<rows {
            for x in 0..<columns {
                let start = PuzzleCell(x: x, y: y)
                guard owner[start] == nil else { continue }
                var part = [start]
                owner[start] = parts.count
                while part.count < 4 {
                    let open = part.flatMap(neighbours).filter { owner[$0] == nil }
                    guard let next = open.randomElement(using: &rng) else { break }
                    owner[next] = parts.count
                    part.append(next)
                }
                parts.append(part)
            }
        }
        while let small = parts.firstIndex(where: { !$0.isEmpty && $0.count < 3 }) {
            guard let target = parts[small].flatMap(neighbours).compactMap({ owner[$0] }).first(where: { $0 != small }) else {
                break
            }
            for cell in parts[small] { owner[cell] = target }
            parts[target] += parts[small]
            parts[small] = []
        }
        return parts.filter { !$0.isEmpty }
    }
}
