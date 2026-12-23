import Foundation
import SwiftData
import Testing
@testable import Steady

/// Reproducible randomness (SplitMix64).
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

@Suite("Mini: what the pearl offers")
struct MiniPickerTests {

    @Test func aThousandDrawsAtHighIntensityNeverNeedThinking() {
        var rng = SeededGenerator(state: 1)
        for i in 0..<1000 {
            var context = MiniPicker.Context(intensity: 7 + i % 4, hour: i % 24)
            context.recent = MiniGameID.allCases.shuffled(using: &rng)
            context.favourites = [.cutting, .waitingRoom]
            let picked = MiniPicker.pick(context, using: &rng)
            #expect(picked.map(MiniCatalog.game)?.moment == .burst)
        }
    }

    @Test func veryStrongIsAlwaysBurst() {
        var rng = SeededGenerator(state: 2)
        for _ in 0..<200 {
            let picked = MiniPicker.pick(.init(intensity: 2, strongOnly: true), using: &rng)
            #expect(picked.map(MiniCatalog.game)?.moment == .burst)
        }
    }

    @Test func aKnownRatingLimitsToActivitiesMadeForIt() {
        let calm = MiniPicker.candidates(.init(intensity: 1)).map(\.id)
        #expect(calm == [.cutting])
        #expect(MiniPicker.candidates(.init()).count == MiniCatalog.all.count)
    }

    @Test func recentlyPlayedComesBackLast() {
        var rng = SeededGenerator(state: 3)
        for _ in 0..<200 {
            let picked = MiniPicker.pick(.init(recent: [.cutting, .waitingRoom]), using: &rng)
            #expect(picked == .slowerRhythm)
            // Everything was played: the one played longest ago is offered.
            let oldest = MiniPicker.pick(.init(recent: [.cutting, .slowerRhythm, .waitingRoom]), using: &rng)
            #expect(oldest == .waitingRoom)
        }
    }

    @Test func anotherOneGoesThroughAllBeforeRepeating() {
        var rng = SeededGenerator(state: 4)
        for _ in 0..<100 {
            var shown: [MiniGameID] = []
            for _ in MiniCatalog.all {
                if let id = MiniPicker.pick(.init(), shown: shown, using: &rng) { shown.append(id) }
            }
            #expect(Set(shown).count == MiniCatalog.all.count)
            #expect(MiniPicker.pick(.init(), shown: shown, using: &rng) != shown.last)
        }
    }

    @Test func favouritesComeUpAboutTwiceAsOften() {
        var rng = SeededGenerator(state: 5)
        var hits = 0
        for _ in 0..<4000 where MiniPicker.pick(.init(favourites: [.cutting]), using: &rng) == .cutting { hits += 1 }
        // Two tickets of four.
        #expect((1850...2150).contains(hits))
    }

    @Test func eveningActivitiesWaitForTheEveningAndEmptyOnesStayAway() {
        let evening = MiniGame(id: .cutting, moment: .loop, range: 0...10, icon: "moon", colours: (0, 0), eveningOnly: true)
        let day = MiniGame(id: .waitingRoom, moment: .urge, range: 0...10, icon: "letter", colours: (0, 0))
        #expect(MiniPicker.candidates(.init(hour: 12), games: [evening, day]).map(\.id) == [.waitingRoom])
        #expect(MiniPicker.candidates(.init(hour: 23), games: [evening, day]).count == 2)
        #expect(MiniPicker.candidates(.init(hour: 23, unavailable: [.cutting]), games: [evening, day]).map(\.id) == [.waitingRoom])
    }

    @Test func everyActivityIsDescribedInBothLanguages() {
        #expect(Set(MiniCatalog.all.map(\.id)) == Set(MiniGameID.allCases))
        for id in MiniGameID.allCases {
            for part in ["name", "situation", "duration"] {
                for language in [AppLanguage.pl, .en] {
                    let key = "mini.\(id.rawValue).\(part)"
                    #expect(L10n.tr(key, language) != key, "missing \(key)")
                }
            }
        }
        for moment in MiniMoment.allCases {
            #expect(L10n.tr("mini.moment.\(moment.rawValue)", .pl) != "mini.moment.\(moment.rawValue)")
        }
    }
}

@Suite("Mini: slower rhythm")
struct RhythmEngineTests {

    @Test func picksUpTheTappedTempo() {
        var engine = RhythmEngine()
        for i in 0..<RhythmEngine.tapsNeeded { engine.tap(at: Double(i) * 0.5) }
        #expect(engine.isLeading)
        #expect(abs(engine.bpm(after: 0) - 120) < 0.5)
    }

    @Test func aBounceOrOneLateTapDoesNotChangeTheTempo() {
        var engine = RhythmEngine()
        for t in [0, 0.5, 0.54, 1.0, 1.5, 2.3, 2.8, 3.3] { engine.tap(at: t) }
        #expect(engine.isLeading)
        #expect(abs(engine.bpm(after: 0) - 120) < 1)
    }

    @Test func aLongGapStartsTheCountAgain() {
        var engine = RhythmEngine()
        for i in 0..<5 { engine.tap(at: Double(i) * 0.5) }
        engine.tap(at: 20)
        #expect(!engine.isLeading)
        #expect(engine.tapsLeft == RhythmEngine.tapsNeeded - 1)
    }

    @Test func onlyEverSlowsDownAndEndsAFifthSlower() {
        var engine = RhythmEngine()
        engine.lead(from: 130)
        var previous = Double.infinity
        for second in stride(from: 0.0, through: 200, by: 0.5) {
            let now = engine.bpm(after: second)
            #expect(now <= previous)
            // No jump the hand could feel.
            if previous.isFinite { #expect(previous - now < 0.5) }
            previous = now
        }
        #expect(abs(previous - 130 * 0.8) < 0.01)
        #expect(engine.progress(after: RhythmEngine.rampSeconds) == 1)
    }

    @Test func extremeTemposAreLimited() {
        var fast = RhythmEngine()
        fast.lead(from: 400)
        #expect(fast.bpm(after: 0) == 170)
        var slow = RhythmEngine()
        slow.lead(from: 10)
        #expect(slow.bpm(after: 0) == 60)
    }
}

@Suite("Reminders")
struct ReminderPlannerTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func plan(_ entries: [ReminderPlanner.Entry], now: Date) -> [PlannedReminder] {
        ReminderPlanner.plan(entries, now: now, calendar: calendar)
    }

    @Test func thePastIsNotAnnounced() {
        let entries = [ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 9)),
                       ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 11))]
        #expect(plan(entries, now: date(23, 10)).map(\.fireAt) == [date(23, 11)])
    }

    @Test func closeOnesAreOneNotificationAfterTheLastOfThem() {
        let a = ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 11, 0))
        let b = ReminderPlanner.Entry(gameID: .cutting, dueAt: date(23, 11, 4))
        let c = ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 11, 9))
        let result = plan([c, b, a], now: date(23, 10))
        #expect(result.map(\.fireAt) == [date(23, 11, 4), date(23, 11, 9)])
        #expect(result.first?.itemIDs == [a.id, b.id])
    }

    @Test func quietHoursMoveOnlyWhatTheAppTimed() {
        let chosen = ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 23), isFlexible: false)
        let flexible = ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 23, 30), isFlexible: true)
        let early = ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(24, 3), isFlexible: true)
        #expect(plan([chosen], now: date(23, 10)).map(\.fireAt) == [date(23, 23)])
        #expect(plan([flexible, early], now: date(23, 10)).map(\.fireAt) == [date(24, 8)])
    }

    @Test func untilMorningIsTheNextEightOClock() {
        #expect(WaitChoice.morning.date(from: date(23, 22), calendar: calendar) == date(24, 8))
        #expect(WaitChoice.morning.date(from: date(24, 1), calendar: calendar) == date(24, 8))
        #expect(WaitChoice.tenMinutes.date(from: date(23, 22), calendar: calendar) == date(23, 22, 10))
    }

    /// 8:00 stays 8:00 on the wall clock when the clocks change (29 March 2026).
    @Test func morningSurvivesTheClockChange() {
        let night = calendar.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23))!
        let morning = WaitChoice.morning.date(from: night, calendar: calendar)
        #expect(calendar.component(.hour, from: morning) == 8)
        #expect(calendar.component(.day, from: morning) == 29)
        #expect(morning.timeIntervalSince(night) == 8 * 3600)
    }

    @Test func neverMoreThanTheCap() {
        let entries = (0..<60).map { ReminderPlanner.Entry(gameID: .waitingRoom, dueAt: date(23, 11).addingTimeInterval(Double($0) * 600)) }
        let result = plan(entries, now: date(23, 10))
        #expect(result.count == ReminderPlanner.cap)
        #expect(result.first?.fireAt == date(23, 11))
    }
}

@MainActor
@Suite("Mini: store and flow", .serialized)
struct MiniStoreTests {
    /// The context does not keep its container alive, so tests hold on to it.
    private func makeContainer() throws -> ModelContainer { try PersistenceController.makeContainer(inMemory: true) }

    private func letter(_ context: ModelContext, due: Date, text: String = "very private words") -> ReturnItem {
        let item = ReturnItem(gameID: .waitingRoom, text: text, dueAt: due)
        item.wantsReminder = true
        context.insert(item)
        try? context.save()
        return item
    }

    @Test func favouritesKeepTheirOrder() throws {
        let container = try makeContainer()
        let context = container.mainContext
        MiniStore.toggleFavourite(.cutting, context)
        MiniStore.toggleFavourite(.slowerRhythm, context)
        MiniStore.toggleFavourite(.waitingRoom, context)
        #expect(MiniStore.favourites(context) == [.cutting, .slowerRhythm, .waitingRoom])
        let order = MiniStore.moved(.waitingRoom, to: .cutting, in: MiniStore.favourites(context))
        MiniStore.reorderFavourites(order, context)
        #expect(MiniStore.favourites(context) == [.waitingRoom, .cutting, .slowerRhythm])
        #expect(MiniStore.moved(.waitingRoom, to: .slowerRhythm, in: order) == [.cutting, .slowerRhythm, .waitingRoom])
        MiniStore.toggleFavourite(.cutting, context)
        #expect(MiniStore.favourites(context) == [.waitingRoom, .slowerRhythm])
        #expect(try context.fetchCount(FetchDescriptor<MiniState>()) == 3)
    }

    @Test func recentActivitiesNewestFirstAndOnlyWithConsent() throws {
        let container = try makeContainer()
        let context = container.mainContext
        MiniStore.markPlayed(.cutting, context, now: Date(timeIntervalSince1970: 100))
        MiniStore.markPlayed(.waitingRoom, context, now: Date(timeIntervalSince1970: 200))
        #expect(MiniStore.recent(context) == [.waitingRoom, .cutting])
        ProfileStore.current(context).storeHistory = false
        MiniStore.markPlayed(.slowerRhythm, context)
        #expect(MiniStore.recent(context) == [.waitingRoom, .cutting])
    }

    @Test func theLatestRatingCountsForTwoHours() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let now = Date()
        #expect(MiniStore.recentIntensity(context, now: now) == nil)
        context.insert(JournalEntry(createdAt: now.addingTimeInterval(-3 * 3600), intensity: 9))
        #expect(MiniStore.recentIntensity(context, now: now) == nil)
        context.insert(JournalEntry(createdAt: now.addingTimeInterval(-3600), intensity: 8))
        let session = EmergencySession(startedAt: now.addingTimeInterval(-1800))
        session.initialIntensity = 9
        session.finalIntensity = 4
        context.insert(session)
        #expect(MiniStore.recentIntensity(context, now: now) == 4)
    }

    @Test func aDrawLeadsThroughTheActivityToASoftEnding() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.draw, context: container.mainContext)
        #expect(flow.phase == .draw)
        let offered = try #require(flow.offered)
        flow.accept()
        #expect(flow.phase == .playing(offered))
        flow.finish("Done")
        #expect(flow.current == offered)
        flow.rate(.lighter)
        #expect(flow.phase == .ending)
    }

    @Test func worseOffersTwoThingsThatNeedNoThinking() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.game(.cutting), context: container.mainContext)
        flow.finish("Done")
        flow.rate(.worse)
        #expect(flow.phase == .other(worse: true))
        #expect(flow.offers.count == 2)
        for offer in flow.offers {
            switch offer {
            case .game(let id): #expect(MiniCatalog.game(id).moment == .burst)
            case .exercise(let id): #expect(ExerciseCatalog.exercise(id).kind != .thinking)
            }
        }
    }

    @Test func veryStrongSkipsTheChoice() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.draw, context: container.mainContext)
        flow.playStrong()
        let game = try #require(flow.current)
        #expect(MiniCatalog.game(game).moment == .burst)
    }

    @Test func remindersFollowTheStoreAndCarryNoPrivateText() async throws {
        let container = try makeContainer()
        let context = container.mainContext
        let center = FakeReminderCenter()
        let reminders = Reminders(center: center)
        let item = letter(context, due: Date().addingTimeInterval(600))
        reminders.sync(context)
        #expect(center.pending.map(\.itemIDs) == [[item.id]])

        let planned = try #require(center.pending.first)
        #expect(!String(describing: planned).contains("private"))
        for language in [AppLanguage.pl, .en] {
            #expect(SystemReminderCenter.body(for: planned, showsName: false, language) == L10n.tr("reminder.body", language))
            #expect(SystemReminderCenter.body(for: planned, showsName: true, language) == L10n.tr("mini.waitingRoom.name", language))
        }

        item.wantsReminder = false
        reminders.sync(context)
        #expect(center.pending.isEmpty)
    }

    @Test func snoozeMovesTheItemAnHourOn() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let center = FakeReminderCenter()
        let item = letter(context, due: Date().addingTimeInterval(-5))
        let now = Date()
        Reminders(center: center).snooze([item.id], context: context, now: now)
        #expect(item.dueAt == now.addingTimeInterval(3600))
        #expect(center.pending.map(\.fireAt) == [now.addingTimeInterval(3600)])
    }

    @Test func aRefusedPermissionIsRemembered() async {
        let center = FakeReminderCenter()
        center.answer = false
        let reminders = Reminders(center: center)
        await reminders.ask()
        #expect(reminders.permission == .denied)
    }

    @Test func oldItemsAskAgainOnlyAfterTwoWeeks() throws {
        let item = ReturnItem(gameID: .waitingRoom, text: "a", dueAt: Date(timeIntervalSince1970: 0))
        let twoWeeks = ReturnItem.staleAfter
        #expect(!item.isStale(Date(timeIntervalSince1970: twoWeeks)))
        #expect(item.isStale(Date(timeIntervalSince1970: twoWeeks + 1)))
        item.keptAt = Date(timeIntervalSince1970: twoWeeks)
        #expect(!item.isStale(Date(timeIntervalSince1970: twoWeeks + 100)))
    }

    /// A new model that the eraser forgets would leave private words behind.
    @Test func deleteAllDataLeavesNothingOfAnyModel() throws {
        let container = try makeContainer()
        let context = container.mainContext
        MiniStore.toggleFavourite(.cutting, context)
        _ = letter(context, due: Date())
        context.insert(JournalEntry(intensity: 3))
        context.insert(TriggerItem(name: "a"))
        context.insert(ToolkitItem(kind: ToolkitItem.planKind))
        context.insert(TrustedContact(name: "Sam", phone: "1"))
        context.insert(EmergencySession())
        context.insert(StageResult(orderIndex: 0, stageKey: "a", exerciseID: nil, completion: .completed))
        context.insert(ExerciseFeedback(exerciseID: .tenseRelease, rating: .helped))
        _ = ProfileStore.crisisPlan(context)
        ProfileStore.current(context).reminderShowsName = true
        try context.save()

        func count<T: PersistentModel>(_ type: T.Type) throws -> Int { try context.fetchCount(FetchDescriptor<T>()) }
        for type in PersistenceController.modelTypes {
            #expect(try count(type) > 0, "\(type) is not covered by this test")
        }
        try DataEraser.deleteAll(in: context)
        for type in PersistenceController.modelTypes where type != UserProfile.self {
            #expect(try count(type) == 0, "\(type) survives deleting all data")
        }
        #expect(ProfileStore.current(context).reminderShowsName == false)
    }

    /// The store of the build without mini activities opens with everything in it.
    @Test func anOlderStoreOpensWithoutLosses() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Steady.store")
        let added: [any PersistentModel.Type] = [MiniState.self, ReturnItem.self]
        do {
            let older = Schema(PersistenceController.modelTypes.filter { type in !added.contains { $0 == type } })
            let container = try ModelContainer(for: older, configurations: ModelConfiguration("Steady", schema: older, url: url))
            let entry = JournalEntry(intensity: 6)
            entry.note = "kept"
            container.mainContext.insert(entry)
            try container.mainContext.save()
        }
        let schema = PersistenceController.schema
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration("Steady", schema: schema, url: url))
        #expect(try container.mainContext.fetch(FetchDescriptor<JournalEntry>()).map(\.note) == ["kept"])
        MiniStore.toggleFavourite(.cutting, container.mainContext)
        #expect(MiniStore.favourites(container.mainContext) == [.cutting])
    }
}

@Suite("Mini: sounds and colours")
struct MiniFeelTests {

    @Test func soundsAreShortSoftAndEndInSilence() {
        for tone in MiniTone.allCases {
            let samples = MiniSound.render(tone, rate: 44_100)
            #expect(samples.count < 44_100)
            #expect((samples.map { abs($0) }.max() ?? 1) <= 0.5)
            #expect(abs(samples.last ?? 1) < 0.01)
        }
    }

    /// Words on every activity background, WCAG AA for normal text.
    @Test func textIsReadableOnEveryBackground() {
        for game in MiniCatalog.all {
            for background in [game.colours.top, game.colours.bottom] {
                #expect(ContrastMath.ratio(Palette.textPrimary.light, background) >= 7, "\(game.id)")
            }
        }
    }
}
