import SwiftUI

/// 17. Po imieniu. Not "what do I feel" but "what does Maks feel": one's own name gives distance almost without
/// effort. With every answer the view rises: the room, the house, the streets.
/// Not for a moment when everything already feels unreal: then back to the hands.
struct ByNameView: View {
    private enum Step: Hashable {
        case name
        case ask(Int)
        case numb
    }

    nonisolated static let questions = ["feel", "need", "do"]
    nonisolated static let answers = [["anger", "fear", "shame", "sadness", "empty"],
                                      ["quiet", "sleep", "someone", "food", "break"],
                                      ["water", "outside", "write", "lie"]]
    private static let zooms = [1.35, 0.62, 0.24]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Environment(\.miniObjectHeight) private var height
    @State private var step = Step.name
    @State private var name = ""
    @State private var picked: [String] = []
    @State private var zoom = 1.6
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .name: askName
            case .ask(let index): ask(index)
            case .numb: numb
            }
        }
        .onAppear {
            name = ProfileStore.current(context).calledName
            if !name.isEmpty { step = .ask(0) }
            rise(to: Self.zooms[0])
        }
    }

    private var town: some View { TownMap(zoom: zoom).frame(height: min(320, height * 0.8)) }

    private func rise(to zoom: Double) {
        withAnimation(calm ? nil : .easeInOut(duration: 1.6)) { self.zoom = zoom }
    }

    private var askName: some View {
        MiniScreen(title: L10n.tr("mini.name.title"), subtitle: L10n.tr("mini.name.sub")) {
            VStack(spacing: Spacing.m) {
                TownMap(zoom: zoom).frame(height: min(220, height * 0.55))
                MiniPaper(placeholder: L10n.tr("mini.name.placeholder"), text: $name, lines: 1...1,
                          identifier: "mini.name.field", focused: $focused)
            }
        } footer: {
            Button(L10n.tr("common.next")) {
                focused = false
                name = String(name.trimmed.prefix(20))
                ProfileStore.current(context).calledName = name
                try? context.save()
                step = .ask(0)
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(name.trimmed.isEmpty)
            .opacity(name.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.name.next")
        }
    }

    private func ask(_ index: Int) -> some View {
        let key = Self.questions[index]
        return MiniScreen(title: L10n.f("mini.name.\(key)", name)) {
            town
        } footer: {
            ChipLayout {
                ForEach(Self.answers[index], id: \.self) { answer in
                    Button(L10n.tr("mini.name.\(key).\(answer)")) { choose(index, answer) }
                        .buttonStyle(ChipStyle())
                        .accessibilityIdentifier("mini.name.\(answer)")
                }
            }
            Button(L10n.tr("mini.name.unreal")) { step = .numb }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.name.unreal")
            if index == 0 {
                Button(L10n.tr("mini.name.change")) { step = .name }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.name.change")
            }
        }
    }

    private func choose(_ index: Int, _ answer: String) {
        guard step == .ask(index) else { return }
        env.haptics.play(.tap)
        if answer == "empty" { return step = .numb }
        picked = Array(picked.prefix(index)) + [L10n.tr("mini.name.\(Self.questions[index]).\(answer)")]
        if index + 1 < Self.questions.count {
            step = .ask(index + 1)
            rise(to: Self.zooms[index + 1])
        } else {
            flow.finish(L10n.f("mini.name.end", name, picked[0], picked[1], picked[2]), L10n.tr("mini.name.end.sub"))
        }
    }

    /// Looking from above would only take the person further away.
    private var numb: some View {
        MiniScreen(title: L10n.tr("mini.name.numb"), subtitle: L10n.tr("mini.name.numb.sub")) {
            ColderWarmerKeepsake(stones: ColderWarmerKeepsake.examples).accessibilityHidden(true)
        } footer: {
            Button(MiniCatalog.game(.colderWarmer).name) { flow.play(.colderWarmer) }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.name.hands")
            Button(L10n.tr("mini.enough")) { flow.showPeopleAndPlan() }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.enough")
        }
    }
}

/// A town from above with one lit head in the middle. `zoom` 1.6: the room; 0.16: the whole quarter.
struct TownMap: View, Animatable {
    var zoom: Double

    var animatableData: Double {
        get { zoom }
        set { zoom = newValue }
    }

    private static let roofs = [0xF28A5F, 0xF6C15B, 0x7FA7E8, 0xE88BB0].map { MiniPaint.hex($0) }

    private static func noise(_ i: Int) -> Double {
        let x = sin(Double(i) * 127.1 + 11.7) * 43_758.5453
        return x - x.rounded(.down)
    }

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: zoom, y: zoom)
            // Only what fits on the picture.
            let reach = 1 + Int(max(size.width, size.height) / 2 / zoom / 300)
            context.fill(Path(CGRect(x: -4000, y: -4000, width: 8000, height: 8000)), with: .color(MiniPaint.hex(0xA9D6A0)))
            for i in -reach...reach {
                for j in -reach...reach where i != 0 || j != 0 {
                    block(&context, i, j)
                }
            }
            for i in -(reach + 1)...reach {
                let at = Double(i) * 300 + 126
                context.fill(Path(CGRect(x: at, y: -4000, width: 48, height: 8000)), with: .color(MiniPaint.hex(0xF4EBDD)))
                context.fill(Path(CGRect(x: -4000, y: at, width: 8000, height: 48)), with: .color(MiniPaint.hex(0xF4EBDD)))
            }
            home(&context)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityHidden(true)
    }

    private func block(_ context: inout GraphicsContext, _ i: Int, _ j: Int) {
        let pick = Self.noise(i * 31 + j * 7 + 400)
        let x = Double(i) * 300, y = Double(j) * 300
        if pick < 0.2 {
            for q in 0..<5 {
                let tree = CGPoint(x: x + (Self.noise(i + q * 3 + j) - 0.5) * 150, y: y + (Self.noise(j + q * 5 + i) - 0.5) * 150)
                context.fill(Self.disc(tree, 28), with: .color(MiniPaint.hex(0x5FAE72)))
            }
        } else {
            context.fill(Self.box(x - 80, y - 66, 160, 132, 14), with: .color(Self.roofs[Int(pick * 40) % Self.roofs.count]))
            context.fill(Path(CGRect(x: x - 80, y: y - 5, width: 160, height: 10)), with: .color(.white.opacity(0.25)))
        }
    }

    /// Close by the roof is open: a room with a bed and a table.
    private func home(_ context: inout GraphicsContext) {
        let near = min(1, max(0, (zoom - 0.7) / 0.3))
        context.fill(Self.box(-84, -70, 168, 140, 14), with: .color(MiniPaint.hex(0xD8653A)))
        if near > 0 {
            var room = context
            room.opacity = near
            room.fill(Self.box(-76, -62, 152, 124, 8), with: .color(MiniPaint.hex(0xF3D9B1)))
            room.fill(Self.box(-66, -52, 56, 84, 8), with: .color(MiniPaint.hex(0x6F8FE0)))
            room.fill(Self.box(-60, -46, 44, 20, 6), with: .color(.white))
            room.fill(Self.box(14, 28, 50, 24, 6), with: .color(MiniPaint.hex(0xA8693C)))
        }
        // Stays visible from far away.
        let size = max(30 - 15 * near, 7 / zoom)
        context.fill(Self.disc(CGPoint(x: 24, y: -6), size), with: .color(MiniPaint.ink))
        context.fill(Self.disc(CGPoint(x: 24, y: -6), size * 0.62), with: .color(MiniPaint.hex(0xFFD166)))
    }

    private static func disc(_ centre: CGPoint, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2))
    }

    private static func box(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius)
    }
}
