import SwiftUI

/// 16. Głosówka do kumpla. A friend is in exactly this situation: what would you tell them? Then the message
/// comes back to the one who said it. The recording is gone when the activity closes.
struct VoiceNoteView: View {
    private enum Step: Hashable {
        case speak, write, listen
    }

    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @State private var step = Step.speak
    @State private var note: VoiceNote?
    @State private var text = ""
    @State private var isDenied = false
    @State private var isTooShort = false
    @State private var isHeard = false
    @FocusState private var focused: Bool

    var body: some View {
        MiniSteps(step: step) { step in
            switch step {
            case .speak: speak
            case .write: write
            case .listen: listen
            }
        }
        .onAppear {
            guard note == nil else { return }
            let isTest = env.launch.isUITesting || env.launch.isUnitTesting
            note = VoiceNote(isFake: isTest, speed: env.launch.timeScale)
        }
        .onDisappear { note?.erase() }
        .onChange(of: paused) { _, paused in
            guard paused else { return }
            note?.finish()
            note?.stopPlaying()
        }
        .onChange(of: note?.state) { old, new in
            if old == .recording, new == .ready { step = .listen }
            if old == .recording, new == .empty { isTooShort = true }
            if old == .playing, new == .ready { isHeard = true }
        }
        .onChange(of: text.trimmed.isEmpty) { _, isEmpty in flow.draftAtRisk = !isEmpty }
    }

    // MARK: To the friend

    private var isRecording: Bool { note?.state == .recording }

    private var speak: some View {
        MiniScreen(title: L10n.tr("mini.voice.title"), subtitle: speakLine, fixed: true) {
            VStack(spacing: Spacing.l) {
                FriendFace().frame(width: 150, height: 150)
                VoiceWave(levels: note?.levels ?? [], progress: 1).frame(height: 76)
            }
        } footer: {
            Button { isRecording ? note?.finish() : start() } label: {
                HStack(spacing: Spacing.s) {
                    if !isRecording {
                        Image.solar("microphone-3-bold-duotone").resizable().frame(width: 24, height: 24)
                            .accessibilityHidden(true)
                    }
                    Text(L10n.tr(isRecording ? "mini.voice.stop" : "mini.voice.start"))
                }
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .accessibilityIdentifier("mini.voice.record")
            Button(L10n.tr("mini.voice.write")) {
                note?.erase()
                step = .write
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.voice.write")
        }
        .keepsScreenAwake(isRecording)
    }

    private var speakLine: String {
        if isRecording { return L10n.tr("mini.voice.talking") }
        if isDenied { return L10n.tr("mini.voice.denied") }
        return L10n.tr(isTooShort ? "mini.voice.short" : "mini.voice.sub")
    }

    private func start() {
        isTooShort = false
        // The microphone and the small sounds do not share a session.
        env.sound.stop()
        env.haptics.play(.tap)
        Task {
            let isAllowed = await note?.record() ?? false
            isDenied = !isAllowed
            // The person left while the system was asking.
            if flow.current != .voiceNote { note?.erase() }
        }
    }

    private var write: some View {
        MiniScreen(title: L10n.tr("mini.voice.write.title"), subtitle: L10n.tr("mini.voice.write.sub")) {
            MiniPaper(placeholder: L10n.tr("mini.voice.write.placeholder"), text: $text, lines: 4...10,
                      identifier: "mini.voice.text", focused: $focused)
        } footer: {
            Button(L10n.tr("mini.voice.send")) {
                focused = false
                step = .listen
            }
            .buttonStyle(PillButtonStyle(kind: .primary))
            .disabled(text.trimmed.isEmpty)
            .opacity(text.trimmed.isEmpty ? 0.5 : 1)
            .accessibilityIdentifier("mini.voice.send")
            Button(L10n.tr("mini.voice.back")) {
                focused = false
                step = .speak
            }
            .buttonStyle(MiniLinkStyle())
            .accessibilityIdentifier("mini.voice.back")
        }
    }

    // MARK: Back to me

    private var isWritten: Bool { !text.trimmed.isEmpty }

    private var listen: some View {
        MiniScreen(title: L10n.tr("mini.voice.new"),
                   subtitle: L10n.tr(isWritten ? "mini.voice.new.sub" : "mini.voice.new.sub.erased")) {
            VStack(spacing: Spacing.l) {
                FriendFace().frame(width: 110, height: 110)
                if isWritten {
                    Text(text.trimmed)
                        .font(TextRole.pally(.medium, 22, .title3))
                        .foregroundStyle(MiniPaint.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .privacySensitive()
                        .padding(Spacing.l)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MiniPaint.paper, in: UnevenRoundedRectangle(topLeadingRadius: 26, bottomLeadingRadius: 6,
                                                                                bottomTrailingRadius: 26, topTrailingRadius: 26,
                                                                                style: .continuous))
                        .accessibilityIdentifier("mini.voice.message")
                } else {
                    VoiceWave(levels: note?.levels ?? [], progress: note?.state == .playing ? note?.progress ?? 0 : 1)
                        .frame(height: 76)
                }
            }
        } footer: {
            if !isWritten {
                Button(L10n.tr(note?.state == .playing ? "mini.voice.pause" : "mini.voice.play")) {
                    if note?.state == .playing { note?.stopPlaying() } else { note?.play() }
                }
                .buttonStyle(PillButtonStyle(kind: isHeard ? .ghost : .primary))
                .accessibilityIdentifier("mini.voice.play")
            }
            Button(L10n.tr("common.next"), action: finish)
                .buttonStyle(PillButtonStyle(kind: isWritten || isHeard ? .primary : .ghost))
                .accessibilityIdentifier("mini.voice.next")
        }
    }

    private func finish() {
        note?.erase()
        flow.finish(L10n.tr("mini.voice.end"), L10n.tr("mini.voice.end.sub"))
    }
}

/// Bars of loudness. What has already been played is dark.
struct VoiceWave: View {
    let levels: [Float]
    let progress: Double

    private static let bars = 38

    var body: some View {
        // A long message is drawn by its last part while it is recorded.
        let shown = Array(levels.suffix(Self.bars))
        HStack(spacing: 4) {
            if shown.isEmpty {
                Capsule().fill(MiniPaint.ink.opacity(0.2)).frame(height: 6)
            } else {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, level in
                    Capsule()
                        .fill(MiniPaint.ink.opacity(progress * Double(shown.count) > Double(index) ? 1 : 0.28))
                        .frame(width: 5, height: 8 + 66 * CGFloat(level))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

/// Somebody close, drawn without a face, so it can be anyone.
struct FriendFace: View {
    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width, geo.size.height) / 110
            ZStack(alignment: .topLeading) {
                Circle().fill(MiniPaint.hex(0x7A4FD0))
                Path(svg: "M18 96q6-34 37-34q31 0 37 34q-16 18-37 18q-21 0-37-18z").fill(MiniPaint.hex(0xFFC53D))
                Circle().fill(MiniPaint.hex(0xFFE2C8)).frame(width: 42, height: 42).position(x: 55, y: 46)
                Path(svg: "M34 46q-2-28 21-28q23 0 21 28q-8-14-21-14q-13 0-21 14z").fill(MiniPaint.hex(0x3A2430))
            }
            .frame(width: 110, height: 110)
            .clipShape(Circle())
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .accessibilityHidden(true)
    }
}

struct VoiceKeepsake: View {
    var body: some View {
        VStack(spacing: Spacing.m) {
            FriendFace().frame(width: 130, height: 130)
            VoiceWave(levels: (0..<24).map { 0.25 + 0.5 * abs(Float(sin(Double($0) * 0.7))) }, progress: 1).frame(height: 60)
        }
    }
}
