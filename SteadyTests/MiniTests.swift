import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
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
        #expect(calm == [.weekAhead, .doorChain, .noReply, .camera, .twoTruths, .oneSentence, .repair, .spotlight, .sieve,
                         .voiceNote, .byName, .worryBox, .justSound, .thread, .cutting, .onlyOne, .howLong, .bookmark,
                         .secondHalf, .knock, .rehearsal, .exactWord, .hanger, .stayGood, .niceGuess])
        #expect(!calm.contains(.tomorrow))
        #expect(MiniPicker.candidates(.init(intensity: 1, hour: 23)).map(\.id).contains(.tomorrow))
        #expect(MiniPicker.candidates(.init(hour: 22)).count == MiniCatalog.all.count)
    }

    private let three = [MiniGameID.slowerRhythm, .waitingRoom, .cutting].map(MiniCatalog.game)

    @Test func recentlyPlayedComesBackLast() {
        var rng = SeededGenerator(state: 3)
        for _ in 0..<200 {
            let picked = MiniPicker.pick(.init(recent: [.cutting, .waitingRoom]), games: three, using: &rng)
            #expect(picked == .slowerRhythm)
            // Everything was played: the one played longest ago is offered.
            let oldest = MiniPicker.pick(.init(recent: [.cutting, .slowerRhythm, .waitingRoom]), games: three, using: &rng)
            #expect(oldest == .waitingRoom)
        }
    }

    @Test func anotherOneGoesThroughAllBeforeRepeating() {
        var rng = SeededGenerator(state: 4)
        for _ in 0..<100 {
            var shown: [MiniGameID] = []
            for _ in MiniCatalog.all {
                if let id = MiniPicker.pick(.init(hour: 22), shown: shown, using: &rng) { shown.append(id) }
            }
            #expect(Set(shown).count == MiniCatalog.all.count)
            #expect(MiniPicker.pick(.init(hour: 22), shown: shown, using: &rng) != shown.last)
        }
    }

    @Test func favouritesComeUpAboutTwiceAsOften() {
        var rng = SeededGenerator(state: 5)
        var hits = 0
        for _ in 0..<4000 where MiniPicker.pick(.init(favourites: [.cutting]), games: three, using: &rng) == .cutting {
            hits += 1
        }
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
        #expect(WaitChoice.morning.date(from: date(24, 7), calendar: calendar) == date(25, 8))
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

@Suite("Mini: puzzle")
struct PuzzleEngineTests {

    @Test func everyCutFillsTheFrameWithWholePieces() {
        var rng = SeededGenerator(state: 6)
        for _ in 0..<500 {
            let parts = PuzzleEngine.cut(using: &rng)
            let cells = parts.flatMap { $0 }
            #expect(cells.count == PuzzleEngine.columns * PuzzleEngine.rows)
            #expect(Set(cells).count == cells.count)
            #expect(parts.allSatisfy { (3...8).contains($0.count) })
        }
    }

    @Test func hintsAlwaysLeadToTheEnd() {
        var rng = SeededGenerator(state: 7)
        for _ in 0..<200 {
            var engine = PuzzleEngine(using: &rng)
            // Whatever the hands did before.
            for id in engine.pieces.indices {
                engine.turn(id)
                engine.put(id, at: PuzzleCell(x: Int.random(in: 0..<5, using: &rng), y: Int.random(in: 0..<4, using: &rng)))
            }
            var hints = 0
            while !engine.isDone, hints < 20 {
                engine.hint()
                hints += 1
            }
            #expect(engine.isDone)
            #expect(hints <= engine.pieces.count)
            #expect(Set(engine.pieces.flatMap(\.covered)).count == PuzzleEngine.columns * PuzzleEngine.rows)
        }
    }

    @Test func piecesNeverOverlapOrStickOut() {
        var rng = SeededGenerator(state: 8)
        var engine = PuzzleEngine(using: &rng)
        let isPlaced = engine.put(0, at: PuzzleCell(x: 5, y: 0))
        #expect(!isPlaced)
        #expect(engine.pieces[0].place == nil)
        for _ in 0..<2000 {
            let id = Int.random(in: 0..<engine.pieces.count, using: &rng)
            if Bool.random(using: &rng) { engine.turn(id) }
            engine.put(id, at: PuzzleCell(x: Int.random(in: -1..<5, using: &rng), y: Int.random(in: -1..<4, using: &rng)))
            let covered = engine.pieces.flatMap(\.covered)
            #expect(Set(covered).count == covered.count)
            #expect(covered.allSatisfy { (0..<PuzzleEngine.columns).contains($0.x) && (0..<PuzzleEngine.rows).contains($0.y) })
        }
    }

    @Test func fourTurnsAreAFullCircle() {
        var rng = SeededGenerator(state: 9)
        var engine = PuzzleEngine(using: &rng)
        let before = Set(engine.pieces[0].cells)
        for _ in 0..<4 { engine.turn(0) }
        #expect(Set(engine.pieces[0].cells) == before)
    }
}

@Suite("Mini: words and questions")
struct MiniWordsTests {

    private func isTranslated(_ key: String) -> Bool {
        L10n.tr(key, .pl) != key && L10n.tr(key, .en) != key
    }

    @Test func everyFeelingHasAWordAMeaningAndItsOwnPlace() {
        #expect(FeelingMap.words.count == 24)
        #expect(Set(FeelingMap.words.map(\.id)).count == 24)
        for word in FeelingMap.words {
            #expect(isTranslated("mini.word.\(word.id)"), "\(word.id)")
            #expect(isTranslated("mini.word.\(word.id).means"), "\(word.id)")
            for aspect in [1.0, 1.4] {
                #expect(FeelingMap.nearest(x: word.x, y: word.y, aspect: aspect).id == word.id)
            }
        }
    }

    @Test func aSavedFeelingReadsAsAWordInTheJournal() {
        #expect(FeelingMap.title(stored: "word.shame") == L10n.tr("mini.word.shame"))
        #expect(FeelingMap.title(stored: "Ashamed") == nil)
        #expect(FeelingMap.title(stored: "word.nothing") == nil)
    }

    @Test func theFoodQuestionCanBeSwitchedOff() {
        #expect(ExtraWeight.questions(asksAboutFood: true).count == 6)
        #expect(ExtraWeight.questions(asksAboutFood: false) == [.sleep, .thirst, .pain, .noise, .noBreak])
        for weight in ExtraWeight.allCases {
            for part in ["ask", "name", "do"] {
                #expect(isTranslated("mini.weight.\(weight.rawValue).\(part)"), "\(weight) \(part)")
            }
        }
    }

    @Test func textsPutTogetherFromPartsAllExist() {
        for thing in RoomThing.allCases {
            #expect(isTranslated("mini.room.\(thing.rawValue)") && isTranslated("mini.room.\(thing.rawValue).do"), "\(thing)")
        }
        for count in 1...RoomThing.allCases.count { #expect(isTranslated("mini.room.less.\(count)")) }
        for thing in ColderWarmerView.things { #expect(isTranslated("mini.warm.thing.\(thing)"), "\(thing)") }
        for ask in 0..<4 { #expect(isTranslated("mini.warm.ask.\(ask)")) }
        for sticker in 1...StickerBoard.count { #expect(isTranslated("mini.sense.sticker.\(sticker)")) }
        for feeling in MakesSenseView.Feeling.allCases {
            #expect(isTranslated("mini.sense.\(feeling.rawValue)"))
            #expect(feeling.reasons.count == 4 && feeling.reasons.allSatisfy { !$0.hasPrefix("mini.") }, "\(feeling)")
        }
    }

    /// Two things to tap on the picture must not lie on top of each other.
    @Test func thingsInTheRoomHaveTheirOwnPlaces() {
        let picture = CGRect(origin: .zero, size: RoomView.size)
        for thing in RoomThing.allCases {
            #expect(picture.contains(thing.area), "\(thing)")
            for other in RoomThing.allCases where other != thing {
                #expect(!thing.area.intersects(other.area), "\(thing) lies on \(other)")
            }
        }
    }
}

@Suite("Mini: thoughts that go round")
@MainActor
struct MiniLoopTests {

    private func isTranslated(_ key: String) -> Bool { L10n.tr(key, .pl) != key && L10n.tr(key, .en) != key }

    @Test func aPostcardComesBackAsItWas() {
        let card = Postcard(what: "kawa z „Olą”", place: .water, isEvening: true, sound: "wiatr", wish: "to kupić")
        #expect(Postcard(stored: card.stored) == card)
        #expect(Postcard(stored: "just words") == nil)
    }

    @Test func linesStaySeparateWhateverIsTyped() {
        #expect(TextLines.split(TextLines.join(["one\ntwo", " three ", ""])) == ["one two", "three"])
        #expect(TextLines.split("").isEmpty)
    }

    @Test func worriesGetAnEarlyEveningHourThatIsStillAhead() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))
        func at(_ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)))
        }
        #expect(try WorryHour.options(at(24, 12), calendar: calendar) == [at(24, 17), at(24, 18), at(24, 19)])
        #expect(try WorryHour.options(at(24, 17, 45), calendar: calendar) == [at(24, 19), at(25, 17), at(25, 18)])
        #expect(try WorryHour.options(at(24, 23), calendar: calendar) == [at(25, 17), at(25, 18), at(25, 19)])
        #expect(try WorryHour.tomorrow(like: at(20, 18), now: at(24, 18, 5), calendar: calendar) == at(25, 18))
    }

    @Test(arguments: ["porażka", "leń", "dziwak", "za dużo", "śmieć", "żart", "loser", "father", "deadline", "studied", "powieść",
                      "zdążyć na pociąg", "zabierasz mi czas", "zabieg", "hang out with them"])
    func ordinaryWordsAreFine(word: String) {
        #expect(WordGuard.check(word) == .fine)
    }

    @Test(arguments: ["śmierć", "Smierc", "zabić się", "umrzeć", "samobójca", "kill myself", "self-harm", "DEAD",
                      "zabiję się", "chcę się pociąć", "pocięłam się", "hang myself"])
    func deathAndSelfHarmLeadToHelp(word: String) {
        #expect(WordGuard.check(word) == .danger)
    }

    @Test(arguments: ["gruba", "tłusty", "świnia", "brzydki", "fat", "ugly", "gwałt", "jedzenie"])
    func theBodyFoodAndViolenceAreNotForPlaying(word: String) {
        #expect(WordGuard.check(word) == .leave)
    }

    @Test func theOfferedWordsPassTheGuard() {
        for word in JustSoundView.words {
            #expect(isTranslated("mini.sound.word.\(word)"))
            for language in [AppLanguage.pl, .en] {
                let text = L10n.tr("mini.sound.word.\(word)", language)
                #expect(WordGuard.check(text) == .fine && text.count <= 14, "\(text)")
            }
        }
    }

    @Test func aRecordingLeavesNothingBehind() async throws {
        let note = VoiceNote(isFake: true, speed: 20)
        try Data([1]).write(to: VoiceNote.file)
        #expect(await note.record())
        #expect(note.state == .recording)
        for _ in 0..<60 where note.length < 5 { try await Task.sleep(for: .milliseconds(50)) }
        note.finish()
        #expect(note.state == .ready && !note.levels.isEmpty)
        note.play()
        #expect(note.state == .playing)
        note.erase()
        #expect(note.state == .empty && note.levels.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: VoiceNote.file.path))
    }

    @Test func aSlipOfTheFingerIsNotAMessage() async {
        let note = VoiceNote(isFake: true)
        _ = await note.record()
        note.finish()
        #expect(note.state == .empty)
    }

    @Test func aRecordingStopsAfterAMinute() async throws {
        let note = VoiceNote(isFake: true, speed: 400)
        _ = await note.record()
        for _ in 0..<60 where note.state == .recording { try await Task.sleep(for: .milliseconds(50)) }
        #expect(note.state == .ready)
        #expect(note.length == VoiceNote.longest)
        note.erase()
    }

    @Test func textsPutTogetherFromPartsAllExist() {
        var keys = WeekAheadView.plans.map { "mini.week.what.\($0)" }
        keys += WeekAheadView.smallThings.map { "mini.week.small.\($0)" }
        keys += WeekAheadView.sounds.map { "mini.week.sound.\($0)" }
        keys += WeekAheadView.wishes.map { "mini.week.wish.\($0)" }
        keys += ["what", "small", "sound", "wish"].flatMap { ["mini.week.\($0)", "mini.week.\($0).sub"] }
        keys += Postcard.Place.allCases.map { "mini.week.place.\($0.rawValue)" }
        for (question, answers) in zip(ByNameView.questions, ByNameView.answers) {
            keys += ["mini.name.\(question)"] + answers.map { "mini.name.\(question).\($0)" }
        }
        keys += (0..<TomorrowView.most).map { "mini.tomorrow.ask.\($0)" }
        keys += TomorrowView.examples.map { "mini.tomorrow.example.\($0)" }
        for key in keys { #expect(isTranslated(key), "missing \(key)") }
    }
}

@Suite("Mini: people who hurt")
@MainActor
struct MiniHurtTests {

    @Test func aStoryFallsIntoSentences() {
        #expect(CameraStory.sentences(from: "He left. He hates me!") == ["He left.", "He hates me!"])
        #expect(CameraStory.sentences(from: "  \n ").isEmpty)
        #expect(CameraStory.sentences(from: String(repeating: "A b c. ", count: 30)).count <= 6)
    }

    @Test func butIsFoundOnlyAsAWord() {
        #expect(RepairText.hasBut("Przepraszam, ale to przez ciebie"))
        #expect(RepairText.hasBut("Sorry, but you started"))
        #expect(!RepairText.hasBut("Dalej to naprawiam"))
        #expect(!RepairText.hasBut("The button fell off"))
    }

    @Test func everyPartOfTheApologyIsASentence() {
        #expect(RepairText.sentence("I shouted ") == "I shouted.")
        #expect(RepairText.sentence("I shouted!") == "I shouted!")
    }

    @Test func eveningIsOfferedOnlyWhileItIsStillAhead() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))
        func at(_ hour: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: hour)))
        }
        #expect(try WaitChoice.phone(at(12), calendar: calendar) == [.halfHour, .hour, .evening])
        #expect(try WaitChoice.phone(at(21), calendar: calendar) == [.halfHour, .hour, .morning])
        #expect(try WaitChoice.phone(at(1), calendar: calendar) == [.halfHour, .hour, .morning])
        #expect(try WaitChoice.promise(at(12), calendar: calendar) == [.hour, .evening, .morning])
        #expect(try WaitChoice.promise(at(19), calendar: calendar) == [.hour, .morning])
        #expect(try WaitChoice.evening.date(from: at(12), calendar: calendar) == at(20))
    }

    @Test func everySentenceOnTheWheelsReadsWhole() {
        for language in [AppLanguage.pl, .en] {
            var all = Set<String>()
            for you in 1...OneSentenceView.options {
                for me in 1...OneSentenceView.options {
                    for we in 1...OneSentenceView.options {
                        let sentence = OneSentenceView.sentence([you, me, we], language)
                        #expect(!sentence.contains("mini.") && !sentence.contains("%"))
                        #expect(sentence.hasSuffix("?"))
                        all.insert(sentence)
                    }
                }
            }
            #expect(all.count == 125)
        }
        #expect(OneSentenceView.sentence([1, 1, 1], .pl)
                == "Rozumiem, że masz dużo na głowie, a mnie zabolały te słowa. Czy możemy pogadać wieczorem?")
    }

    @Test func textsPutTogetherFromPartsAllExist() {
        var keys = NoReplyView.reasons.map { "mini.silent.\($0)" }
        keys += (1...TwoTruthsView.pairs).flatMap { ["mini.truths.\($0).a", "mini.truths.\($0).b"] }
        keys += RepairView.parts.flatMap { ["mini.repair.\($0)", "mini.repair.\($0).sub", "mini.repair.\($0).1", "mini.repair.\($0).2"] }
        keys += WaitChoice.allCases.map { "mini.wait.when.\($0.rawValue)" }
        keys += ["halfHour", "hour", "evening", "morning"].map { "mini.wait.at.\($0)" }
        for key in keys {
            #expect(L10n.tr(key, .pl) != key && L10n.tr(key, .en) != key, "missing \(key)")
        }
        // The app's own apologies follow its own advice.
        for part in RepairView.parts {
            for number in 1...2 { #expect(!RepairText.hasBut(L10n.tr("mini.repair.\(part).\(number)", .pl))) }
        }
    }

    @Test func aPhotoGetsSmallAndLosesItsPlace() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 2400, height: 1600), format: format).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2400, height: 1600))
        }
        let png = try #require(big.pngData())
        let small = try #require(PhotoShrinker.jpeg(from: png))
        let image = try #require(UIImage(data: small))
        #expect(max(image.size.width, image.size.height) * image.scale <= 900)
        #expect(small.count < 300_000)
        #expect(PhotoShrinker.jpeg(from: Data([1, 2, 3])) == nil)
    }
}

@Suite("Mini: order and a calm minute")
@MainActor
struct MiniOrderTests {

    private func isTranslated(_ key: String) -> Bool { L10n.tr(key, .pl) != key && L10n.tr(key, .en) != key }

    @Test func theRulerIsMadeOfThePersonsOwnGuesses() {
        let slow = [20.0, 10, 30].map { TimeRuler.Pair(expected: $0, actual: $0 * 1.5) }
        #expect(TimeRuler.usual(for: 20, history: slow) == 30)
        #expect(TimeRuler.usual(for: 60, history: slow) == 90)
        #expect(TimeRuler.usual(for: 20, history: Array(slow.prefix(2))) == nil, "Two guesses say nothing yet")
        // One forgotten clock does not bend the ruler.
        #expect(TimeRuler.usual(for: 20, history: slow + [.init(expected: 5, actual: 600)]) == 30)
        #expect(TimeRuler.usual(for: 20, history: Array(repeating: .init(expected: 10, actual: 10.5), count: 4)) == nil)
    }

    @Test func theHandGoesPastTheHourAndBack() {
        #expect(TimeRuler.turned(20, toMinuteOnDial: 35) == 35)
        #expect(TimeRuler.turned(55, toMinuteOnDial: 5) == 65)
        #expect(TimeRuler.turned(65, toMinuteOnDial: 55) == 55)
        #expect(TimeRuler.turned(5, toMinuteOnDial: 55) == 1)
        #expect(TimeRuler.turned(175, toMinuteOnDial: 10) == TimeRuler.longest)
        #expect(TimeRuler.text(45, lang: .pl) == "45 min")
        #expect(TimeRuler.text(120, lang: .pl) == "2 godz.")
        #expect(TimeRuler.text(75, lang: .en) == "1 h 15 min")
    }

    @Test func thingsComeBackFromTheDrawerInTheDaytime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))
        func at(_ day: Int, _ hour: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
        }
        #expect(try DrawerTime.options(at(24, 12), calendar: calendar) == DrawerTime.allCases)
        #expect(try DrawerTime.options(at(24, 20), calendar: calendar) == [.tomorrow, .week, .never])
        #expect(try DrawerTime.today.date(from: at(24, 12), calendar: calendar) == at(24, 15))
        #expect(try DrawerTime.tomorrow.date(from: at(24, 20), calendar: calendar) == at(25, 10))
        #expect(try DrawerTime.tomorrow.date(from: at(24, 7), calendar: calendar) == at(25, 10))
        #expect(try DrawerTime.tomorrow.date(from: at(25, 1), calendar: calendar) == at(25, 10))
        #expect(try DrawerTime.week.date(from: at(24, 20), calendar: calendar) == at(28, 10))
        #expect(try DrawerTime.never.date(from: at(24, 12), calendar: calendar) == nil)
    }

    @Test func aGoodMomentIsKeptAsItsAnswers() {
        let picture = MomentPicture([0, nil, 2, 1])
        #expect(picture.stored == "0,,2,1")
        #expect(MomentPicture(stored: picture.stored) == picture)
        #expect(picture.next == 1 && picture.count == 3 && !picture.isComplete)
        #expect(MomentPicture(stored: "9,x,1") == MomentPicture([nil, nil, 1]))
        #expect(MomentPicture(stored: "").summary.isEmpty)
        #expect(!picture.summary.contains("mini."))
    }

    @Test func aGuessOfPleasureIsAnsweredKindly() {
        #expect(JoyOutcome(expected: 2, actual: 3) == .better)
        #expect(JoyOutcome(expected: 8, actual: 5) == .worse)
        #expect(JoyOutcome(expected: 5, actual: 5) == .same)
        #expect(JoyOutcome(expected: 3, actual: 1) == .low)
        #expect(JoyOutcome(expected: 0, actual: 0) == .low)
    }

    @Test func textsPutTogetherFromPartsAllExist() {
        var keys = OnlyOneView.examples.map { "mini.one.example.\($0)" }
        keys += DrawerTime.allCases.map { "mini.one.when.\($0.rawValue)" }
        keys += BookmarkView.places.map { "mini.mark.place.\($0)" } + BookmarkView.moves.map { "mini.mark.move.\($0)" }
        keys += ["place", "place.sub", "move", "move.sub"].map { "mini.mark.\($0)" }
        keys += WaitChoice.bookmark.map { "mini.mark.when.\($0.rawValue)" }
        keys += (1...RehearsalView.times).map { "mini.stage.done.\($0)" }
        keys += ["cue", "action"].flatMap { ["mini.stage.\($0)", "mini.stage.\($0).sub", "mini.stage.\($0).placeholder"] }
        keys += MomentPicture.questions.map { "mini.good.\($0)" }
        for question in 0..<MomentPicture.questions.count {
            keys += (0..<MomentPicture.answers).map { MomentPicture.answerKey(question, $0) }
        }
        keys += NiceGuessView.ideas.map { "mini.nice.idea.\($0)" }
        keys += JoyOutcome.allCases.flatMap { ["mini.nice.result.\($0.rawValue)", "mini.nice.result.\($0.rawValue).sub"] }
        for key in keys { #expect(isTranslated(key), "missing \(key)") }
    }
}

@Suite("Mini: store and flow", .serialized)
@MainActor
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
        #expect(Set(flow.offers).count == 2)
        for offer in flow.offers { #expect(MiniCatalog.game(offer).moment == .burst) }
        #expect(flow.otherLook == .things, "Nothing is hidden in a sack when it got worse")
    }

    @Test func theSameLooksDifferentEveryTime() throws {
        let looks = (0..<6).map(MiniFlow.look)
        for (one, next) in zip(looks, looks.dropFirst()) { #expect(one != next) }
        #expect(Set(looks) == Set(MiniFlow.OtherLook.allCases))
        #expect(Set((0..<9).map { MiniFlow.title($0, worse: false) }).count == 7)
        for turn in 0..<12 {
            for worse in [true, false] {
                let key = MiniFlow.title(turn, worse: worse)
                #expect(L10n.tr(key) != key, "\(key) has no text")
            }
        }
        for thing in AwayThing.allCases {
            #expect(L10n.tr("mini.away.\(thing).sub") != "mini.away.\(thing).sub")
        }
    }

    @Test func theSackGoesThroughEverythingBeforeRepeating() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.game(.cutting), context: container.mainContext)
        flow.finish("Done")
        flow.rate(.same)
        let burst = MiniCatalog.all.filter { $0.moment == .burst }.count
        let drawn = flow.offers + (2..<burst).map { _ in flow.nextOffer() }
        #expect(Set(drawn).count == burst)
    }

    @Test func aSuggestionIsForgottenWithTheNextActivity() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.game(.extraWeight), context: container.mainContext)
        flow.suggestion = .exactWord
        flow.finish("Done", asks: false)
        #expect(flow.suggestion == .exactWord)
        flow.play(.exactWord)
        #expect(flow.suggestion == nil)
    }

    @Test func anEmptyAlbumIsNeverOffered() throws {
        let container = try makeContainer()
        let context = container.mainContext
        #expect(MiniStore.unavailable(context) == [.myPeople])
        let keepsake = Keepsake(person: "Sam", words: "a", photo: nil)
        context.insert(keepsake)
        #expect(MiniStore.unavailable(context).isEmpty)
        keepsake.isHidden = true
        try context.save()
        #expect(MiniStore.unavailable(context) == [.myPeople])
    }

    @Test func puttingTheSameThingAsideTwiceOnlyMovesItsTime() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let first = Date().addingTimeInterval(1800), later = Date().addingTimeInterval(3600)
        let id = MiniStore.putAside(nil, .noReply, text: "", dueAt: first, context)
        #expect(MiniStore.putAside(id, .noReply, text: "", dueAt: later, context) == id)
        #expect(try context.fetch(FetchDescriptor<ReturnItem>()).map(\.dueAt) == [later])
        MiniStore.forget(id, context)
        MiniStore.forget(id, context)
        #expect(try context.fetchCount(FetchDescriptor<ReturnItem>()) == 0)
    }

    @Test func helpClosesWithTheNextActivity() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.game(.twoTruths), context: container.mainContext)
        flow.help = .harm
        flow.play(.humming)
        #expect(flow.help == nil)
    }

    @Test func aGuessWaitsIsFinishedAndTeachesTheNextOne() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let start = Date().addingTimeInterval(-3600)
        let id = GuessStore.start(.howLong, expected: 20, dueAt: start.addingTimeInterval(1200), now: start, context)
        #expect(MiniStore.item(id, context) != nil)
        #expect(GuessStore.finished(.howLong, context).isEmpty)
        // One clock at a time: the pearl and the list lead back to the running one.
        #expect(MiniFlow(.game(.howLong), context: context).itemID == id)
        #expect(MiniFlow(.game(.onlyOne), context: context).itemID == nil)
        GuessStore.finish(id, actual: 45, context)
        #expect(MiniStore.item(id, context) == nil)
        #expect(GuessStore.finished(.howLong, context).map(\.actual) == [45])
        #expect(GuessStore.finished(.niceGuess, context).isEmpty)
        let other = GuessStore.start(.howLong, expected: 5, dueAt: Date(), context)
        GuessStore.cancel(other, context)
        #expect(try context.fetchCount(FetchDescriptor<Guess>()) == 1)
    }

    @Test func guessesAreGoneAfterNinetyDays() throws {
        let container = try makeContainer()
        let context = container.mainContext
        for days in [10.0, 89, 91] {
            let now = Date().addingTimeInterval(-days * 86_400)
            GuessStore.finish(GuessStore.start(.howLong, expected: 5, dueAt: now, now: now, context), actual: 5, context)
        }
        #expect(GuessStore.finished(.howLong, context).count == 2)
        GuessStore.removeOld(context)
        #expect(try context.fetchCount(FetchDescriptor<Guess>()) == 2)
    }

    @Test func withoutHistoryNoGuessIsKept() throws {
        let container = try makeContainer()
        let context = container.mainContext
        ProfileStore.current(context).storeHistory = false
        GuessStore.finish(GuessStore.start(.niceGuess, expected: 2, dueAt: Date(), context), actual: 6, context)
        #expect(try context.fetchCount(FetchDescriptor<Guess>()) == 0)
    }

    @Test func aThingThatIsTooBigGoesStraightToTheKnife() throws {
        let container = try makeContainer()
        let flow = MiniFlow(.game(.onlyOne), context: container.mainContext)
        flow.handover = "taxes"
        flow.play(.cutting)
        #expect(flow.task == "taxes")
        flow.play(.cutting)
        #expect(flow.task == nil)
    }

    @Test func remindersNeedPermissionAndOnlyTouchWhatWasAskedFor() async throws {
        let container = try makeContainer()
        let context = container.mainContext
        let due = Date().addingTimeInterval(3600)
        let asked = MiniStore.putAside(nil, .bookmark, text: "a", dueAt: due, context)
        let quiet = MiniStore.putAside(nil, .bookmark, text: "b", dueAt: due, context)
        let center = FakeReminderCenter()
        center.answer = false
        let isRefused = await Reminders(center: center).remind(about: [asked], context) == false
        #expect(isRefused && center.pending.isEmpty)
        center.answer = true
        let isAllowed = await Reminders(center: center).remind(about: [asked], context)
        #expect(isAllowed && center.pending.flatMap(\.itemIDs) == [asked])
        #expect(MiniStore.item(quiet, context)?.wantsReminder == false)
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

    @Test func aThreadIsKeptOnceAndDeletedAtOnce() throws {
        let container = try makeContainer()
        let context = container.mainContext
        #expect(ThreadStore.current(context) == nil)
        ThreadStore.keep(["coffee", "two\nlines"], context)
        #expect(ThreadStore.current(context)?.beads == ["coffee", "two lines"])
        ThreadStore.keep(["cats"], context)
        #expect(ThreadStore.current(context)?.beads == ["cats"])
        #expect(try context.fetchCount(FetchDescriptor<KeptThread>()) == 1, "The old thread is still there")
        ThreadStore.remove(context)
        #expect(ThreadStore.current(context) == nil)
    }

    /// A new model that the eraser forgets would leave private words behind.
    @Test func deleteAllDataLeavesNothingOfAnyModel() throws {
        let container = try makeContainer()
        let context = container.mainContext
        MiniStore.toggleFavourite(.cutting, context)
        _ = letter(context, due: Date())
        context.insert(Keepsake(person: "Sam", words: "a", photo: Data([1])))
        context.insert(Guess(id: UUID(), gameID: .howLong, what: "", expected: 5))
        context.insert(GoodMoment(MomentPicture([0])))
        ThreadStore.keep(["a lullaby"], context)
        context.insert(JournalEntry(intensity: 3))
        context.insert(TriggerItem(name: "a"))
        context.insert(ToolkitItem(kind: ToolkitItem.planKind))
        context.insert(TrustedContact(name: "Sam", phone: "1"))
        context.insert(EmergencySession())
        context.insert(StageResult(orderIndex: 0, stageKey: "a", exerciseID: nil, completion: .completed))
        context.insert(ExerciseFeedback(exerciseID: .tenseRelease, rating: .helped))
        _ = ProfileStore.crisisPlan(context)
        ProfileStore.current(context).reminderShowsName = true
        ProfileStore.current(context).skipsFoodQuestions = true
        ProfileStore.current(context).calledName = "Sam"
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
        #expect(ProfileStore.current(context).skipsFoodQuestions == false)
        #expect(ProfileStore.current(context).calledName.isEmpty)
    }

    /// The store of the build without mini activities opens with everything in it.
    @Test func anOlderStoreOpensWithoutLosses() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Steady.store")
        let added: [any PersistentModel.Type] = [MiniState.self, ReturnItem.self, Keepsake.self, Guess.self, GoodMoment.self, KeptThread.self]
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

    /// The hum is one second played over and over: its end has to meet its beginning.
    @Test func theHumLoopsWithoutAClick() throws {
        let samples = MiniSound.renderHum(rate: 44_100)
        #expect(samples.count == 44_100)
        #expect((samples.map { abs($0) }.max() ?? 1) <= 0.5)
        let step = zip(samples, samples.dropFirst()).map { abs($0 - $1) }.max() ?? 0
        let first = try #require(samples.first), last = try #require(samples.last)
        #expect(abs(first - last) <= step * 1.01)
    }

    @Test func drawingsAreReadFromTheirPathText() {
        #expect(Path(svg: "M10 10h20V30L10 30Z").boundingRect == CGRect(x: 10, y: 10, width: 20, height: 20))
        #expect(Path(svg: "M0 0q5 10 10 0M20-5v.5").boundingRect.minX == 0)
        #expect(Path(svg: "M0 0c0 10 10 10 10 0l-4-4").currentPoint == CGPoint(x: 6, y: -4))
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

/// How words and things are laid out on the screens of the activities.
struct MiniLayoutTests {
    @Test func oneLetterWordsGoWithTheNextWord() {
        #expect("Uczucie jest prawdziwe. A to jest".tidyLines == "Uczucie jest prawdziwe. A\u{00A0}to jest")
        #expect("Oprzyj stopy i w ciszy".tidyLines == "Oprzyj stopy i\u{00A0}w\u{00A0}ciszy")
        #expect("Za 5 minut".tidyLines == "Za 5 minut")
        #expect("".tidyLines == "")
    }

    @Test func stonesOnTheLastScreenDoNotCoverEachOther() {
        for warmths in [[0.35, 0.36, 0.37, 0.38], [0.97, 0.98, 0.99, 1], [0, 0, 0, 0], [0.1, 0.9], []] {
            let places = ColderWarmerKeepsake.places(warmths)
            #expect(places.count == warmths.count)
            for (upper, lower) in zip(places, places.dropFirst()) { #expect(lower - upper >= 36) }
            #expect(places.allSatisfy { $0 >= 0 && $0 <= 194 })
        }
    }
}

/// Sound and vibration of an activity.
@MainActor
struct FeedbackSwitchesTests {
    @Test func theChoiceIsRememberedForEachActivity() throws {
        let name = "FeedbackSwitchesTests"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        let first = FeedbackSwitches("Rhythm", defaults: defaults)
        #expect(first.sound && first.vibration)
        first.sound = false
        let again = FeedbackSwitches("Rhythm", defaults: defaults)
        #expect(!again.sound)
        #expect(again.vibration)
        #expect(FeedbackSwitches("Hum", defaults: defaults).sound)
        defaults.removePersistentDomain(forName: name)
    }
}
