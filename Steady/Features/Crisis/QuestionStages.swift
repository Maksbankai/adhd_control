import SwiftUI

// MARK: - Danger check

struct DangerStage: View {
    let vm: EmergencyViewModel

    var body: some View {
        StepLayout(title: L10n.tr("danger.question"), identifier: "danger.question") {
            ThreadView(tangle: 0.72, ground: .feeling(vm.level), length: 1200)
                .frame(minHeight: 150, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: {
            AnswerRow(title: L10n.tr("danger.yes"), fill: .lab.danger, text: .lab.onDanger,
                      identifier: "danger.yes") { vm.send(.answeredDanger(.yes)) }
            AnswerRow(title: L10n.tr("danger.notSure"), identifier: "danger.notSure") {
                vm.send(.answeredDanger(.notSure))
            }
            AnswerRow(title: L10n.tr("danger.no"), identifier: "danger.no") { vm.send(.answeredDanger(.no)) }
        }
    }
}

// MARK: - How strong

/// First rating (number, then feeling, then "is it about a person" when it is strong) and the re-rating.
struct IntensityStage: View {
    let vm: EmergencyViewModel
    let purpose: IntensityPurpose

    private var isHigh: Bool { (vm.selectedIntensity ?? vm.flow.config.unknownIntensity) >= vm.flow.config.highThreshold }

    var body: some View {
        switch vm.page {
        case 0: number
        case 1 where vm.state.variant != .quick: tags
        default: provoked
        }
    }

    private var number: some View {
        LevelPage(title: L10n.tr(purpose == .initial ? "intensity.question.initial" : "intensity.question.recheck"),
                  level: vm.level, selection: Bindable(vm).selectedIntensity, idPrefix: "intensity",
                  previous: purpose == .recheck ? vm.state.latestIntensity : nil, onTick: vm.tick) {
            if purpose == .initial { DurationMenu(vm: vm) }
        } onNext: {
            if purpose == .recheck {
                vm.send(.rated(vm.selectedIntensity, tag: nil))
            } else if vm.state.variant == .quick, !isHigh {
                finish()
            } else {
                vm.nextPage()
            }
        }
    }

    private var tags: some View {
        StepLayout(title: L10n.tr("intensity.tagQuestion")) {
            Color.clear.frame(height: 1)
        } actions: {
            ForEach(EmotionTag.allCases, id: \.self) { tag in
                AnswerRow(title: tag.title, selected: vm.selectedTag == tag, identifier: "tag.\(tag.rawValue)") {
                    vm.selectedTag = tag
                    afterTags()
                }
            }
            Button(L10n.tr("common.skip")) {
                vm.selectedTag = nil
                afterTags()
            }
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("tag.skip")
        }
    }

    private var provoked: some View {
        StepLayout(title: L10n.tr("intensity.provokedQuestion")) {
            ThreadView(tangle: vm.level * 0.92, ground: .feeling(vm.level))
                .frame(minHeight: 150, maxHeight: .infinity)
                .padding(.horizontal, -Space.margin)
        } actions: {
            AnswerRow(title: L10n.tr("common.yes"), identifier: "provoked.yes") { answerProvoked(true) }
            AnswerRow(title: L10n.tr("common.no"), identifier: "provoked.no") { answerProvoked(false) }
            Button(L10n.tr("common.skip")) { answerProvoked(nil) }
                .buttonStyle(TextButtonStyle())
                .accessibilityIdentifier("provoked.skip")
        }
    }

    private func afterTags() {
        if isHigh { vm.nextPage() } else { finish() }
    }

    private func answerProvoked(_ value: Bool?) {
        vm.send(.setProvoked(value))
        finish()
    }

    private func finish() {
        vm.send(.rated(vm.selectedIntensity, tag: vm.selectedTag))
    }
}

/// How long the steps should take. Set once, usually from Settings, so it stays small.
private struct DurationMenu: View {
    let vm: EmergencyViewModel

    var body: some View {
        Menu {
            Picker(L10n.tr("intensity.howLong"), selection: Binding(get: { vm.state.variant },
                                                                     set: { vm.send(.setVariant($0)) })) {
                ForEach(DurationVariant.allCases, id: \.self) { variant in
                    Text("\(variant.title), \(variant.subtitle)").tag(variant)
                }
            }
        } label: {
            HStack(spacing: 6) {
                SolarIcon("clock-circle-linear", size: 18)
                Text(vm.state.variant.title)
                SolarIcon("alt-arrow-down-linear", size: 16)
            }
            .type(.small)
            .padding(.horizontal, Space.l)
            .frame(minHeight: Hit.minimum)
            .background(Color.veil, in: Capsule())
        }
        .accessibilityLabel("\(L10n.tr("intensity.howLong")) \(vm.state.variant.title)")
        .accessibilityIdentifier("intensity.duration")
    }
}

/// The whole middle of the screen is the scale: touch any height or slide, the knot follows.
struct LevelPage<Extra: View>: View {
    let title: String
    let level: Double
    @Binding var selection: Int?
    let idPrefix: String
    var previous: Int?
    var onTick: () -> Void = {}
    @ViewBuilder let extra: Extra
    let onNext: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            StepLayout(title: title) {
                VStack(alignment: .leading, spacing: Space.s) {
                    extra
                    ForEach((0...10).reversed(), id: \.self) { value in
                        AnswerRow(title: "\(value)", subtitle: caption(value), selected: selection == value,
                                  identifier: "\(idPrefix).\(value)") { pick(value) }
                            .accessibilityLabel(L10n.f("intensity.valueLabel", "\(value)"))
                    }
                }
            } actions: { next }
        } else {
            VStack(alignment: .leading, spacing: Space.m) {
                TitleText(title).accessibilityIdentifier("stage.title")
                extra
                LevelSurface(level: level, selection: $selection, idPrefix: idPrefix, previous: previous, onTick: onTick)
                    .padding(.horizontal, -Space.margin)
                next
            }
            .padding(.horizontal, Space.margin)
            .padding(.top, Space.s)
            .padding(.bottom, Space.m)
        }
    }

    private var next: some View {
        Button(L10n.tr(selection == nil ? "intensity.continueWithout" : "common.continue"), action: onNext)
            .buttonStyle(MainButtonStyle())
            .accessibilityIdentifier("\(idPrefix).continue")
    }

    private func caption(_ value: Int) -> String? {
        value == 10 ? L10n.tr("intensity.scaleHigh") : value == 0 ? L10n.tr("intensity.scaleLow") : nil
    }

    private func pick(_ value: Int) {
        guard selection != value else { return }
        selection = value
        onTick()
    }
}

private struct LevelSurface: View {
    let level: Double
    @Binding var selection: Int?
    let idPrefix: String
    let previous: Int?
    let onTick: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let row = geometry.size.height / 11
            ZStack(alignment: .topLeading) {
                ThreadView(tangle: level * 0.92, ground: .feeling(level), length: 960)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .offset(x: -36)
                    .mask(alignment: .leading) {
                        // The thread ends before the numbers, so they stay readable.
                        HStack(spacing: 0) {
                            Color.black
                            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: 36)
                            Color.clear.frame(width: 60)
                        }
                    }
                    .calmAnimation(.spring(response: 0.5, dampingFraction: 0.85), value: level)

                VStack(spacing: 0) {
                    ForEach((0...10).reversed(), id: \.self) { value in
                        Button { pick(value) } label: {
                            tick(value)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(label(value))
                        .accessibilityAddTraits(selection == value ? .isSelected : [])
                        .accessibilityIdentifier("\(idPrefix).\(value)")
                    }
                }

                if let selection {
                    Text("\(selection)")
                        .type(.digits, .lab.onInk)
                        .frame(width: 64, height: 64)
                        .background(Color.lab.ink, in: Circle())
                        .position(x: geometry.size.width - 48, y: row * (10.5 - CGFloat(selection)))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .calmAnimation(.spring(response: 0.3, dampingFraction: 0.8), value: selection)
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 6).onChanged { drag in
                    pick(10 - min(10, max(0, Int(drag.location.y / row))))
                }
            )
        }
        .frame(minHeight: 11 * 30)
    }

    private func tick(_ value: Int) -> some View {
        HStack(spacing: Space.s) {
            if value == previous {
                Text(L10n.f("intensity.before", "\(value)")).type(.small)
            } else if selection == nil, value == 10 || value == 0 {
                Text(L10n.tr(value == 10 ? "intensity.scaleHigh" : "intensity.scaleLow")).type(.small)
            }
            Text("\(value)")
                .font(.custom("Chillax-Semibold", size: value % 5 == 0 ? 20 : 15, relativeTo: .body))
                .foregroundStyle(Color.lab.ink.opacity(value % 5 == 0 || value == previous ? 1 : 0.7))
                .frame(width: 28)
        }
        .padding(.trailing, 34)
    }

    private func label(_ value: Int) -> String {
        let base = L10n.f("intensity.valueLabel", "\(value)")
        return value == previous ? base + ", " + L10n.f("intensity.before", "\(value)") : base
    }

    private func pick(_ value: Int) {
        guard selection != value else { return }
        selection = value
        onTick()
    }
}

// MARK: - Keep going after a quick start

struct KeepGoingStage: View {
    let vm: EmergencyViewModel

    var body: some View {
        StepLayout(title: L10n.tr("keepGoing.title")) {
            VStack(alignment: .leading, spacing: Space.l) {
                Text(L10n.tr("keepGoing.subtitle")).type(.body)
                ThreadView(tangle: vm.level * 0.92, ground: .feeling(vm.level))
                    .frame(minHeight: 180, maxHeight: .infinity)
                    .padding(.horizontal, -Space.margin)
            }
        } actions: {
            Button(L10n.tr("keepGoing.yes")) { vm.send(.keepGoing) }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("keepGoing.yes")
            Button(L10n.tr("common.notNow")) { vm.send(.skip) }
                .buttonStyle(QuietButtonStyle(wide: true))
                .accessibilityIdentifier("keepGoing.no")
        }
    }
}

// MARK: - Understand

/// One question per page; an answer opens the next page by itself. Facts and the kinder line
/// only come at low intensity.
struct UnderstandView: View {
    let vm: EmergencyViewModel
    let mode: UnderstandMode
    private var answers: UnderstandAnswers { vm.understand }

    // Stable keys: accessibility identifiers and String Catalog keys. The English word is what gets recorded.
    static let words = ["angry", "hurt", "ashamed", "scared", "overwhelmed", "numb", "sad", "frustrated", "notsure"]
    static let urges = ["shout", "leave", "hide", "sendamessage", "somethingelse", "nourge"]
    static let needs = ["space", "rest", "support", "tobeheard", "tofeelsafe", "notsure"]

    static func word(_ key: String, _ lang: AppLanguage? = nil) -> String { L10n.tr("understand.word.\(key)", lang) }

    private var lastPage: Int { mode == .labelAndReframe ? 4 : 2 }

    var body: some View {
        switch vm.page {
        case 0:
            choices(title: L10n.tr("understand.wordQuestion"), keys: Self.words, prefix: "word", id: "label",
                    selected: answers.word) { vm.understand.word = $0 }
        case 1:
            choices(kicker: allowed, title: L10n.tr("understand.urgeQuestion"), keys: Self.urges, prefix: "urge", id: "urge",
                    selected: answers.urge) { vm.understand.urge = $0 }
        case 2:
            choices(title: L10n.tr("understand.needQuestion"), keys: Self.needs, prefix: "need", id: "need",
                    selected: answers.need) { vm.understand.need = $0 }
        case 3: facts
        default: reframe
        }
    }

    private var allowed: String {
        let first = answers.word.flatMap { $0 == "notsure" ? nil : L10n.f("understand.allowed", Self.word($0)) }
            ?? L10n.tr("understand.allowedAny")
        return first + " " + L10n.tr("understand.hardToCarry")
    }

    private func choices(kicker: String? = nil, title: String, keys: [String], prefix: String, id: String,
                         selected: String?, set: @escaping (String) -> Void) -> some View {
        StepLayout(kicker: kicker, title: title) {
            WordCloud(keys: keys, prefix: prefix, id: id, selected: selected) { key in
                set(key)
                advance()
            }
            .padding(.top, Space.s)
        } actions: { skip }
    }

    private var facts: some View {
        StepLayout(title: L10n.tr("understand.factsTitle")) {
            VStack(alignment: .leading, spacing: Space.m) {
                Text(L10n.tr("understand.factsSubtitle"))
                    .type(.body)
                    .fixedSize(horizontal: false, vertical: true)
                TextField(L10n.tr("understand.factsPlaceholder"), text: Bindable(vm).understand.facts, axis: .vertical)
                    .lineLimit(1...3)
                    .labField()
                    .accessibilityIdentifier("understand.facts")
                TextField(L10n.tr("understand.storyPlaceholder"), text: Bindable(vm).understand.story, axis: .vertical)
                    .lineLimit(1...3)
                    .labField()
                    .accessibilityIdentifier("understand.story")
            }
        } actions: {
            Button(L10n.tr("common.next")) { advance() }
                .buttonStyle(MainButtonStyle())
                .accessibilityIdentifier("understand.next")
            skip
        }
    }

    private var reframe: some View {
        StepLayout(title: L10n.tr("understand.pickLine")) {
            Color.clear.frame(height: 1)
        } actions: {
            ForEach(0..<4, id: \.self) { index in
                AnswerRow(title: L10n.tr("understand.reframe.\(index)"), identifier: "understand.reframe.\(index)") {
                    finish()
                }
            }
            skip
        }
    }

    private var skip: some View {
        Button(L10n.tr("stage.skipStep")) { vm.send(.skip) }
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("stage.skip")
    }

    private func advance() {
        if vm.page >= lastPage { finish() } else { vm.nextPage() }
    }

    private func finish() {
        vm.send(.labelled(answers.word.map { Self.word($0, .en) }))
    }
}

/// Answers stay on this screen only; the session records just the feeling's word.
struct UnderstandAnswers: Equatable {
    var word: String?
    var urge: String?
    var need: String?
    var facts = ""
    var story = ""
}

private struct WordCloud: View {
    let keys: [String]
    let prefix: String
    let id: String
    let selected: String?
    let action: (String) -> Void

    var body: some View {
        Flow(spacing: Space.m) {
            ForEach(keys, id: \.self) { key in
                Button { action(key) } label: {
                    Text(L10n.tr("understand.\(prefix).\(key)"))
                        .type(.heading, selected == key ? .lab.onInk : .lab.ink)
                        .padding(.horizontal, 20)
                        .padding(.vertical, Space.m)
                        .frame(minHeight: 58)
                        .background(selected == key ? Color.lab.ink : Color.veil,
                                    in: RoundedRectangle(cornerRadius: 29, style: .continuous))
                }
                .buttonStyle(PressStyle())
                .accessibilityAddTraits(selected == key ? .isSelected : [])
                .accessibilityIdentifier("understand.\(id).\(key)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
