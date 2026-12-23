import SwiftUI

/// 1. Wolniejszy rytm. Tap at the speed you feel inside; the drum picks it up and leads it down by a fifth
/// in a minute and a half. No promise about the heart: in the study the pulse itself did not change.
struct SlowerRhythmView: View {
    @Environment(MiniFlow.self) private var flow
    @Environment(AppEnvironment.self) private var env
    @Environment(\.miniPaused) private var paused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @AppStorage("mini.rhythm.sound") private var soundOn = true
    @AppStorage("mini.rhythm.vibration") private var vibrationOn = true

    @State private var engine = RhythmEngine()
    /// Seconds led so far. Counted in beats, so a pause does not move the tempo.
    @State private var led: TimeInterval = 0
    @State private var beats = 0
    @State private var touching = false

    private var calm: Bool { reduceMotion || sensoryMode }
    private var arrived: Bool { engine.progress(after: led) >= 1 }

    var body: some View {
        MiniScreen(title: title, subtitle: subtitle, fixed: true) {
            VStack(spacing: Spacing.l) {
                drum
                HStack(spacing: Spacing.m) {
                    toggle(isOn: $soundOn, icon: soundOn ? "volume-loud-linear" : "volume-cross-linear",
                           label: "mini.rhythm.sound", identifier: "mini.rhythm.sound")
                    if env.haptics.enabled {
                        toggle(isOn: $vibrationOn, icon: vibrationOn ? "smartphone-vibration-linear" : "smartphone-linear",
                               label: "mini.rhythm.vibration", identifier: "mini.rhythm.vibration")
                    }
                }
            }
        } footer: {
            Button(L10n.tr("mini.rhythm.enough"), action: finish)
                .buttonStyle(PillButtonStyle(kind: .primary))
                .accessibilityIdentifier("mini.rhythm.enough")
            // Keeps its place after use, so the drum does not jump.
            Button(L10n.tr("mini.rhythm.lead")) { engine.lead(from: RhythmEngine.guidedBPM) }
                .buttonStyle(MiniLinkStyle())
                .opacity(engine.isLeading ? 0 : 1)
                .disabled(engine.isLeading)
                .accessibilityHidden(engine.isLeading)
                .accessibilityIdentifier("mini.rhythm.lead")
        }
        .onAppear { if soundOn { env.sound.prepare() } }
        .keepsScreenAwake(!paused)
        .task(id: engine.isLeading && !paused) {
            guard engine.isLeading, !paused else { return }
            await lead()
        }
        .onChange(of: led) { _, value in
            // The warm background cools together with the tempo.
            flow.cooling = engine.progress(after: value)
        }
    }

    // MARK: Drum

    private var drum: some View {
        ZStack {
            if !calm {
                // Rings of the last few beats.
                ForEach(max(0, beats - 2)..<(beats + 1), id: \.self) { beat in
                    if beat > 0 { DrumRing() }
                }
            }
            DrumView(size: 236)
                .keyframeAnimator(initialValue: 0.0, trigger: beats) { content, press in
                    content
                        .scaleEffect(calm ? 1 : 1 - 0.07 * press)
                        .brightness(-0.06 * press)
                } keyframes: { _ in
                    KeyframeTrack {
                        CubicKeyframe(1.0, duration: 0.05)
                        CubicKeyframe(0.0, duration: 0.3)
                    }
                }
        }
        .scaleEffect(touching && !calm ? 0.985 : 1)
        .animation(.easeOut(duration: 0.12), value: touching)
        .frame(width: 250, height: 250)
        .contentShape(Circle())
        // Touch down, not touch up: a drum answers at once.
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !touching else { return }
                touching = true
                hit(at: value.time.timeIntervalSinceReferenceDate)
            }
            .onEnded { _ in touching = false })
        .accessibilityElement()
        .accessibilityLabel(L10n.tr("mini.rhythm.drum"))
        .accessibilityAddTraits(.allowsDirectInteraction)
        .accessibilityValue(engine.isLeading ? String(Int(engine.bpm(after: led).rounded())) : "")
        .accessibilityIdentifier("mini.rhythm.drum")
    }

    private func hit(at time: TimeInterval) {
        // While it leads, tapping along is welcome but the drum keeps its own beat.
        guard !engine.isLeading else { return }
        beat()
        engine.tap(at: time)
    }

    private func beat() {
        beats += 1
        if soundOn { env.sound.play(.thump) }
        if vibrationOn { env.haptics.play(.beat) }
    }

    private func lead() async {
        let clock = ContinuousClock()
        var next = clock.now
        while !Task.isCancelled {
            let gap = 60 / engine.bpm(after: led)
            next = next.advanced(by: .seconds(gap))
            do { try await clock.sleep(until: next, tolerance: .milliseconds(3)) } catch { return }
            // After a hiccup go on from now instead of catching up with a burst of beats.
            if next.duration(to: clock.now) > .milliseconds(250) { next = clock.now }
            beat()
            led += gap * env.launch.timeScale
        }
    }

    // MARK: Words

    private var title: String {
        if arrived { return L10n.tr("mini.rhythm.arrived") }
        return L10n.tr(engine.isLeading ? "mini.rhythm.leading" : "mini.rhythm.title")
    }

    private var subtitle: String {
        if arrived { return L10n.tr("mini.rhythm.arrived.sub") }
        if engine.isLeading { return L10n.tr("mini.rhythm.leading.sub") }
        return L10n.tr(engine.taps.count > 2 ? "mini.rhythm.more" : "mini.rhythm.sub")
    }

    private func finish() {
        if led > 5 {
            flow.finish(L10n.tr("mini.rhythm.done"), L10n.tr("mini.rhythm.done.sub"))
        } else {
            flow.finish(L10n.tr("mini.rhythm.early"), L10n.tr("mini.rhythm.done.sub"))
        }
    }

    private func toggle(isOn: Binding<Bool>, icon: String, label: String, identifier: String) -> some View {
        Button { isOn.wrappedValue.toggle() } label: { roundIcon(icon, size: 22) }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(L10n.tr(label))
            .accessibilityValue(L10n.tr(isOn.wrappedValue ? "mini.on" : "mini.off"))
            .accessibilityIdentifier(identifier)
    }
}

/// A frame drum seen from above.
struct DrumView: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [MiniPaint.rimLight, MiniPaint.rim], startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            Circle()
                .fill(RadialGradient(colors: [MiniPaint.skin, MiniPaint.skinShade],
                                     center: UnitPoint(x: 0.38, y: 0.3), startRadius: 0, endRadius: size * 0.6))
                .padding(size * 0.055)
            Circle()
                .strokeBorder(MiniPaint.rim.opacity(0.16), lineWidth: 2)
                .padding(size * 0.2)
        }
        .frame(width: size, height: size)
        .shadow(color: MiniPaint.rim.opacity(0.35), radius: 18, y: 12)
    }
}

private struct DrumRing: View {
    @State private var out = false

    var body: some View {
        Circle()
            .stroke(MiniPaint.rim.opacity(out ? 0 : 0.4), lineWidth: out ? 2 : 10)
            .frame(width: 236, height: 236)
            .scaleEffect(out ? 1.75 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { withAnimation(.easeOut(duration: 1.3)) { out = true } }
    }
}
