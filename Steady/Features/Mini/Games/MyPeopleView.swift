import PhotosUI
import SwiftData
import SwiftUI

/// 13. Moi ludzie. When somebody leaves the room it can feel as if the love left too. Here it can be read again.
/// The album starts empty: no invented people, no invented words.
struct MyPeopleView: View {
    private enum Step: Hashable {
        case look, add
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Query(sort: \Keepsake.createdAt, order: .reverse) private var all: [Keepsake]

    @State private var step = Step.look
    @State private var index = 0
    @State private var isTurned = false
    @State private var confirmDelete = false

    @State private var person = ""
    @State private var words = ""
    @State private var picked: PhotosPickerItem?
    @State private var photo: Data?
    @FocusState private var onPerson: Bool
    @FocusState private var onWords: Bool

    private var shown: [Keepsake] { all.filter { !$0.isHidden } }
    private var hasHidden: Bool { all.contains(where: \.isHidden) }
    private var current: Keepsake? { shown.isEmpty ? nil : shown[index % shown.count] }
    private var calm: Bool { reduceMotion || sensoryMode }

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .look:
                if let current { album(current) } else { empty }
            case .add: add
            }
        }
        .onChange(of: person.trimmed.isEmpty && words.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
    }

    // MARK: Album

    private var empty: some View {
        MiniScreen(title: L10n.tr(hasHidden ? "mini.people.hidden" : "mini.people.empty"),
                   subtitle: L10n.tr("mini.people.empty.sub")) {
            Polaroid(keepsake: nil).frame(height: 260).accessibilityHidden(true)
        } footer: {
            Button(L10n.tr("mini.people.add")) { step = .add }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.people.add")
            if hasHidden {
                showHidden
            } else {
                Button(L10n.tr("mini.talk")) { env.router.present(.crisis(showPersonal: !env.appLock.isLocked)) }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.talk")
            }
        }
    }

    private var showHidden: some View {
        Button(L10n.tr("mini.people.showHidden")) {
            for keepsake in all { keepsake.isHidden = false }
            try? context.save()
            index = 0
        }
        .buttonStyle(MiniLinkStyle())
        .accessibilityIdentifier("mini.people.showHidden")
    }

    private func album(_ keepsake: Keepsake) -> some View {
        MiniScreen(title: L10n.tr(isTurned ? "mini.people.turned" : "mini.people.title"),
                   subtitle: L10n.tr(isTurned ? "mini.people.turned.sub" : "mini.people.sub")) {
            ZStack {
                if shown.count > 1 {
                    ForEach([-5.0, 4], id: \.self) { tilt in
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(MiniPaint.paper)
                            .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                            .aspectRatio(Polaroid.ratio, contentMode: .fit)
                            .rotationEffect(.degrees(tilt))
                    }
                }
                Button(action: turn) { Polaroid(keepsake: keepsake, isTurned: isTurned) }
                    .buttonStyle(PressableStyle())
                    .id(keepsake.id)
                    .transition(calm ? .opacity : .asymmetric(insertion: .opacity, removal: .offset(x: -420).combined(with: .opacity)))
                    .accessibilityLabel(isTurned ? L10n.f("mini.people.words", keepsake.person, keepsake.words)
                                        : L10n.f("mini.people.photo", keepsake.person))
                    .accessibilityHint(L10n.tr("mini.people.sub"))
                    .accessibilityIdentifier("mini.people.photo")
            }
            .frame(height: 320)
        } footer: {
            if shown.count > 1 {
                Button(L10n.tr("mini.people.next"), action: next)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.people.next")
                Button(L10n.tr("mini.enoughHere"), action: finish)
                    .buttonStyle(PillButtonStyle(kind: .ghost))
                    .accessibilityIdentifier("mini.people.enough")
            } else {
                Button(L10n.tr("mini.enoughHere"), action: finish)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.people.enough")
            }
            Menu {
                Button(L10n.tr("mini.people.add")) { step = .add }
                Button(L10n.f("mini.people.hide", keepsake.person)) { hide(keepsake.person) }
                if hasHidden {
                    Button(L10n.tr("mini.people.showHidden")) {
                        for item in all { item.isHidden = false }
                        try? context.save()
                    }
                }
                Button(L10n.tr("mini.people.delete"), role: .destructive) { confirmDelete = true }
            } label: {
                Text(L10n.tr("mini.people.more"))
                    .font(TextRole.nunito(.bold, 16, .callout))
                    .underline(true, color: Color.steady.textPrimary.opacity(0.35))
                    .foregroundStyle(Color.steady.textPrimary)
                    .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("mini.people.more")
        }
        .confirmationDialog(L10n.tr("mini.people.delete.title"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(L10n.tr("common.delete"), role: .destructive) {
                isTurned = false
                context.delete(keepsake)
                try? context.save()
            }
            Button(L10n.tr("common.cancel"), role: .cancel) {}
        }
    }

    private func turn() {
        env.haptics.play(.tap)
        withAnimation(calm ? nil : .spring(response: 0.6, dampingFraction: 0.82)) { isTurned.toggle() }
    }

    private func next() {
        env.haptics.play(.tap)
        withAnimation(calm ? .easeInOut(duration: 0.2) : .easeInOut(duration: 0.4)) {
            isTurned = false
            index = (index + 1) % max(1, shown.count)
        }
    }

    /// One touch, no questions: after a quarrel or a loss a photo should not wait on the way.
    private func hide(_ person: String) {
        for keepsake in all where keepsake.person == person { keepsake.isHidden = true }
        try? context.save()
        isTurned = false
        index = 0
    }

    private func finish() {
        flow.finish(L10n.tr("mini.people.end"), L10n.tr("mini.people.end.sub"))
    }

    // MARK: Add

    private var add: some View {
        let ready = !person.trimmed.isEmpty && !words.trimmed.isEmpty
        return MiniScreen(title: L10n.tr("mini.people.add.title"), subtitle: L10n.tr("mini.people.add.sub")) {
            VStack(spacing: Spacing.s) {
                MiniPaper(placeholder: L10n.tr("mini.people.who"), text: $person, lines: 1...1,
                          identifier: "mini.people.who", focused: $onPerson)
                MiniPaper(placeholder: L10n.tr("mini.people.what"), text: $words, lines: 2...6,
                          identifier: "mini.people.what", focused: $onWords)
                // The system picker shows the library itself: the app only gets the chosen photo.
                PhotosPicker(selection: $picked, matching: .images) {
                    HStack(spacing: Spacing.sm) {
                        if let photo, let image = UIImage(data: photo) {
                            Image(uiImage: image).resizable().scaledToFill().frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .accessibilityHidden(true)
                        }
                        Text(L10n.tr(photo == nil ? "mini.people.pick" : "mini.people.pickOther"))
                    }
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.people.pick")
            }
        } footer: {
            Button(L10n.tr("mini.people.save"), action: save)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(!ready)
                .opacity(ready ? 1 : 0.5)
                .accessibilityIdentifier("mini.people.save")
            Button(L10n.tr("mini.people.back")) { clear() }
                .buttonStyle(MiniLinkStyle())
                .accessibilityIdentifier("mini.people.back")
        }
        .task(id: picked) {
            guard let picked, let data = try? await picked.loadTransferable(type: Data.self) else { return }
            let small = await Task.detached { PhotoShrinker.jpeg(from: data) }.value
            if !Task.isCancelled { photo = small }
        }
    }

    private func save() {
        context.insert(Keepsake(person: String(person.trimmed.prefix(40)), words: String(words.trimmed.prefix(400)), photo: photo))
        try? context.save()
        index = 0
        isTurned = false
        clear()
    }

    private func clear() {
        onPerson = false
        onWords = false
        person = ""
        words = ""
        photo = nil
        picked = nil
        step = .look
    }
}

/// A photo with somebody's words on the back.
struct Polaroid: View {
    static let ratio: CGFloat = 0.84

    let keepsake: Keepsake?
    var isTurned = false

    var body: some View {
        ZStack {
            front.opacity(isTurned ? 0 : 1)
            back.opacity(isTurned ? 1 : 0).rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        // The side that looks away disappears in the middle of the turn, not at its end.
        .animation(.linear(duration: 0.01).delay(0.14), value: isTurned)
        .background(MiniPaint.paper, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .aspectRatio(Self.ratio, contentMode: .fit)
        .rotation3DEffect(.degrees(isTurned ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
        .privacySensitive()
    }

    private var front: some View {
        VStack(spacing: 10) {
            Color.clear
                .overlay {
                    if let data = keepsake?.photo, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        MiniPaint.hex(0xF2C79B)
                            .overlay {
                                Image.solar("user-heart-bold-duotone")
                                    .resizable()
                                    .frame(width: 92, height: 92)
                                    .foregroundStyle(MiniPaint.hex(0x7A4632))
                            }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            Text(keepsake?.person ?? " ")
                .font(TextRole.pally(.bold, 20, .title3))
                .foregroundStyle(MiniPaint.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(14)
    }

    private var back: some View {
        Text(keepsake?.words ?? "")
            .font(TextRole.pally(.medium, 24, .title2))
            .foregroundStyle(MiniPaint.ink)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.4)
            .padding(22)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
