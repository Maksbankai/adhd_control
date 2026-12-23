import SwiftUI

/// "Write and let go" on Start (Maks 2026-12-21, own button since 2026-12-23). Write or dictate (keyboard mic) what is
/// spinning in your head, give it to the pearl, and it is drawn in and dissolves. Nothing is saved anywhere:
/// the text lives only in this view's state and is cleared on send and on close.
/// Reduce Motion / sensory mode: the text simply fades, the pearl does not pulse.
struct PearlReleaseView: View {
    var hapticsOn: Bool
    let onClose: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sensoryMode) private var sensoryMode
    @State private var thought = ""
    @State private var flying: String?
    @State private var letters: [FlyingLetter] = []
    @State private var spiral: CGFloat = 0
    @State private var flyingArrived = false
    @State private var pearlPulse = false
    @State private var released = false
    @State private var releases = 0
    @State private var pearlCenter: CGPoint = .zero
    @State private var fieldFrame: CGRect = .zero
    @State private var appeared = false
    @FocusState private var focused: Bool

    private var calm: Bool { reduceMotion || sensoryMode }
    private static let space = "pearlRelease"
    private var canRelease: Bool { !thought.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.steady.stageFrom, Color.steady.stageTo],
                           startPoint: UnitPoint(x: 0.4, y: 0), endPoint: UnitPoint(x: 0.6, y: 1))
                .ignoresSafeArea()
                .onTapGesture { focused = false }

            VStack(spacing: 0) {
                HStack {
                    Button(L10n.tr("common.close"), action: close)
                        .buttonStyle(ChromeButtonStyle())
                        .accessibilityIdentifier("pearl.close")
                    Spacer()
                    DangerToolbarItem(identifier: "pearl.inDanger") {
                        env.router.present(.crisis(showPersonal: !env.appLock.isLocked))
                    }
                }
                .padding(.top, Spacing.s)

                Text(L10n.tr(released ? "pearl.release.done" : "pearl.release.title"))
                    .textRole(.screenTitle)
                    .foregroundStyle(Color.steady.textPrimary)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .calmAnimation(Motion.gentle, value: released)
                    .padding(.top, Spacing.l)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(released ? "pearl.released" : "pearl.title")
                    .onTapGesture { focused = false }

                Spacer(minLength: Spacing.m)

                PearlView(size: focused ? 120 : 170)
                    .scaleEffect(pearlPulse ? 1.14 : 1)
                    .onGeometryChange(for: CGPoint.self) {
                        let f = $0.frame(in: .named(Self.space)); return CGPoint(x: f.midX, y: f.midY)
                    } action: { pearlCenter = $0 }
                    .calmAnimation(Motion.standard, value: focused)
                    .accessibilityHidden(true)

                Spacer(minLength: Spacing.m)

                Text(L10n.tr(released ? "pearl.release.again" : "pearl.release.hint"))
                    .font(TextRole.nunito(.medium, 15, .subheadline))
                    .foregroundStyle(Color.steady.textPrimary.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Spacing.sm)

                TextField(L10n.tr("pearl.release.placeholder"), text: $thought, axis: .vertical)
                    .lineLimit(2...5)
                    .font(TextRole.nunito(.regular, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .focused($focused)
                    .privacySensitive()
                    .padding(Spacing.m)
                    .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile, style: .continuous))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { fieldFrame = $0 }
                    .accessibilityIdentifier("pearl.thought")
                    .opacity(flying == nil ? 1 : 0.4)

                Button(action: release) {
                    Text(L10n.tr("pearl.release.button"))
                }
                .buttonStyle(PillButtonStyle(kind: .primary))
                .disabled(!canRelease || flying != nil)
                .opacity(canRelease ? 1 : 0.5)
                .padding(.top, Spacing.sm)
                .padding(.bottom, Spacing.m)
                .accessibilityIdentifier("pearl.release")
            }
            .padding(.horizontal, Spacing.margin)
            .offset(y: appeared || calm ? 0 : 28)
            .opacity(appeared || calm ? 1 : 0)

            ForEach(letters) { letter in
                Text(String(letter.character))
                    .font(TextRole.nunito(.bold, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .modifier(SpiralFly(progress: spiral, start: letter.start, center: pearlCenter, delay: letter.delay))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            if let flying, calm {
                Text(flying)
                    .font(TextRole.nunito(.regular, 17, .body))
                    .foregroundStyle(Color.steady.textPrimary)
                    .lineLimit(5)
                    .padding(Spacing.m)
                    .frame(width: max(fieldFrame.width, 1))
                    .background(Color.steady.surfacePrimary, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile, style: .continuous))
                    .scaleEffect(flyingArrived ? 0.05 : 1)
                    .blur(radius: flyingArrived ? 8 : 0)
                    .opacity(flyingArrived ? 0 : 1)
                    .position(flyingArrived || calm ? pearlCenter : CGPoint(x: fieldFrame.midX, y: fieldFrame.midY))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .coordinateSpace(.named(Self.space))
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.3)) { appeared = true }
        }
        .sensoryFeedback(trigger: releases) { _, _ in hapticsOn ? .success : nil }
    }

    private func release() {
        guard canRelease else { return }
        focused = false
        let text = thought
        thought = ""
        flying = text
        if calm {
            flyingArrived = false
        } else {
            letters = Self.layout(text, in: fieldFrame)
            spiral = 0
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(30))
            if calm {
                withAnimation(.easeOut(duration: 0.6)) { flyingArrived = true }
                try? await Task.sleep(for: .milliseconds(600))
            } else {
                withAnimation(.linear(duration: 1.7)) { spiral = 1 }
                try? await Task.sleep(for: .milliseconds(1550))
            }
            releases += 1
            if !calm {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pearlPulse = true }
                try? await Task.sleep(for: .milliseconds(300))
                withAnimation(.easeInOut(duration: 0.9)) { pearlPulse = false }
            }
            letters = []
            flying = nil
            released = true
        }
    }

    /// Rough per-letter start points that follow how the text sat in the field (Nunito 17 ≈ 9 pt a letter).
    private static func layout(_ text: String, in field: CGRect) -> [FlyingLetter] {
        let chars = Array(text.prefix(160))
        let left = field.minX + 16, right = field.maxX - 16
        var x = left, y = field.minY + 27
        var out: [FlyingLetter] = []
        for (i, ch) in chars.enumerated() {
            if ch == "\n" || x > right { x = left; y += 23 }
            if ch == "\n" { continue }
            if !ch.isWhitespace {
                out.append(FlyingLetter(id: i, character: ch, start: CGPoint(x: x + 4.5, y: y),
                                        delay: Double(i) / Double(max(chars.count, 1)) * 0.35))
            }
            x += ch.isWhitespace ? 5 : 9
        }
        return out
    }

    private func close() {
        thought = ""
        flying = nil
        onClose()
    }
}

struct FlyingLetter: Identifiable {
    let id: Int
    let character: Character
    let start: CGPoint
    let delay: Double
}

/// One letter spiralling into the pearl: radius shrinks, angle winds about 300°, letter spins, shrinks, fades.
struct SpiralFly: ViewModifier, Animatable {
    var progress: CGFloat
    let start: CGPoint
    let center: CGPoint
    let delay: Double

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let local = min(max((Double(progress) - delay) / 0.65, 0), 1)
        let t = local * local
        let dx = start.x - center.x, dy = start.y - center.y
        let r = hypot(dx, dy) * (1 - t)
        let a = atan2(dy, dx) + t * .pi * 1.65
        return content
            .rotationEffect(.degrees(t * 300))
            .scaleEffect(1 - 0.75 * t)
            .opacity(1 - pow(t, 3))
            .position(x: center.x + r * cos(a), y: center.y + r * sin(a))
    }
}
