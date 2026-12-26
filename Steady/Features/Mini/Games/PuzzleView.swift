import SwiftUI

/// 2. Układanka. Turning shapes in the mind leaves less room for a vivid picture. Something for the eyes and
/// hands at the peak: no score, no clock on screen, nothing to lose. After three minutes it suggests a break. Pieces turn by a quarter.
struct PuzzleView: View {
    static let breakAfter: TimeInterval = 180

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var engine = PuzzleView.fresh()
    /// Changes with every new puzzle, so its pieces do not morph out of the old ones.
    @State private var number = 0
    @State private var held: Held?
    @State private var turning: Int?
    @State private var active: TimeInterval = 0
    @State private var celebrating = false

    private struct Held: Equatable {
        let id: Int
        /// The finger on the piece, counted in full-size points from its corner.
        let grip: CGPoint
        let fromTray: Bool
        var corner: CGPoint
        var moved = false
    }

    private static func fresh() -> PuzzleEngine {
        var rng = SystemRandomNumberGenerator()
        return PuzzleEngine(using: &rng)
    }

    private var calm: Bool { reduceMotion || sensoryMode }
    private var spring: Animation? { calm ? nil : .spring(response: 0.32, dampingFraction: 0.78) }

    var body: some View {
        MiniScreen(title: title, subtitle: L10n.tr("mini.puzzle.sub"), fixed: true) {
            PuzzleTable { size in table(size) }
        } footer: {
            Button(L10n.tr("mini.enoughHere")) {
                flow.finish(L10n.tr("mini.puzzle.end"), L10n.tr("mini.puzzle.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.puzzle.enough")
            Button(L10n.tr("mini.puzzle.hint")) { hint() }
                .buttonStyle(MiniLinkStyle())
                .disabled(celebrating)
                .accessibilityIdentifier("mini.puzzle.hint")
        }
        .onAppear { env.sound.prepare() }
        // A drag cut off by the system never ends on its own.
        .onChange(of: paused) { held = nil }
        .task(id: paused) {
            while !paused, !Task.isCancelled, active < Self.breakAfter {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                active += env.launch.timeScale
            }
        }
    }

    private var title: String {
        if active >= Self.breakAfter { return L10n.tr("mini.puzzle.break") }
        switch number {
        case 0: return L10n.tr("mini.puzzle.title")
        case 1: return L10n.tr("mini.puzzle.next")
        default: return L10n.tr("mini.puzzle.more")
        }
    }

    // MARK: Table

    private func table(_ size: CGSize) -> some View {
        let grid = Grid(size)
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(MiniPaint.tray)
                .frame(width: grid.boardWidth, height: grid.boardHeight)
                .offset(x: grid.board.x - Grid.edge, y: 0)
            ForEach(0..<(PuzzleEngine.columns * PuzzleEngine.rows), id: \.self) { i in
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(MiniPaint.trayCell)
                    .frame(width: grid.cell - 6, height: grid.cell - 6)
                    .offset(x: grid.board.x + CGFloat(i % PuzzleEngine.columns) * grid.cell + 3,
                            y: grid.board.y + CGFloat(i / PuzzleEngine.columns) * grid.cell + 3)
            }
            ZStack(alignment: .topLeading) {
                ForEach(engine.pieces) { piece in
                    pieceView(piece, grid)
                        .zIndex(held?.id == piece.id ? 2 : piece.place == nil ? 1 : 0)
                }
            }
            .id(number)
            .transition(.opacity)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .coordinateSpace(.named(Self.space))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("mini.puzzle.table")
    }

    private static let space = "puzzle"

    private func pieceView(_ piece: PuzzlePiece, _ grid: Grid) -> some View {
        let full = CGSize(width: CGFloat(piece.width) * grid.cell, height: CGFloat(piece.height) * grid.cell)
        let small = piece.place == nil && held?.id != piece.id
        let corner = held?.id == piece.id ? held!.corner : grid.corner(of: piece, among: engine.pieces.count)
        let shape = PieceShape(cells: piece.cells, gap: 1, radius: 0.2)
        return shape
            .fill(MiniPaint.pieces[(piece.id + number) % MiniPaint.pieces.count])
            .overlay {
                PieceShape(cells: piece.cells, gap: grid.cell * 0.2, radius: 0.16, joined: false)
                    .fill(.white.opacity(celebrating ? 0.6 : 0.26))
            }
            .frame(width: full.width, height: full.height)
            .shadow(color: .black.opacity(held?.id == piece.id ? 0.18 : 0), radius: 10, y: 8)
            .contentShape(PieceShape(cells: piece.cells, gap: small ? -grid.cell * 0.35 : 0, radius: 0.2))
            .rotationEffect(.degrees(turning == piece.id ? -90 : 0))
            .scaleEffect(small ? Grid.trayScale : 1, anchor: .topLeading)
            .offset(x: corner.x, y: corner.y)
            .gesture(drag(piece, grid))
            .accessibilityElement()
            .accessibilityLabel(L10n.f("mini.puzzle.piece", String(piece.id + 1)))
            .accessibilityValue(L10n.tr(piece.place == nil ? "mini.puzzle.below" : "mini.puzzle.inside"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { place { engine.hint(piece.id) } }
            .accessibilityIdentifier("mini.puzzle.piece.\(piece.id)")
    }

    private func drag(_ piece: PuzzlePiece, _ grid: Grid) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .onChanged { value in
                guard !celebrating else { return }
                if held == nil {
                    let corner = grid.corner(of: piece, among: engine.pieces.count)
                    let scale = piece.place == nil ? Grid.trayScale : 1
                    held = Held(id: piece.id,
                                grip: CGPoint(x: (value.startLocation.x - corner.x) / scale,
                                              y: (value.startLocation.y - corner.y) / scale),
                                fromTray: piece.place == nil, corner: corner)
                }
                guard var now = held, now.id == piece.id else { return }
                if !now.moved, hypot(value.translation.width, value.translation.height) < 8 { return }
                // A piece from below floats a little above the finger, so it stays visible.
                now.corner = CGPoint(x: value.location.x - now.grip.x,
                                     y: value.location.y - now.grip.y - (now.fromTray ? 26 : 0))
                if now.moved {
                    held = now
                } else {
                    now.moved = true
                    engine.lift(piece.id)
                    withAnimation(spring) { held = now }
                }
            }
            .onEnded { _ in
                guard let now = held, now.id == piece.id else { return }
                if now.moved {
                    let spot = PuzzleCell(x: Int(((now.corner.x - grid.board.x) / grid.cell).rounded()),
                                          y: Int(((now.corner.y - grid.board.y) / grid.cell).rounded()))
                    place {
                        held = nil
                        engine.put(piece.id, at: spot)
                    }
                } else {
                    held = nil
                    turn(piece.id)
                }
            }
    }

    private func turn(_ id: Int) {
        env.haptics.play(.tap)
        engine.turn(id)
        guard !calm else { return }
        // Drawn already turned; looks as it did a moment ago and swings into place.
        turning = id
        DispatchQueue.main.async { withAnimation(spring) { turning = nil } }
    }

    private func hint() { place { engine.hint() } }

    private func place(_ change: () -> Void) {
        let before = engine.pieces.filter { $0.place != nil }.count
        withAnimation(spring, change)
        let after = engine.pieces.filter { $0.place != nil }.count
        if after > before || engine.isDone {
            env.sound.play(.click)
            env.haptics.play(.tap)
        }
        if engine.isDone, !celebrating { next() }
    }

    private func next() {
        withAnimation(calm ? nil : .easeOut(duration: 0.25)) { celebrating = true }
        env.sound.play(.good)
        Task {
            try? await Task.sleep(for: .milliseconds(1100))
            withAnimation(.easeInOut(duration: calm ? 0.2 : 0.35)) {
                engine = Self.fresh()
                number += 1
                celebrating = false
            }
        }
    }

    /// Where everything lies, for the room there is.
    struct Grid {
        static let edge: CGFloat = 9
        static let trayScale: CGFloat = 0.42

        let cell: CGFloat
        let board: CGPoint
        let size: CGSize

        init(_ size: CGSize) {
            self.size = size
            // The frame, a gap, and two rows of small pieces.
            cell = max(24, min(62, (size.width - 2 * Self.edge) / CGFloat(PuzzleEngine.columns),
                               (size.height - 2 * Self.edge - 12) / (CGFloat(PuzzleEngine.rows) + 3.6)))
            board = CGPoint(x: (size.width - cell * CGFloat(PuzzleEngine.columns)) / 2, y: Self.edge)
        }

        var boardWidth: CGFloat { cell * CGFloat(PuzzleEngine.columns) + 2 * Self.edge }
        var boardHeight: CGFloat { cell * CGFloat(PuzzleEngine.rows) + 2 * Self.edge }

        /// Top left corner of a piece that nobody holds.
        func corner(of piece: PuzzlePiece, among count: Int) -> CGPoint {
            if let place = piece.place {
                return CGPoint(x: board.x + CGFloat(place.x) * cell, y: board.y + CGFloat(place.y) * cell)
            }
            let small = cell * Self.trayScale
            let top = boardHeight + 12, row = (size.height - top) / 2
            // A row that is not full stands in the middle.
            let missing = CGFloat(max(0, 3 * (piece.id / 3 + 1) - count))
            return CGPoint(x: size.width * (CGFloat(piece.id % 3) + 0.5 + missing / 2) / 3 - CGFloat(piece.width) * small / 2,
                           y: top + row * (CGFloat(piece.id / 3) + 0.5) - CGFloat(piece.height) * small / 2)
        }
    }
}

/// Gives the drawing the width of the screen and the height that is left.
struct PuzzleTable<Content: View>: View {
    @Environment(\.miniObjectHeight) private var height
    @ViewBuilder var content: (CGSize) -> Content

    var body: some View {
        GeometryReader { geo in content(geo.size) }
            .frame(height: min(height, 470))
    }
}

/// A piece: its cells, grown together or each on its own.
struct PieceShape: Shape {
    let cells: [PuzzleCell]
    /// Space around the outline; negative makes it bigger, for the finger.
    var gap: CGFloat
    /// Of one cell.
    var radius: CGFloat
    var joined = true

    func path(in rect: CGRect) -> Path {
        let columns = CGFloat((cells.map(\.x).max() ?? 0) + 1)
        let z = rect.width / columns
        var path = Path()
        for cell in cells {
            let right = joined && cells.contains(PuzzleCell(x: cell.x + 1, y: cell.y))
            let below = joined && cells.contains(PuzzleCell(x: cell.x, y: cell.y + 1))
            let box = CGRect(x: rect.minX + CGFloat(cell.x) * z + gap, y: rect.minY + CGFloat(cell.y) * z + gap,
                             width: z - 2 * gap, height: z - 2 * gap)
            path.addRoundedRect(in: box, cornerSize: CGSize(width: z * radius, height: z * radius))
            // Bridges between neighbours, so the piece reads as one.
            if right {
                path.addRect(CGRect(x: box.maxX - z * radius, y: box.minY, width: 2 * z * radius + 2 * gap, height: box.height))
            }
            if below {
                path.addRect(CGRect(x: box.minX, y: box.maxY - z * radius, width: box.width, height: 2 * z * radius + 2 * gap))
            }
        }
        return path
    }
}

/// The finished puzzle, at rest.
struct PuzzleKeepsake: View {
    private static let cells: [[PuzzleCell]] = [
        [PuzzleCell(x: 0, y: 0), PuzzleCell(x: 1, y: 0), PuzzleCell(x: 0, y: 1), PuzzleCell(x: 0, y: 2)],
        [PuzzleCell(x: 2, y: 0), PuzzleCell(x: 1, y: 1), PuzzleCell(x: 2, y: 1)],
        [PuzzleCell(x: 1, y: 2), PuzzleCell(x: 2, y: 2)],
    ]

    var body: some View {
        Canvas { context, size in
            let z = size.width / 3
            for (i, part) in Self.cells.enumerated() {
                // The shape measures from the widest cell of the piece, so give each the width it spans.
                let columns = CGFloat((part.map(\.x).max() ?? 0) + 1)
                let rect = CGRect(x: 0, y: 0, width: columns * z, height: size.height)
                context.fill(PieceShape(cells: part, gap: 1.5, radius: 0.2).path(in: rect), with: .color(MiniPaint.pieces[i]))
                context.fill(PieceShape(cells: part, gap: z * 0.2, radius: 0.16, joined: false).path(in: rect),
                             with: .color(.white.opacity(0.26)))
            }
        }
        .frame(width: 180, height: 180)
    }
}
