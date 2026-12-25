import SwiftUI

/// 36. Zapukaj. Months of silence, and shame about it. The boxes in front of the door stand on the person's own side:
/// they go away one by one, then three knocks and a short message with no explaining.
/// Not when the other one asked for silence, or is not safe to be around.
struct KnockView: View {
    private enum Stage { case ask, shut, boxes, knock, waiting, open }

    nonisolated static let boxes = 3
    nonisolated static let messages = 3
    nonisolated static let knocks = 3

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode

    @State private var stage = Stage.ask
    @State private var gone: [Int] = []
    @State private var held: Int?
    @State private var drag = CGSize.zero
    @State private var knocked = 0
    @State private var message = 0

    private static let places = [CGRect(x: 36, y: 268, width: 156, height: 122), CGRect(x: 186, y: 284, width: 146, height: 106),
                                 CGRect(x: 96, y: 166, width: 160, height: 106)]
    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        // The door stays; the words and the buttons change.
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            MiniBoard(size: CGSize(width: 360, height: 420), reserve: stage == .open ? 110 : stage == .ask ? 20 : 0) {
                DoorFrame(isOpen: stage == .open)
                door
                if stage == .boxes {
                    ForEach(0..<Self.boxes, id: \.self) { index in if !gone.contains(index) { box(index) } }
                }
            }
        } footer: {
            footer
        }
        .onAppear { env.sound.prepare() }
        .task(id: stage) {
            guard stage == .waiting else { return }
            try? await Task.sleep(for: .seconds(calm ? 0.3 : 0.9))
            guard !Task.isCancelled else { return }
            env.sound.play(.good)
            withAnimation(calm ? nil : .easeInOut(duration: 1)) { stage = .open }
        }
    }

    private var title: String {
        switch stage {
        case .ask: return L10n.tr("mini.knock.title")
        case .shut: return L10n.tr("mini.knock.shut")
        case .boxes: return L10n.tr("mini.knock.boxes")
        case .knock, .waiting: return L10n.tr("mini.knock.knock")
        case .open: return L10n.tr("mini.knock.open")
        }
    }

    private var subtitle: String? {
        switch stage {
        case .ask: return L10n.tr("mini.knock.title.sub")
        case .shut: return L10n.tr("mini.knock.shut.sub")
        case .boxes: return gone.last.map { L10n.tr("mini.knock.box.\($0).answer") } ?? L10n.tr("mini.knock.boxes.sub")
        case .knock, .waiting: return gone.last.map { L10n.tr("mini.knock.box.\($0).answer") }
        case .open: return L10n.tr("mini.knock.open.sub")
        }
    }

    @ViewBuilder private var footer: some View {
        switch stage {
        case .ask:
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Spacing.s)) : AnyLayout(HStackLayout(spacing: Spacing.s))
            layout {
                Button(L10n.tr("mini.no")) { stage = .boxes }
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.knock.no")
                Button(L10n.tr("mini.yes")) { stage = .shut }
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .accessibilityIdentifier("mini.knock.yes")
            }
            Button(L10n.tr("mini.knock.unsafe")) { stage = .shut }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.knock.unsafe")
        case .shut:
            Button(L10n.tr("mini.knock.fine")) {
                flow.finish(L10n.tr("mini.knock.end.shut"), L10n.tr("mini.knock.end.shut.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.knock.fine")
            HarmLink()
        case .boxes:
            Button(L10n.tr("mini.knock.push")) {
                if let next = [2, 1, 0].first(where: { !gone.contains($0) }) { push(next, to: next == 1 ? 1 : -1) }
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.knock.push")
        case .knock, .waiting:
            Button(L10n.tr("mini.knock.tap"), action: knock)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(stage == .waiting)
                .accessibilityIdentifier("mini.knock.tap")
        case .open:
            Text(L10n.tr("mini.knock.message.\(message)"))
                .font(TextRole.nunito(.bold, 19, .body))
                .foregroundStyle(MiniPaint.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(.white, in: UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 6,
                                                               bottomTrailingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .contentTransition(.opacity)
                .accessibilityIdentifier("mini.knock.message")
            Button(L10n.tr("mini.copy")) {
                MiniClipboard.copy(L10n.tr("mini.knock.message.\(message)"))
                flow.finish(L10n.tr("mini.knock.end"), L10n.tr("mini.knock.end.sub"))
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.knock.copy")
            Button(L10n.tr("mini.knock.other")) {
                withAnimation(calm ? nil : .easeInOut(duration: 0.25)) { message = (message + 1) % Self.messages }
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.knock.other")
        }
    }

    // MARK: Door

    private var door: some View {
        Button(action: knock) { DoorLeaf() }
            .buttonStyle(.plain)
            .keyframeAnimator(initialValue: 0.0, trigger: knocked) { content, shift in
                content.offset(x: shift)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(calm ? 0 : 3, duration: 0.04)
                    CubicKeyframe(calm ? 0 : -2, duration: 0.05)
                    SpringKeyframe(0, duration: 0.12)
                }
            }
            // Opens into the room behind it.
            .rotation3DEffect(.degrees(stage == .open ? 62 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.4)
            .offset(x: 92, y: 22)
            .allowsHitTesting(stage == .knock)
            .accessibilityHidden(true)
    }

    private func knock() {
        guard stage == .knock else { return }
        knocked += 1
        env.haptics.play(.firm)
        env.sound.play(.thump)
        if knocked == Self.knocks { stage = .waiting }
    }

    // MARK: Boxes

    private func box(_ index: Int) -> some View {
        let place = Self.places[index], isHeld = held == index
        return BoxDrawing(words: L10n.tr("mini.knock.box.\(index)"))
            .frame(width: place.width, height: place.height)
            .contentShape(Rectangle())
            .rotationEffect(.degrees(isHeld ? Double(drag.width) / 26 : 0))
            .offset(x: place.minX + (isHeld ? drag.width : 0), y: place.minY + (isHeld ? drag.height : 0))
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(MiniBoardSpace.name))
                .onChanged { value in
                    guard held == nil || held == index else { return }
                    held = index
                    withAnimation(calm ? nil : .interactiveSpring(response: 0.25, dampingFraction: 0.85)) {
                        drag = CGSize(width: value.translation.width * 0.9, height: min(8, value.translation.height * 0.6))
                    }
                }
                .onEnded { value in
                    guard held == index else { return }
                    if abs(value.translation.width) > 62 {
                        push(index, to: value.translation.width > 0 ? 1 : -1)
                    } else {
                        withAnimation(calm ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { drag = .zero }
                        held = nil
                    }
                })
            .transition(calm ? .opacity : .asymmetric(insertion: .identity, removal: .opacity))
            .zIndex(isHeld ? 1 : 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.tr("mini.knock.box.\(index)"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { push(index, to: 1) }
            .accessibilityIdentifier("mini.knock.box.\(index)")
    }

    private func push(_ index: Int, to side: CGFloat) {
        guard stage == .boxes, !gone.contains(index) else { return }
        held = index
        env.sound.play(.cut)
        env.haptics.play(.beat)
        withAnimation(calm ? .easeInOut(duration: 0.2) : .easeOut(duration: 0.45)) {
            if !calm { drag = CGSize(width: side * 320, height: 0) }
            gone.append(index)
        } completion: {
            if held == index {
                held = nil
                drag = .zero
            }
        }
        if gone.count == Self.boxes { stage = .knock }
    }
}

/// The room behind the door, lit when it opens.
private struct DoorFrame: View {
    let isOpen: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Path(svg: "M92 380L20 412H340L268 380Z").fill(MiniPaint.hex(0xFFE7A6)).opacity(isOpen ? 0.9 : 0)
            RoundedRectangle(cornerRadius: 10).fill(MiniPaint.hex(0xA8683E)).frame(width: 204, height: 372).offset(x: 78, y: 8)
            Rectangle().fill(MiniPaint.hex(0xFFE7A6)).frame(width: 176, height: 358).offset(x: 92, y: 22)
            Circle().fill(MiniPaint.hex(0xFFF6D8)).frame(width: 120, height: 120).offset(x: 120, y: 90)
        }
        .accessibilityHidden(true)
    }
}

private struct DoorLeaf: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(MiniPaint.hex(0x2F7F8C))
            Group {
                RoundedRectangle(cornerRadius: 6).frame(width: 56, height: 130).offset(x: 22, y: 24)
                RoundedRectangle(cornerRadius: 6).frame(width: 56, height: 130).offset(x: 98, y: 24)
                RoundedRectangle(cornerRadius: 6).frame(width: 132, height: 150).offset(x: 22, y: 180)
            }
            .foregroundStyle(MiniPaint.hex(0x256A76))
            Circle().fill(MiniPaint.hex(0xFFC93C)).frame(width: 18, height: 18).offset(x: 147, y: 158)
        }
        .frame(width: 176, height: 358)
        .contentShape(Rectangle())
    }
}

private struct BoxDrawing: View {
    let words: String

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 5).fill(MiniPaint.hex(0xD9A66B))
                UnevenRoundedRectangle(topLeadingRadius: 5, topTrailingRadius: 5).fill(MiniPaint.hex(0xC48E52)).frame(height: 24)
                Rectangle().fill(MiniPaint.hex(0xEBC793)).frame(width: 26, height: size.height * 0.24)
                RoundedRectangle(cornerRadius: 5).strokeBorder(MiniPaint.hex(0xA9743A), lineWidth: 2)
                Text(words)
                    .font(.custom("Nunito-Bold", fixedSize: 16))
                    .foregroundStyle(MiniPaint.hex(0x3D2A12))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
                    .frame(width: size.width, height: size.height * 0.72, alignment: .center)
                    .offset(y: size.height * 0.27)
            }
        }
    }
}

struct KnockKeepsake: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            DoorFrame(isOpen: true)
            DoorLeaf()
                .rotation3DEffect(.degrees(62), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.4)
                .offset(x: 92, y: 22)
        }
        .frame(width: 360, height: 420, alignment: .topLeading)
        .scaleEffect(0.58)
        .frame(width: 210, height: 244)
    }
}
