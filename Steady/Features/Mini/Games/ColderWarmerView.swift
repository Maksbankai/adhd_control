import SwiftUI

/// 5. Zimniejsze, cieplejsze. To say which of two things is colder they have to be touched, so the hands bring
/// the attention back into the room. Only things that are almost always at hand; no ice, nothing hot.
struct ColderWarmerView: View {
    nonisolated static let things = ["phone", "sleeve", "hair", "shoe", "chair", "table", "floor", "handle", "bottle", "mug", "bag", "window"]
    private static let shown = 8

    private enum Ask: Int { case cold, colder, warm, between }

    private enum Step: Hashable {
        case pick(Int)
        case place(Int)
    }

    struct Stone: Identifiable, Equatable {
        let id = UUID()
        let name: String
        /// 0 cold, 1 warm.
        var warmth: Double
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env

    @State private var step = Step.pick(0)
    @State private var stones: [Stone] = []
    @State private var offset = 0
    @State private var own = ""
    @FocusState private var focused: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .pick(let k): pick(Ask(rawValue: k) ?? .cold)
            case .place(let k): place(Ask(rawValue: k) ?? .cold)
            }
        }
    }

    // MARK: Which thing

    private func pick(_ ask: Ask) -> some View {
        MiniScreen(title: L10n.tr("mini.warm.ask.\(ask.rawValue)"),
                   subtitle: L10n.tr(ask == .cold ? "mini.warm.first" : "mini.warm.what")) {
            VStack(spacing: Spacing.m) {
                ChipLayout {
                    ForEach(offered, id: \.self) { key in
                        let name = L10n.tr("mini.warm.thing.\(key)")
                        Button(name) { choose(name, for: ask) }
                            .buttonStyle(ChipStyle())
                            .accessibilityIdentifier("mini.warm.thing")
                    }
                    Button { offset += Self.shown } label: {
                        HStack(spacing: 6) {
                            Image.solar("restart-linear").resizable().frame(width: 18, height: 18).accessibilityHidden(true)
                            Text(L10n.tr("mini.warm.others"))
                        }
                    }
                    .buttonStyle(ChipStyle())
                    .accessibilityIdentifier("mini.warm.others")
                }
                MiniPaper(placeholder: L10n.tr("mini.warm.own"), text: $own, lines: 1...2, identifier: "mini.warm.own",
                          focused: $focused)
            }
        } footer: {
            if own.trimmed.isEmpty {
                Button(L10n.tr("mini.warm.skip")) { advance(from: ask) }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.warm.skip")
            } else {
                Button(L10n.tr("mini.warm.use")) { choose(String(own.trimmed.prefix(24)), for: ask) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.warm.use")
            }
        }
    }

    /// Eight things not on the scale yet; "others" turns the list.
    private var offered: [String] {
        let left = Self.things.filter { key in !stones.contains { $0.name == L10n.tr("mini.warm.thing.\(key)") } }
        return (0..<min(Self.shown, left.count)).map { left[($0 + offset) % left.count] }
    }

    private func choose(_ name: String, for ask: Ask) {
        focused = false
        own = ""
        env.haptics.play(.tap)
        stones.append(Stone(name: name, warmth: guess(ask)))
        step = .place(ask.rawValue)
    }

    /// A first place for the stone, from the question itself.
    private func guess(_ ask: Ask) -> Double {
        let known = stones.map(\.warmth)
        switch ask {
        case .cold: return 0.35
        case .colder: return max(0.04, (known.min() ?? 0.35) - 0.2)
        case .warm: return 0.85
        case .between: return ((known.min() ?? 0.2) + (known.max() ?? 0.8)) / 2
        }
    }

    // MARK: Where on the scale

    private func place(_ ask: Ask) -> some View {
        MiniScreen(title: L10n.f("mini.warm.where", stones.last?.name ?? ""), subtitle: L10n.tr("mini.warm.hold"), fixed: true) {
            WarmthScale(stones: $stones, current: stones.last?.id) { env.haptics.play(.tap) }
        } footer: {
            Button(L10n.tr(ask == .between ? "common.done" : "mini.warm.have")) { advance(from: ask) }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.warm.next")
        }
    }

    private func advance(from ask: Ask) {
        focused = false
        var next = ask.rawValue + 1
        // "Even colder" needs something cold first, "in between" needs two things.
        if next == Ask.colder.rawValue, stones.isEmpty { next = Ask.warm.rawValue }
        if next > Ask.between.rawValue || (next == Ask.between.rawValue && stones.count < 2) { return finish() }
        step = .pick(next)
    }

    private func finish() {
        let order = stones.sorted { $0.warmth < $1.warmth }
        flow.stones = order
        if let coldest = order.first, let warmest = order.last, order.count > 1 {
            flow.finish(L10n.f("mini.warm.end", coldest.name, warmest.name), L10n.tr("mini.warm.end.sub"))
        } else {
            flow.finish(L10n.tr("mini.warm.none"), L10n.tr("mini.warm.none.sub"))
        }
    }
}

/// From cold at the top to warm at the bottom. Any stone can be moved; the newest one stands out.
struct WarmthScale: View {
    @Binding var stones: [ColderWarmerView.Stone]
    var current: UUID?
    var onDrop: () -> Void = {}

    @Environment(\.miniObjectHeight) private var height
    @State private var grabbed: Double?

    private static let stone: CGFloat = 50

    var body: some View {
        let tall = min(400, height)
        let travel = tall - Self.stone - 48
        ZStack(alignment: .top) {
            Capsule()
                .fill(LinearGradient(colors: [MiniPaint.hex(0x4E9FDB), MiniPaint.hex(0xF6EBDD), MiniPaint.hex(0xF08A4B)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 26)
                .padding(.vertical, 24)
            VStack {
                label("mini.warm.cold")
                Spacer()
                label("mini.warm.warm")
            }
            ForEach(stones) { stone in
                Text(stone.name)
                    .font(TextRole.nunito(.bold, 17, .body))
                    // A stone keeps its size; larger words would leave the screen.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.steady.textPrimary)
                    .padding(.horizontal, Spacing.l)
                    .frame(minWidth: 120, maxWidth: 260, minHeight: Self.stone, maxHeight: Self.stone)
                    .fixedSize(horizontal: true, vertical: false)
                    .background(stone.id == current ? MiniPaint.paper : MiniPaint.paper.opacity(0.82), in: Capsule())
                    .shadow(color: .black.opacity(stone.id == current ? 0.18 : 0.08), radius: stone.id == current ? 12 : 5, y: 4)
                    .contentShape(Capsule())
                    .offset(y: 24 + travel * stone.warmth)
                    .gesture(drag(stone, travel))
                    .zIndex(stone.id == current ? 1 : 0)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(stone.name)
                    .accessibilityValue(L10n.f("mini.warm.value", String(Int((stone.warmth * 100).rounded()))))
                    .accessibilityAdjustableAction { direction in
                        move(stone.id, to: stone.warmth + (direction == .increment ? 0.1 : -0.1))
                    }
                    .accessibilityIdentifier(stone.id == current ? "mini.warm.stone" : "mini.warm.placed")
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: tall)
    }

    private func label(_ key: String) -> some View {
        Text(L10n.tr(key))
            .font(TextRole.nunito(.bold, 15, .subheadline))
            .foregroundStyle(Color.steady.textPrimary)
            .frame(height: 24)
    }

    private func drag(_ stone: ColderWarmerView.Stone, _ travel: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .global)
            .onChanged { value in
                let start = grabbed ?? stone.warmth
                grabbed = start
                move(stone.id, to: start + value.translation.height / travel)
            }
            .onEnded { _ in
                grabbed = nil
                onDrop()
            }
    }

    private func move(_ id: UUID, to warmth: Double) {
        guard let index = stones.firstIndex(where: { $0.id == id }) else { return }
        stones[index].warmth = min(max(warmth, 0), 1)
    }
}

/// The scale with the stones, at rest.
struct ColderWarmerKeepsake: View {
    /// From cold to warm.
    var stones: [ColderWarmerView.Stone] = []

    private nonisolated static let stone: CGFloat = 36
    private nonisolated static let tall: CGFloat = 230

    static var examples: [ColderWarmerView.Stone] {
        zip(["window", "phone", "table", "sleeve"], [0.04, 0.34, 0.6, 0.92]).map {
            ColderWarmerView.Stone(name: L10n.tr("mini.warm.thing.\($0)"), warmth: $1)
        }
    }

    var body: some View {
        let places = Self.places(stones.map(\.warmth))
        ZStack(alignment: .top) {
            Capsule()
                .fill(LinearGradient(colors: [MiniPaint.hex(0x4E9FDB), MiniPaint.hex(0xF6EBDD), MiniPaint.hex(0xF08A4B)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 22)
            ForEach(Array(stones.enumerated()), id: \.element.id) { index, stone in
                Text(stone.name)
                    .font(.custom("Nunito-Bold", fixedSize: 16))
                    .lineLimit(1)
                    .foregroundStyle(Color.steady.textPrimary)
                    .padding(.horizontal, Spacing.m)
                    .frame(minWidth: 92, minHeight: Self.stone, maxHeight: Self.stone)
                    .fixedSize()
                    .background(MiniPaint.paper, in: Capsule())
                    .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
                    .offset(y: places[index])
            }
        }
        .frame(height: Self.tall)
    }

    /// Where each stone lies; things of nearly the same warmth lie next to each other, not on each other.
    nonisolated static func places(_ warmths: [Double]) -> [CGFloat] {
        let room = tall - stone, step = stone + 6
        var places: [CGFloat] = []
        for warmth in warmths {
            places.append(max(room * CGFloat(warmth), (places.last ?? -step) + step))
        }
        // Too many at the warm end: push the row back up.
        var limit = room
        for index in places.indices.reversed() {
            places[index] = min(places[index], limit)
            limit = places[index] - step
        }
        return places
    }
}
