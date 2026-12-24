import SwiftUI

/// 8. Ja za tydzień. A decision made now is looked at from one good, concrete moment of the coming week.
/// Only pleasant scenes: neutral ones did not help in the studies.
struct WeekAheadView: View {
    private enum Step: Hashable {
        case what, small, place, time, sound, wish, decide, waiting, back
    }

    nonisolated static let plans = ["coffee", "evening", "walk", "dinner"]
    nonisolated static let smallThings = ["shower", "song", "tea", "message"]
    nonisolated static let sounds = ["laughter", "quiet", "music", "wind"]
    nonisolated static let wishes = ["buy", "quit", "write", "erase"]

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @State private var step: Step
    @State private var card: Postcard
    @State private var own = ""
    @State private var itemID: UUID?
    @State private var dueAt: Date
    @FocusState private var focused: Bool

    /// With `item`: the postcard comes back.
    init(item: ReturnItem?) {
        _itemID = State(initialValue: item?.id)
        _dueAt = State(initialValue: item?.dueAt ?? Date())
        _card = State(initialValue: item.flatMap { Postcard(stored: $0.text) } ?? Postcard())
        _step = State(initialValue: item == nil ? .what : .back)
    }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .what:
                ask("what", Self.plans, own: "mini.week.own", next: .place) { card.what = $0 }
            case .small:
                ask("small", Self.smallThings, own: "mini.week.own", next: .place) { card.what = $0 }
            case .place: place
            case .time: time
            case .sound:
                ask("sound", Self.sounds, own: nil, next: .wish) { card.sound = $0 }
            case .wish:
                ask("wish", Self.wishes, own: "mini.week.wish.own", next: .decide) { card.wish = $0 }
            case .decide: decide
            case .waiting: waiting
            case .back: back
            }
        }
        .onAppear { if itemID != nil { env.reminders.clearDelivered() } }
    }

    private var picture: some View { PostcardView(card: card).frame(height: 250) }

    // MARK: Questions

    private func ask(_ key: String, _ options: [String], own placeholder: String?, next: Step,
                     _ save: @escaping (String) -> Void) -> some View {
        MiniScreen(title: L10n.tr("mini.week.\(key)"), subtitle: L10n.tr("mini.week.\(key).sub")) {
            picture
        } footer: {
            ChipLayout {
                ForEach(options, id: \.self) { option in
                    let words = L10n.tr("mini.week.\(key).\(option)")
                    Button(words) { choose(words, next, save) }
                        .buttonStyle(ChipStyle())
                        .accessibilityIdentifier("mini.week.\(option)")
                }
            }
            if let placeholder {
                MiniPaper(placeholder: L10n.tr(placeholder), text: $own, lines: 1...2, identifier: "mini.week.own",
                          focused: $focused)
            }
            if !own.trimmed.isEmpty {
                Button(L10n.tr("common.next")) { useOwn(next, save) }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.week.next")
            } else if key == "what" {
                Button(L10n.tr("mini.week.nothing")) { step = .small }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.week.nothing")
            }
        }
    }

    private func useOwn(_ next: Step, _ save: (String) -> Void) {
        // Putting off for a week is not an answer to a wish to hurt oneself.
        if WordGuard.check(own) == .danger {
            hideKeyboard()
            env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
        } else {
            choose(String(own.trimmed.prefix(40)), next, save)
        }
    }

    private func choose(_ words: String, _ next: Step, _ save: (String) -> Void) {
        focused = false
        env.haptics.play(.tap)
        save(words)
        own = ""
        step = next
    }

    private var place: some View {
        MiniScreen(title: L10n.tr("mini.week.place")) {
            picture
        } footer: {
            ChipLayout {
                ForEach(Postcard.Place.allCases, id: \.self) { place in
                    Button(L10n.tr("mini.week.place.\(place.rawValue)")) {
                        env.haptics.play(.tap)
                        card.place = place
                        step = .time
                    }
                    .buttonStyle(ChipStyle())
                    .accessibilityIdentifier("mini.week.\(place.rawValue)")
                }
            }
        }
    }

    private var time: some View {
        MiniScreen(title: L10n.tr("mini.week.time")) {
            picture
        } footer: {
            ChipLayout {
                ForEach([false, true], id: \.self) { isEvening in
                    Button(L10n.tr(isEvening ? "mini.week.time.evening" : "mini.week.time.day")) {
                        env.haptics.play(.tap)
                        card.isEvening = isEvening
                        step = .sound
                    }
                    .buttonStyle(ChipStyle())
                    .accessibilityIdentifier(isEvening ? "mini.week.time.evening" : "mini.week.time.day")
                }
            }
        }
    }

    // MARK: The decision

    private var decide: some View {
        MiniScreen(title: L10n.f("mini.week.decide", card.wish), subtitle: L10n.tr("mini.week.decide.sub")) {
            picture
        } footer: {
            answer("mini.week.yes") { finish("yes") }
            answer("mini.week.later") { later() }
            answer("mini.week.no") { finish("no") }
        }
    }

    private var back: some View {
        MiniScreen(title: L10n.f("mini.week.back", card.wish), subtitle: L10n.tr("mini.week.back.sub")) {
            picture
        } footer: {
            answer("mini.week.yes") { finish("yes") }
            answer("mini.week.no") { finish("no") }
        }
    }

    private func answer(_ key: String, _ action: @escaping () -> Void) -> some View {
        Button(L10n.tr(key), action: action)
            .buttonStyle(MiniRowStyle())
            .accessibilityIdentifier(key)
    }

    private func finish(_ end: String) {
        if itemID != nil {
            MiniStore.forget(itemID, context)
            env.reminders.sync(context)
            itemID = nil
        }
        flow.finish(L10n.tr("mini.week.end.\(end)"), L10n.tr("mini.week.end.\(end).sub"), asks: false)
    }

    private func later() {
        dueAt = Date().addingTimeInterval(Postcard.week)
        itemID = MiniStore.putAside(itemID, .weekAhead, text: card.stored, dueAt: dueAt, context)
        flow.itemID = itemID
        step = .waiting
    }

    private var waiting: some View {
        MiniScreen(title: L10n.tr("mini.week.waiting"), subtitle: L10n.f("mini.week.waiting.sub", MiniTime.when(dueAt))) {
            picture
        } footer: {
            if let itemID { ReminderFooter(itemID: itemID, dueAt: dueAt) { env.closeMini() } }
        }
    }
}

/// The postcard fills in with every answer.
struct PostcardView: View {
    var card = Postcard()

    private static let size = CGSize(width: 306, height: 212)
    private static let homeWalls = "M96 206v-66l60-46 60 46v66z"
    private static let homeRoof = "M84 146l72-56 72 56"
    private static let farTrees = "M70 206l34-96 34 96zM150 206l44-128 44 128z"
    private static let nearTrees = "M108 206l32-84 32 84zM222 206l28-76 28 76z"
    private static let cityBlocks = "M50 206v-80h44v-36h40v62h34v-92h46v60h40v86z"
    private static let cityWindows = "M62 140h10v12H62zM106 104h10v12h-10zM106 130h10v12h-10zM182 78h10v12h-10zM196 104h10v12h-10zM228 136h10v12h-10z"
    private static let sea = "M0 150h320v70H0z"
    private static let waves = "M20 172q16-10 32 0q16 10 32 0q16-10 32 0M150 190q16-10 32 0q16 10 32 0q16-10 32 0"
    private static let sail = "M150 150V84l46 56h-46z"
    private static let hull = "M128 152h76l-12 18h-52z"
    private static let hills = "M0 200q80-24 160-6q80 18 160-8v30H0z"

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let scale = geo.size.width / Self.size.width
                scene
                    .frame(width: Self.size.width, height: Self.size.height)
                    .scaleEffect(scale, anchor: .topLeading)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .clipped()
            }
            .aspectRatio(Self.size, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            Text(caption)
                .font(.custom("Pally-Medium", fixedSize: 17))
                .foregroundStyle(MiniPaint.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .privacySensitive()
                .frame(maxWidth: .infinity)
                .frame(height: 44)
        }
        .padding(12)
        .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
        .aspectRatio(1.1, contentMode: .fit)
        .rotationEffect(.degrees(-2))
        .calmAnimation(Motion.gentle, value: card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption.isEmpty ? L10n.tr("mini.week.card") : caption)
        .accessibilityIdentifier("mini.week.card")
    }

    private var caption: String {
        guard let sound = card.sound else { return card.what }
        return L10n.f("mini.week.caption", card.what, sound)
    }

    private var scene: some View {
        ZStack(alignment: .topLeading) {
            MiniPaint.hex(card.isEvening ? 0x3B2F73 : 0x8FD3F4)
            Circle()
                .fill(MiniPaint.hex(card.isEvening ? 0xFFF1C4 : 0xFFD34D))
                .frame(width: card.isEvening ? 40 : 56, height: card.isEvening ? 40 : 56)
                .position(x: card.isEvening ? 250 : 62, y: 52)
            if card.isEvening {
                ForEach([CGPoint(x: 40, y: 30), CGPoint(x: 92, y: 62), CGPoint(x: 130, y: 24), CGPoint(x: 176, y: 50),
                         CGPoint(x: 206, y: 20)], id: \.x) { star in
                    Circle().fill(.white).frame(width: 4, height: 4).position(star)
                }
            }
            if card.place != .water {
                shape(Self.hills, card.isEvening ? 0x2A4A57 : 0xA5D66F)
            }
            switch card.place {
            case .home:
                shape(Self.homeWalls, 0xE86A4A)
                Path(svg: Self.homeRoof)
                    .stroke(MiniPaint.hex(0x7A2F2A), style: StrokeStyle(lineWidth: 13, lineCap: .round, lineJoin: .round))
                shape("M140 156h34v50h-34z", 0x7A2F2A)
                shape("M186 150h20v22h-20z", 0xFFE58A)
            case .forest:
                shape(Self.farTrees, 0x1F7A5A)
                shape(Self.nearTrees, 0x2F9E70)
            case .city:
                shape(Self.cityBlocks, 0x5A4B9A)
                shape(Self.cityWindows, 0xFFE58A)
            case .water:
                shape(Self.sea, 0x2C7FC4)
                Path(svg: Self.waves).stroke(MiniPaint.hex(0xBFE3FA), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                shape(Self.sail, 0xFFFFFF)
                shape(Self.hull, 0xE86A4A)
            case nil:
                EmptyView()
            }
        }
    }

    private func shape(_ path: String, _ colour: UInt32) -> some View {
        Path(svg: path).fill(MiniPaint.hex(colour))
    }
}
