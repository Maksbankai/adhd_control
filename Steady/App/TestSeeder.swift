import Foundation
import SwiftData

/// Applies -uiTesting launch arguments to the in-memory store. DEBUG builds only parse them.
@MainActor
enum TestSeeder {
    static func seed(_ context: ModelContext, profile: UserProfile, launch: LaunchConfig) {
        profile.onboardingCompleted = !launch.showOnboarding
        if let kind = launch.profile { profile.profileKind = kind }
        if let duration = launch.duration { profile.preferredVariant = duration }
        if let breathing = launch.breathing { profile.breathingComfort = breathing }
        if let region = launch.region { profile.regionOverride = region }

        if launch.seed.contains("ifThenPlan") {
            context.insert(ToolkitItem(kind: ToolkitItem.planKind, title: "Argument plan",
                                       ifCue: "I'm in an argument", thenAction: "say \"I need a break\" and leave for 20 minutes",
                                       emotionTag: .anger, isPinned: true, sortIndex: 0))
        }
        if launch.seed.contains("trustedContact") {
            context.insert(TrustedContact(name: "Sam", phone: "07700 900123", canText: true, sortIndex: 0))
        }
        if launch.seed.contains("worseBreathing") {
            let now = Date()
            context.insert(ExerciseFeedback(exerciseID: .breathSlowExhale, rating: .worse,
                                            ratedAt: now.addingTimeInterval(-3 * 86_400),
                                            intensityBefore: 8, intensityAfter: 9))
            context.insert(ExerciseFeedback(exerciseID: .breathSlowExhale, rating: .worse,
                                            ratedAt: now.addingTimeInterval(-86_400),
                                            intensityBefore: 7, intensityAfter: 8))
        }
        if launch.seed.contains("journal") {
            let trigger = TriggerItem(name: "Work email")
            context.insert(trigger)
            let entry = JournalEntry(intensity: 6)
            entry.triggerNames = ["Work email"]
            entry.note = "Seeded entry"
            context.insert(entry)
        }
        if launch.seed.contains("letterReady") {
            context.insert(ReturnItem(gameID: .waitingRoom, text: "Seeded letter", dueAt: Date().addingTimeInterval(-60),
                                      now: Date().addingTimeInterval(-660)))
        }
        if launch.seed.contains("letterWaiting") {
            context.insert(ReturnItem(gameID: .waitingRoom, text: "Seeded letter", dueAt: Date().addingTimeInterval(3600)))
        }
        let card = Postcard(what: "coffee with Sam", place: .city, sound: "laughter", wish: "buy it")
        for (seed, game, text) in [("noReplyReady", MiniGameID.noReply, ""), ("repairReady", .repair, "Today I will call"),
                                   ("boxReady", .worryBox, "What if they fire me?\nThe rent"),
                                   ("listReady", .tomorrow, "buy bread\ncall back at 11:00"),
                                   ("postcardReady", .weekAhead, card.stored)]
        where launch.seed.contains(seed) {
            context.insert(ReturnItem(gameID: game, text: text, dueAt: Date().addingTimeInterval(-60),
                                      now: Date().addingTimeInterval(-3660)))
        }
        for (seed, game, text) in [("drawerReady", MiniGameID.onlyOne, "call the bank"),
                                   ("bookmarkReady", .bookmark, "halfway through the mail\nread the last sentence")]
        where launch.seed.contains(seed) {
            context.insert(ReturnItem(gameID: game, text: text, dueAt: Date().addingTimeInterval(-60)))
        }
        // Three guesses that all took half as long again, and one thing that was better than expected.
        if launch.seed.contains("guesses") {
            for day in 1...3 {
                let id = GuessStore.start(.howLong, expected: 20, dueAt: Date(), now: Date().addingTimeInterval(Double(-day) * 86_400), context)
                GuessStore.finish(id, actual: 30, context)
            }
            let id = GuessStore.start(.niceGuess, what: "a warm shower", expected: 2, dueAt: Date(), context)
            GuessStore.finish(id, actual: 6, context)
        }
        if launch.seed.contains("clockRunning") {
            _ = GuessStore.start(.howLong, expected: 20, dueAt: Date().addingTimeInterval(-10), now: Date().addingTimeInterval(-90), context)
        }
        if launch.seed.contains("goodMoments") {
            context.insert(GoodMoment(MomentPicture([0, 2, 0, 0]), now: Date().addingTimeInterval(-86_400)))
            context.insert(GoodMoment(MomentPicture([2, 1, 1, nil])))
        }
        if launch.seed.contains("keepsakes") {
            context.insert(Keepsake(person: "Ola", words: "Fajnie, że jesteś. Bez ciebie byłoby pusto.", photo: nil))
            context.insert(Keepsake(person: "Kuba", words: "Dobrze się z tobą gada.", photo: nil))
        }
        if launch.seed.contains("thread") {
            ThreadStore.keep(["stary rock", "deszcz na asfalcie", "głupie memy", "rozplątać kable"], context)
        }
        if launch.seed.contains("miniFavourites") {
            for game in [MiniGameID.waitingRoom, .cutting] { MiniStore.toggleFavourite(game, context) }
        }
        try? context.save()
    }
}
