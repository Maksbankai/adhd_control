import CoreGraphics
import Foundation
import Testing
@testable import Steady

/// 32–38: the logic behind the seven activities with a thought inside.
@Suite("Mini: concepts")
struct MiniConceptTests {

    // MARK: 32

    @Test func theLightFindsFourPeopleAndThenItIsClear() {
        var hall = Spotlight()
        let found = hall.point(at: Spotlight.me)
        #expect(!found && hall.lit == nil, "On the stage there is nobody else")
        for step in 1...Spotlight.enough {
            #expect(!hall.isDone)
            _ = hall.point(at: hall.next())
            #expect(hall.seen.count == step, "The button lit the same person twice")
        }
        #expect(hall.isDone)
        let again = hall.point(at: Spotlight.heads[hall.lit!])
        #expect(!again, "Staying on somebody is not finding them again")
        for corner in [CGPoint(x: -50, y: -50), CGPoint(x: 900, y: 900)] {
            let inside = Spotlight.inside(corner)
            #expect(CGRect(origin: .zero, size: Spotlight.size).contains(inside))
        }
    }

    // MARK: 33

    @Test func thePageTearsLowerTheLaterItIsAndAlwaysLeavesTwoParts() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))
        let cuts = try (0..<24).map { hour in
            DaySheet(now: try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 4, hour: hour, minute: 30))),
                     calendar: calendar).cut
        }
        #expect(cuts.allSatisfy { (150...270).contains($0) })
        #expect(cuts[12] < cuts[14] && cuts[14] < cuts[16])
        let edge = DaySheet().edge
        #expect(edge.first?.x == 0 && edge.last?.x == DaySheet.size.width)
    }

    // MARK: 34

    @Test func aGrainStaysAndGeneralisationsFall() throws {
        let pieces = CriticismSieve.split("Znowu spóźniony raport. Z tobą to zawsze tak, nic nie umiesz dopilnować.")
        #expect(pieces.map(\.isDust) == [false, true, true])
        #expect(pieces.first?.grain == "Spóźniony raport")
        #expect(pieces.first?.words == "Znowu spóźniony raport", "What was said is not changed")
        let english = CriticismSieve.split("The report is late again. It is always like this with you, you are so lazy!")
        #expect(english.map(\.isDust) == [false, true, true])
        #expect(english.first?.grain == "The report is late")
    }

    @Test(arguments: ["Jesteś beznadziejna", "nigdy", "Wszystko psujesz", "Jesteś taki dziecinny", "you're useless", "You never do anything, everything is on me"])
    func contemptIsDust(_ words: String) {
        #expect(CriticismSieve.split(words).contains { $0.isDust })
    }

    @Test(arguments: ["Jesteś spóźniona", "You are late", "W mailu brakuje załącznika", "Za głośno mówisz w biurze"])
    func aPlainFactIsAGrain(_ words: String) {
        #expect(CriticismSieve.split(words).allSatisfy { !$0.isDust }, "\(words)")
    }

    @Test func anyTextFitsIntoTheSieve() {
        #expect(CriticismSieve.split("").isEmpty)
        #expect(CriticismSieve.split(" ... !! ").isEmpty)
        #expect(CriticismSieve.split("a. b. c. d. e. f. g.").count == CriticismSieve.limit)
        #expect(CriticismSieve.split(String(repeating: "za długo ", count: 200)).allSatisfy { $0.words.count <= CriticismSieve.longest })
        #expect(!CriticismSieve.split(L10n.tr("mini.sieve.sample.text", .pl)).filter { !$0.isDust }.isEmpty)
        #expect(!CriticismSieve.split(L10n.tr("mini.sieve.sample.text", .en)).filter { !$0.isDust }.isEmpty)
    }

    // MARK: 37

    @Test func theChainHoldsTheDoor() {
        #expect(DoorChain.held(-40) == 0)
        #expect(DoorChain.held(50) == 50)
        #expect(DoorChain.held(500) < DoorChain.some.gap + 30, "The door opens further than the chain lets it")
        for place in DoorChain.allCases { #expect(DoorChain.nearest(place.gap + 10) == place) }
    }

    // MARK: 38

    @Test func beadsStayOnTheBoardAndStandInARow() {
        for count in 1...BeadString.prompts {
            let loose = BeadString(beads: CGFloat(count), count: count, pull: 0)
            let tight = BeadString(beads: CGFloat(count), count: count, pull: 1)
            for index in 0..<count {
                #expect((30...330).contains(loose.bead(index).x))
                #expect((30...330).contains(tight.bead(index).x))
                #expect(tight.bead(index).y == tight.bead(0).y)
            }
            #expect(loose.points.count == count + 2)
            #expect(tight.needle.x > BeadString.size.width, "The needle is still in the way")
        }
        // A new bead starts where the thread already is, so the thread does not jump.
        let before = BeadString(beads: 1.001, count: 2, pull: 0)
        #expect(abs(before.bead(1).y - before.needle.y) < 1)
    }

    // MARK: All

    @Test func noneOfThemIsForAVeryStrongMoment() {
        for id in [MiniGameID.spotlight, .secondHalf, .sieve, .hanger, .knock, .doorChain, .thread] {
            let game = MiniCatalog.game(id)
            #expect(game.moment != .burst)
            #expect(game.range.upperBound < MiniPicker.strong)
        }
    }

    @Test func textsPutTogetherFromPartsAllExist() {
        var keys = (0..<SpotlightView.thoughts).map { "mini.light.thought.\($0)" }
        keys += ["title", "each", "nobody"].flatMap { ["mini.light.\($0)", "mini.light.\($0).sub"] }
        keys += SecondHalfView.things.map { "mini.half.thing.\($0)" }
        keys += ["shake", "one", "many", "none", "use"].flatMap { ["mini.sieve.\($0)", "mini.sieve.\($0).sub"] }
        keys += SieveView.answers.map { "mini.sieve.answer.\($0)" }
        keys += HangerView.masks.map { "mini.hanger.mask.\($0)" } + HangerView.real.map { "mini.hanger.real.\($0)" }
        keys += (0..<KnockView.boxes).flatMap { ["mini.knock.box.\($0)", "mini.knock.box.\($0).answer"] }
        keys += (0..<KnockView.messages).map { "mini.knock.message.\($0)" }
        keys += DoorChain.requests.map { "mini.chain.\($0)" }
        keys += DoorChain.allCases.map { "mini.chain.place.\($0.rawValue)" }
        for request in DoorChain.requests + ["own"] { keys += DoorChain.allCases.map { "mini.chain.\(request).\($0.rawValue)" } }
        for prompt in 0..<BeadString.prompts {
            keys.append("mini.thread.ask.\(prompt)")
            keys += (0..<ThreadView.ideas).map { "mini.thread.ask.\(prompt).\($0)" }
        }
        for key in keys {
            for language in [AppLanguage.pl, .en] { #expect(L10n.tr(key, language) != key, "missing \(key)") }
        }
    }
}
