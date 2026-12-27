import SwiftData
import SwiftUI
import UIKit

/// The mini activities, drawn over the tabs: close, favourite and SOS always stay in the same place,
/// everything below them belongs to the current step.
struct MiniHost: View {
    let flow: MiniFlow

    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var confirmClose = false
    @State private var savedHint = 0

    private var paused: Bool { scenePhase != .active || env.router.cover != nil || flow.help != nil }

    var body: some View {
        ZStack {
            backdrop
            endingPearl
            MiniSteps(step: stepKey) { _ in
                phaseView
                    // Steps of a game animate inside it; here only whole phases change.
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .opacity(flow.help == nil ? 1 : 0)
            .allowsHitTesting(flow.help == nil)
            .accessibilityHidden(flow.help != nil)
            if let help = flow.help {
                MiniHelpView(help: help) { flow.help = nil }
                    .transition(.opacity)
            }
        }
        .calmAnimation(Motion.gentle, value: flow.help)
        .overlay(alignment: .topLeading) { feedbackCount }
        // Its dark digits cannot be read on the night sky, and nobody needs the hour there.
        .statusBarHidden(flow.isNight)
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .environment(flow)
        .environment(\.miniPaused, paused)
        .environment(\.miniInk, flow.isNight ? MiniPaint.moonlight : Color.steady.textPrimary)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
        .confirmationDialog(L10n.tr("mini.close.title"), isPresented: $confirmClose, titleVisibility: .visible) {
            Button(L10n.tr("mini.close.confirm"), role: .destructive) { leave() }
                .accessibilityIdentifier("mini.close.confirm")
            Button(L10n.tr("mini.close.stay"), role: .cancel) {}
        }
        .task { await env.reminders.refreshPermission() }
        .onDisappear { env.sound.stop() }
    }

    /// The last pearl lies exactly where the one on Start does. The rest of this screen shrinks away around it
    /// and the buttons of Start fly in; the pearl itself never moves.
    @ViewBuilder private var endingPearl: some View {
        if flow.phase == .ending, let place = env.router.pearlBelow {
            GeometryReader { geo in
                let frame = geo.frame(in: .global)
                PearlView(size: place.size)
                    // Only UI tests look for its place, without the floating; VoiceOver has nothing to say about it.
                    .overlay {
                        Color.clear
                            .accessibilityElement()
                            .accessibilityHidden(!env.launch.countsFeedback)
                            .accessibilityIdentifier("test.endingPearl")
                    }
                    .position(x: place.center.x - frame.minX, y: place.center.y - frame.minY)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }

    /// Only for UI tests: a switch has to silence the phone, not just change its picture.
    @ViewBuilder private var feedbackCount: some View {
        if env.launch.countsFeedback, let sound = env.sound as? NoopMiniSound, let haptics = env.haptics as? NoopHaptics {
            TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                Text(verbatim: "\(sound.played),\(haptics.played.count)")
                    .font(.caption2)
                    .opacity(0.02)
                    .accessibilityIdentifier("test.feedback")
            }
            .allowsHitTesting(false)
        }
    }

    /// `round` makes "once more" a new screen.
    private var stepKey: String {
        switch flow.phase {
        case .draw: return "draw"
        case .playing(let id): return "play-\(id.rawValue)-\(flow.round)"
        case .result: return "result"
        case .other: return "other-\(flow.otherLook)"
        case .hard: return "hard"
        case .ending: return "ending"
        }
    }

    @ViewBuilder
    private var phaseView: some View {
        switch flow.phase {
        case .draw:
            MiniDrawView()
        case .playing(let id):
            switch id {
            case .slowerRhythm: SlowerRhythmView()
            case .puzzle: PuzzleView()
            case .humming: HummingView()
            case .quietRoom: QuietRoomView()
            case .colderWarmer: ColderWarmerView()
            case .waitingRoom: WaitingRoomView(item: waitingItem)
            case .extraWeight: ExtraWeightView()
            case .weekAhead: WeekAheadView(item: waitingItem)
            case .noReply: NoReplyView(item: waitingItem)
            case .camera: CameraView()
            case .twoTruths: TwoTruthsView()
            case .myPeople: MyPeopleView()
            case .oneSentence: OneSentenceView()
            case .repair: RepairView(item: waitingItem)
            case .makesSense: MakesSenseView()
            case .voiceNote: VoiceNoteView()
            case .byName: ByNameView()
            case .worryBox: WorryBoxView(item: waitingItem)
            case .justSound: JustSoundView()
            case .tomorrow: TomorrowView(item: waitingItem)
            case .cutting: CuttingView(item: waitingItem, task: flow.task)
            case .onlyOne: OnlyOneView(item: waitingItem)
            case .howLong: HowLongView(item: waitingItem)
            case .bookmark: BookmarkView(item: waitingItem)
            case .rehearsal: RehearsalView()
            case .exactWord: ExactWordView()
            case .stayGood: StayGoodView()
            case .niceGuess: NiceGuessView(item: waitingItem)
            case .spotlight: SpotlightView()
            case .secondHalf: SecondHalfView()
            case .sieve: SieveView()
            case .hanger: HangerView()
            case .knock: KnockView()
            case .doorChain: DoorChainView()
            case .thread: ThreadView()
            }
        case .result(let id, let title, let subtitle, let asks):
            MiniResultView(game: id, title: title, subtitle: subtitle, asks: asks, onClose: leave)
        case .other(let worse):
            MiniOtherView(worse: worse, look: flow.otherLook, onClose: leave)
        case .hard:
            MiniHardView(onClose: leave)
        case .ending:
            MiniEndingView(onClose: leave)
        }
    }

    private var waitingItem: ReturnItem? { flow.itemID.flatMap { MiniStore.item($0, context) } }

    // MARK: Background

    private var backdrop: some View {
        ZStack {
            LinearGradient(colors: colours, startPoint: UnitPoint(x: 0.4, y: 0), endPoint: UnitPoint(x: 0.6, y: 1))
            LinearGradient(colors: [MiniPaint.coolTop, MiniPaint.coolBottom], startPoint: .top, endPoint: .bottom)
                .opacity(flow.cooling)
                .calmAnimation(.linear(duration: 0.8), value: flow.cooling)
            LinearGradient(colors: [MiniPaint.nightTop, MiniPaint.nightBottom], startPoint: .top, endPoint: .bottom)
                .opacity(flow.isNight ? 1 : 0)
                .calmAnimation(.easeInOut(duration: 0.8), value: flow.isNight)
        }
        .ignoresSafeArea()
        .calmAnimation(Motion.gentle, value: stepKey)
    }

    private var colours: [Color] {
        if let id = flow.current {
            let pair = MiniCatalog.game(id).colours
            return [MiniPaint.hex(pair.top), MiniPaint.hex(pair.bottom)]
        }
        return [Color.steady.stageFrom, Color.steady.stageTo]
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: Spacing.s) {
            Button(action: close) {
                roundIcon("close-linear", size: 18)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(L10n.tr("common.close"))
            .accessibilityIdentifier("mini.close")
            Spacer(minLength: 0)
            if savedHint > 0 { savedNote }
            if let game = flow.current {
                FavouriteHeart(game: game) { added in savedHint = added ? savedHint + 1 : 0 }
            }
            DangerToolbarItem(identifier: "mini.inDanger") {
                env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
            }
        }
        .padding(.horizontal, Spacing.margin)
        .padding(.top, Spacing.s)
        .background { veil }
        .calmAnimation(.spring(response: 0.35, dampingFraction: 0.8), value: savedHint)
    }

    /// Very large text scrolls: under the buttons it fades into the sky. Usual text does not scroll, and there
    /// things may fly all the way up.
    @ViewBuilder private var veil: some View {
        if typeSize.isAccessibilitySize {
            let sky = flow.isNight ? MiniPaint.nightTop : flow.cooling > 0.5 ? MiniPaint.coolTop : colours[0]
            LinearGradient(stops: [.init(color: sky, location: 0), .init(color: sky, location: 0.88), .init(color: sky.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .padding(.bottom, -Spacing.sm)
                .ignoresSafeArea(edges: .top)
                .calmAnimation(.easeInOut(duration: 0.8), value: sky)
                .calmAnimation(Motion.gentle, value: stepKey)
                .allowsHitTesting(false)
        }
    }

    /// Next to the heart, inside the bar, so it never covers the title below.
    private var savedNote: some View {
        Text(L10n.tr("mini.favourite.saved"))
            .font(TextRole.nunito(.bold, 14, .footnote))
            .foregroundStyle(Color.steady.textPrimary)
            .multilineTextAlignment(.trailing)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(maxHeight: HitTarget.minimum)
            .transition(.scale(scale: 0.4, anchor: .trailing).combined(with: .opacity))
            .allowsHitTesting(false)
            .task(id: savedHint) {
                AccessibilityNotification.Announcement(L10n.tr("mini.favourite.saved")).post()
                try? await Task.sleep(for: .seconds(2.2))
                if !Task.isCancelled { savedHint = 0 }
            }
    }

    private func close() {
        if flow.draftAtRisk { confirmClose = true } else { leave() }
    }

    private func leave() {
        flow.draftAtRisk = false
        env.closeMini()
    }
}

/// 44 pt white circle with a Solar icon.
@MainActor
func roundIcon(_ name: String, size: CGFloat = 20) -> some View {
    Image.solar(name)
        .resizable()
        .frame(width: size, height: size)
        .foregroundStyle(Color.steady.textPrimary)
        .frame(width: HitTarget.minimum, height: HitTarget.minimum)
        .background(Color.steady.surfacePrimary, in: Circle())
        .contentShape(Circle())
}

/// Adds the activity to favourites, or takes it out.
struct FavouriteHeart: View {
    let game: MiniGameID
    var onChange: (Bool) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @Query private var states: [MiniState]
    @State private var beats = 0

    private var isOn: Bool { MiniStore.favourites(in: states).contains(game) }

    var body: some View {
        Button {
            let added = !isOn
            MiniStore.toggleFavourite(game, context)
            if added && !reduceMotion && !sensoryMode { beats += 1 }
            onChange(added)
        } label: {
            Image.solar(isOn ? "heart-bold" : "heart-linear")
                .resizable()
                .frame(width: 22, height: 22)
                .foregroundStyle(isOn ? Color.steady.accentStrong : Color.steady.textPrimary)
                .keyframeAnimator(initialValue: 1.0, trigger: beats) { content, scale in
                    content.scaleEffect(scale)
                } keyframes: { _ in
                    KeyframeTrack {
                        CubicKeyframe(1.35, duration: 0.14)
                        CubicKeyframe(0.92, duration: 0.14)
                        SpringKeyframe(1.0, duration: 0.3)
                    }
                }
                .frame(width: HitTarget.minimum, height: HitTarget.minimum)
                .background(Color.steady.surfacePrimary, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityLabel(L10n.tr(isOn ? "mini.favourite.remove" : "mini.favourite.add"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("mini.favourite")
    }
}

/// The opened pearl: a situation in the person's words. "It's about me" starts what helps in it.
struct MiniDrawView: View {
    @Environment(MiniFlow.self) private var flow
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var turns = 0

    private var calm: Bool { reduceMotion || sensoryMode }
    private var game: MiniGame? { flow.offered.map(MiniCatalog.game) }

    var body: some View {
        MiniScreen(title: L10n.tr("mini.draw.title")) {
            VStack(spacing: Spacing.m) {
                if typeSize.isAccessibilitySize {
                    PearlView(size: 90)
                    situation
                } else {
                    PearlView(size: 280)
                        .keyframeAnimator(initialValue: 1.0, trigger: turns) { content, scale in
                            content.scaleEffect(scale)
                        } keyframes: { _ in
                            KeyframeTrack {
                                CubicKeyframe(0.93, duration: 0.16)
                                SpringKeyframe(1.0, duration: 0.5, spring: .bouncy)
                            }
                        }
                        .overlay { situation.frame(width: 214, height: 200) }
                }
                if let game {
                    Text(L10n.f("mini.draw.meta", game.name, game.duration))
                        .font(TextRole.nunito(.bold, 15, .subheadline))
                        .foregroundStyle(Color.steady.textPrimary.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)
                }
            }
        } footer: {
            Button(L10n.tr("mini.draw.me")) { flow.accept() }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.draw.me")
            if flow.canDrawAnother {
                Button(L10n.tr("mini.draw.other")) {
                    if !calm { turns += 1 }
                    withAnimation(calm ? nil : .easeInOut(duration: 0.35)) { flow.drawAnother() }
                }
                .buttonStyle(PillButtonStyle(kind: .ghost))
                .accessibilityIdentifier("mini.draw.other")
            }
            if !flow.isStrongOnly {
                Button(L10n.tr("mini.draw.strong")) { flow.playStrong() }
                    .buttonStyle(MiniLinkStyle())
                    .accessibilityIdentifier("mini.draw.strong")
            }
        }
        .sensoryFeedback(.selection, trigger: flow.offered)
    }

    private var situation: some View {
        Text(game?.situation ?? "")
            .font(TextRole.pally(.bold, 24, .title2))
            .foregroundStyle(Color.steady.textPrimary)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.6)
            .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
            .id(flow.offered)
            .transition(calm ? AnyTransition.opacity : AnyTransition(.blurReplace))
            .accessibilityIdentifier("mini.draw.situation")
    }
}

/// A quiet text action that reads on every background of the activities.
struct MiniLinkStyle: ButtonStyle {
    @Environment(\.miniInk) private var ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TextRole.nunito(.bold, 16, .callout))
            .underline(true, color: ink.opacity(0.35))
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.sm)
            .frame(minWidth: HitTarget.minimum, minHeight: HitTarget.minimum)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The activity is over: what happened, the object the person was just holding, and "how is it now?".
struct MiniResultView: View {
    let game: MiniGameID
    let title: String
    let subtitle: String?
    let asks: Bool
    let onClose: () -> Void

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        MiniScreen(title: title, subtitle: subtitle) {
            MiniKeepsake(game: game)
        } footer: {
            if asks {
                Text(L10n.tr("mini.rate.title"))
                    .textRole(.bodyEmphasis)
                    .foregroundStyle(Color.steady.textPrimary)
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: Spacing.s)) : AnyLayout(HStackLayout(spacing: Spacing.s))
                layout {
                    rate(.lighter, "lighter")
                    rate(.same, "same")
                    rate(.worse, "worse")
                }
            } else {
                Button(L10n.tr("common.done"), action: onClose)
                    .buttonStyle(PillButtonStyle(kind: .primary))
                    .accessibilityIdentifier("mini.done")
                if let next = flow.suggestion {
                    Button(L10n.f("mini.tryNext", MiniCatalog.game(next).name)) { flow.play(next) }
                        .buttonStyle(MiniLinkStyle())
                        .accessibilityIdentifier("mini.next")
                } else {
                    Button(L10n.tr("mini.again")) { flow.play(game) }
                        .buttonStyle(MiniLinkStyle())
                        .accessibilityIdentifier("mini.again")
                }
            }
        }
        .onAppear { env.sound.play(.good) }
    }

    private func rate(_ rating: MiniFlow.Rating, _ key: String) -> some View {
        Button { flow.rate(rating) } label: {
            Text(L10n.tr("mini.rate.\(key)"))
                .textRole(.button)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(Color.steady.textPrimary)
                .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
                .background(Color.steady.surfacePrimary, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier("mini.rate.\(key)")
    }
}

/// Worse, and nothing more for today: nobody is left with a "closed" screen alone.
struct MiniHardView: View {
    let onClose: () -> Void
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        MiniScreen(title: L10n.tr("mini.hard.title"), subtitle: L10n.tr("mini.hard.subtitle")) {
            VStack(spacing: Spacing.s) {
                Button(L10n.tr("safety.myPlan")) { env.open(.safety) }
                    .buttonStyle(MiniRowStyle())
                    .accessibilityIdentifier("mini.plan")
                Button(L10n.tr("mini.talk")) {
                    env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                }
                .buttonStyle(MiniRowStyle())
                .accessibilityIdentifier("mini.talk")
            }
        } footer: {
            Button(L10n.tr("common.close"), action: onClose)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.done")
        }
    }
}

/// The way back: soft, supportive, an invitation and never an order.
struct MiniEndingView: View {
    let onClose: () -> Void

    @Environment(AppEnvironment.self) private var env

    var body: some View {
        MiniScreen(title: L10n.tr("mini.ending.title"), subtitle: L10n.tr("mini.ending.subtitle")) {
            // Over Start the host draws the pearl, in the place of the one below.
            PearlView(size: 200).opacity(env.router.pearlBelow == nil ? 1 : 0)
        } footer: {
            Button(L10n.tr("common.done"), action: onClose)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.done")
        }
    }
}

/// The object of the activity, at rest.
struct MiniKeepsake: View {
    let game: MiniGameID

    @Environment(MiniFlow.self) private var flow: MiniFlow?

    var body: some View {
        Group {
            switch game {
            case .slowerRhythm: DrumView(size: 210)
            case .puzzle: PuzzleKeepsake()
            case .humming: HumString(level: 0, time: 0, traces: [0.4, 0.6, 0.8], still: true).frame(height: 170)
            case .quietRoom: RoomView(off: Set(RoomThing.allCases)).frame(width: 210)
            case .colderWarmer: ColderWarmerKeepsake(stones: flow?.stones ?? [])
            case .extraWeight: WeightScale().frame(height: 220)
            case .noReply: PhoneFaceDown().frame(height: 210)
            case .camera: Viewfinder().frame(width: 260)
            case .twoTruths: TruthCircles(together: 1)
            case .myPeople: Polaroid(keepsake: nil).frame(height: 230).rotationEffect(.degrees(-4))
            case .oneSentence: SpeechKeepsake()
            case .repair: BowlView().frame(height: 190)
            case .makesSense: MakesSenseKeepsake()
            case .weekAhead: PostcardView(card: Postcard(place: .forest)).frame(height: 230)
            case .voiceNote: VoiceKeepsake()
            case .byName: TownMap(zoom: 0.16).frame(height: 230)
            case .worryBox: BoxView(isOpen: false).frame(height: 200)
            case .justSound: LoosenedLetters()
            case .tomorrow: HouseView(lit: 0).frame(height: 230)
            case .waitingRoom: EnvelopeView(isOpen: true).frame(width: 220, height: 150)
            case .cutting: LoafView(cuts: 3, cutsBefore: 3).frame(height: 190)
            case .onlyOne: DrawerView().frame(height: 190)
            case .howLong: ClockDial(guess: 20).frame(width: 230, height: 230)
            case .bookmark: BookView(isShut: true).frame(height: 230)
            case .rehearsal: StageView(isOpen: true, isDone: true, rounds: 3).frame(height: 240)
            case .exactWord: ExactWordKeepsake()
            case .stayGood: MomentView(picture: MomentPicture([0, 1, 0, 0])).frame(height: 260)
            case .niceGuess: GlassView(level: 6).frame(height: 230)
            case .spotlight: SpotlightKeepsake()
            case .secondHalf: SecondHalfKeepsake()
            case .sieve: SieveKeepsake()
            case .hanger: HangerKeepsake()
            case .knock: KnockKeepsake()
            case .doorChain: DoorChainKeepsake()
            case .thread: ThreadKeepsake()
            }
        }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Keeps the screen on while `on`.
    func keepsScreenAwake(_ on: Bool) -> some View {
        onChange(of: on, initial: true) { _, value in UIApplication.shared.isIdleTimerDisabled = value }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
