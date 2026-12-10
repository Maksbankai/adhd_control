import Foundation

// Static exercise catalogue. Text comes from docs/03-PRD.md section 8.3.
// All copy, thresholds and gates are [CR]: subject to clinical review.
//
// Excluded on purpose (research rule): venting or punching, jogging/running or other
// solo intense cardio for anger, breath-holds (box breathing), body scan, long
// meditation, expressive writing at peak intensity.
//
// Priors (addendum 2026-12-10, B1): calming techniques start equal. The anger
// meta-analysis found category differences but with heavily overlapping CIs, and
// breathing / muscle relaxation have no separate estimate, so no technique is ranked
// above another by evidence. Order among equals comes from the user's own ratings,
// then the deterministic tie-breaks in RecommendationEngine.
//
// Every auto-pickable Regulate item guides attention (count, pacer, "notice ...")
// instead of silent holding (addendum A4).

enum ExerciseCatalog {
    static func exercise(_ id: ExerciseID) -> Exercise {
        if let found = all.first(where: { $0.id == id }) { return found }
        // Every ExerciseID has a catalogue entry (checked by a unit test).
        return all[0]
    }

    static func exercises(for stage: ExerciseStage) -> [Exercise] {
        all.filter { $0.stage == stage }
    }

    static let all: [Exercise] = regulate + refocus + understand + choose + later

    /// Equal starting prior for calming techniques (addendum B1).
    static let calmingPrior = 600

    // MARK: - Regulate

    static let regulate: [Exercise] = [
        make(.breathSlowExhale, code: "REG-01", name: "Slow out-breath",
             purpose: "Slow your body down with a longer breath out.",
             stage: .regulate, kind: .breathing, index: 0, prior: calmingPrior, seconds: 60, load: .low,
             traits: [.usesBreath, .externallyPaced, .guidedAttention], fits: [.adhd, .bpd], best: 4...10,
             durations: [.quick, .standard, .deep],
             evidence: .moderate, note: "Moderate for stress (healthy samples); preliminary for anger. Breathing has no separate estimate in the anger review. Tested doses were 5 minutes or longer.",
             healthy: true,
             warnings: ["Stop if you feel dizzy, tingly or have chest pain. Breathe normally.",
                        "Focusing on the breath can feel uncomfortable with panic or trauma. You can switch any time.",
                        "This is not a treatment."],
             steps: [
                ExerciseStep(text: "Let's slow things down. Sit or stand comfortably."),
                ExerciseStep(text: "Breathe in through your nose. Follow the circle."),
                ExerciseStep(text: "Now breathe out slowly. Make it longer."),
                ExerciseStep(text: "Count each breath out: one, two, three. At five, start again."),
                ExerciseStep(text: "You're doing fine. Your own pace is okay."),
                ExerciseStep(text: "Dizzy or tingly? Breathe normally. Or switch."),
                ExerciseStep(text: "Well done. Let's check how you feel.")
             ],
             player: .breathing(easy: false)),

        make(.breathEasy, code: "REG-02", name: "Easy breathing",
             purpose: "Let your breath be natural while something steady moves.",
             stage: .regulate, kind: .breathing, index: 1, prior: calmingPrior, seconds: 60, load: .low,
             traits: [.usesBreath, .externallyPaced, .guidedAttention], fits: [.bpd], best: 4...10,
             durations: [.quick, .standard],
             evidence: .theoretical, note: "Based on theory. No counting, no breath control.",
             healthy: false,
             warnings: ["No specific warnings. There is no counting."],
             steps: [
                ExerciseStep(text: "Breathe the way your body wants."),
                ExerciseStep(text: "No counting. Keep your eyes on the circle as it moves."),
                ExerciseStep(text: "Notice the cool air at your nose as you breathe in."),
                ExerciseStep(text: "If you like, let your breath out a little slower."),
                ExerciseStep(text: "You're okay to stop any time."),
                ExerciseStep(text: "Nice. Let's check in.")
             ],
             player: .breathing(easy: true)),

        make(.tenseRelease, code: "REG-03", name: "Relaxation: tense and let go",
             purpose: "Relax your body by gently tensing, then letting go.",
             stage: .regulate, kind: .body, index: 2, prior: calmingPrior, seconds: 75, load: .low,
             traits: [.bodyActive, .guidedAttention], fits: [.adhd, .bpd], best: 5...10,
             durations: [.quick, .standard],
             evidence: .moderate, note: "Moderate for relaxation as a group: in an anger meta-analysis, relaxation activities lowered anger. This exact routine has no separate estimate. Not tested in ADHD or BPD; studied sessions were 5 minutes or longer.",
             healthy: true,
             warnings: ["Skip any painful or injured area.", "Never tense hard. Stop if you get a cramp."],
             steps: [
                ExerciseStep(text: "Let's use your body. Skip any part that hurts.", seconds: 4),
                ExerciseStep(text: "Make two fists. Squeeze gently for 5 seconds.", seconds: 5),
                ExerciseStep(text: "Now let go. Notice your hands. Feel them soften.", seconds: 10),
                ExerciseStep(text: "Lift your shoulders toward your ears. Hold gently.", seconds: 5),
                ExerciseStep(text: "Drop them. Notice the difference.", seconds: 10),
                ExerciseStep(text: "Press your feet into the floor. Hold. Then release.", seconds: 10),
                ExerciseStep(text: "Well done. How do you feel now?")
             ],
             player: .steps),

        make(.letGo, code: "REG-04", name: "Relaxation: just let go",
             purpose: "Relax your body without tensing anything.",
             stage: .regulate, kind: .body, index: 3, prior: calmingPrior, seconds: 90, load: .low,
             traits: [.inwardBodyFocus, .guidedAttention], fits: [.bpd], best: 0...10,
             durations: [.standard],
             evidence: .theoretical, note: "Release-only variant of the relaxation routine. Relaxation as a group lowered anger; this variant itself is untested.",
             healthy: false,
             warnings: ["Release only. Nothing to tense."],
             steps: [
                ExerciseStep(text: "We'll only let go. Nothing to tense.", seconds: 5),
                ExerciseStep(text: "Let your jaw loosen.", seconds: 8),
                ExerciseStep(text: "Let your shoulders drop.", seconds: 8),
                ExerciseStep(text: "Let your hands open. Notice how they feel.", seconds: 8),
                ExerciseStep(text: "Let your feet rest on the floor.", seconds: 8),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .steps),

        make(.pulseCounting, code: "REG-05", name: "Pulse counting",
             purpose: "Give your attention a steady beat instead of the breath.",
             stage: .regulate, kind: .attention, index: 4, prior: calmingPrior, seconds: 60, load: .low,
             traits: [.externallyPaced, .externalAnchor, .guidedAttention], fits: [.adhd], best: 4...10,
             durations: [.quick, .standard],
             evidence: .preliminary, note: "Preliminary: haptic pacing studied in healthy students.",
             healthy: true,
             warnings: ["Works best with haptics on. Sensitivity varies; adjust strength in Settings."],
             steps: [
                ExerciseStep(text: "Hold your phone. Feel the pulses."),
                ExerciseStep(text: "Count each pulse in your head."),
                ExerciseStep(text: "At 10, start again at 1."),
                ExerciseStep(text: "Lost count? That's okay. Start at 1."),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .pulse),

        make(.pressPalms, code: "REG-09", name: "Press your palms",
             purpose: "Ground yourself through touch, without focusing on the breath.",
             stage: .regulate, kind: .grounding, index: 5, prior: calmingPrior, seconds: 45, load: .low,
             traits: [.bodyActive, .externalAnchor, .guidedAttention], fits: [.adhd, .bpd], best: 4...10,
             durations: [.quick, .standard],
             evidence: .clinical, note: "Grounding through touch is common clinical practice. Not directly tested. Added for people who prefer not to focus on breathing [CR].",
             healthy: false,
             warnings: ["Press gently. Skip any part that hurts."],
             steps: [
                ExerciseStep(text: "Put your palms together in front of you.", seconds: 4),
                ExerciseStep(text: "Press them together gently. Hold for 5 seconds.", seconds: 5),
                ExerciseStep(text: "Let go. Notice the warmth in your hands.", seconds: 6),
                ExerciseStep(text: "Press your feet into the floor. The ground holds you.", seconds: 6),
                ExerciseStep(text: "Touch something near you. Is it cool, warm, rough or smooth?", seconds: 8),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .steps),

        make(.coldCheeks, code: "REG-06", name: "Cold on cheeks",
             purpose: "Use cold on your face to help your body settle.",
             stage: .regulate, kind: .body, index: 6, prior: 400, seconds: 60, load: .low,
             traits: [.requiresHealthCaution, .bodyActive], fits: [], best: 7...10,
             durations: [.standard],
             neverAuto: true,
             evidence: .preliminary, note: "Preliminary. Not tested for anger, ADHD or BPD. Needs a health check first. Never suggested automatically.",
             healthy: true,
             warnings: ["Cold can affect your heart.",
                        "Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant.",
                        "No submersion, no breath-holding, no ice straight on skin.",
                        "Not sure? Skip it or ask your doctor."],
             steps: [
                ExerciseStep(text: "Get a cold pack or a cold, wet cloth. Not ice on skin."),
                ExerciseStep(text: "Hold it on your cheeks and under your eyes."),
                ExerciseStep(text: "Keep breathing normally. Don't hold your breath."),
                ExerciseStep(text: "Hold for about 30 seconds. Stop if you feel unwell.", seconds: 30),
                ExerciseStep(text: "Remove it. Notice your heartbeat. Let's check in.")
             ],
             player: .steps),

        make(.breathSigh, code: "REG-07", name: "Sigh breathing",
             purpose: "A longer sigh out can help you settle.",
             stage: .regulate, kind: .breathing, index: 7, prior: calmingPrior, seconds: 120, load: .low,
             traits: [.usesBreath, .guidedAttention], fits: [.adhd], best: 0...6,
             durations: [.deep],
             neverAuto: true,
             evidence: .preliminary, note: "Preliminary: cyclic sighing studied in healthy students. Opt-in only.",
             healthy: true,
             warnings: ["Stop if you feel dizzy, tingly or have chest pain. Breathe normally."],
             steps: [
                ExerciseStep(text: "Breathe in through your nose.", seconds: 4),
                ExerciseStep(text: "Take one more small sip of air in.", seconds: 3),
                ExerciseStep(text: "Now sigh out slowly through your mouth.", seconds: 7),
                ExerciseStep(text: "Again at your own pace.", seconds: 15),
                ExerciseStep(text: "Dizzy or tingly? Breathe normally and stop."),
                ExerciseStep(text: "Well done. Let's check in.")
             ],
             player: .steps),

        make(.slowStretch, code: "REG-08", name: "Slow stretch",
             purpose: "Move gently to ease tension, not to burn energy.",
             stage: .regulate, kind: .body, index: 8, prior: calmingPrior, seconds: 120, load: .low,
             traits: [.bodyActive, .guidedAttention], fits: [.adhd, .bpd], best: 0...6,
             durations: [.standard],
             neverAuto: true,
             evidence: .preliminary, note: "Preliminary. Yoga lowered anger in an anger meta-analysis, mostly over several sessions; a short stretch like this is untested. Opt-in only.",
             healthy: true,
             warnings: ["Move gently. Skip painful areas.", "This is not intense exercise."],
             steps: [
                ExerciseStep(text: "Stand or sit. Move slowly.", seconds: 4),
                ExerciseStep(text: "Reach both arms up. Slow breath in.", seconds: 6),
                ExerciseStep(text: "Lower them slowly. Notice your shoulders drop.", seconds: 6),
                ExerciseStep(text: "Tilt your head gently to one side. Then the other.", seconds: 10),
                ExerciseStep(text: "Slow down any move that feels sharp. Skip it if it hurts.", seconds: 6),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .steps)
    ]

    // MARK: - Refocus

    static let refocus: [Exercise] = [
        make(.countBackThrees, code: "REF-01", name: "Count back by threes",
             purpose: "Give your mind a small job to get through the peak.",
             stage: .refocus, kind: .attention, index: 9, prior: 600, seconds: 60, load: .medium,
             traits: [], fits: [], best: 4...10,
             durations: [.quick, .standard],
             evidence: .moderate, note: "Moderate: distraction studied in healthy samples.",
             healthy: true,
             warnings: ["A short bridge through the peak, not avoidance."],
             steps: [
                ExerciseStep(text: "Let's give your mind a job."),
                ExerciseStep(text: "Count back from 30 by threes. 30, 27, 24..."),
                ExerciseStep(text: "Say it out loud or in your head."),
                ExerciseStep(text: "Lost your place? Start again at 30. That's fine."),
                ExerciseStep(text: "Good. This is a bridge, not a fix. Check in.")
             ],
             player: .steps),

        make(.sortIt, code: "REF-02", name: "Sort it",
             purpose: "Use a quick game to hold your attention.",
             stage: .refocus, kind: .attention, index: 10, prior: 620, seconds: 60, load: .low,
             traits: [.gameLike], fits: [.adhd], best: 4...10,
             durations: [.quick, .standard],
             evidence: .moderate, note: "Moderate: distraction studied in healthy samples.",
             healthy: true,
             warnings: ["A temporary bridge through the peak."],
             steps: [
                ExerciseStep(text: "Pick a category: animals, foods or cities."),
                ExerciseStep(text: "Name as many as you can. Tap for each one.", count: 10),
                ExerciseStep(text: "Out of ideas? Pick a new category."),
                ExerciseStep(text: "Nice. Let's check in.")
             ],
             player: .steps),

        make(.colourHunt, code: "REF-03", name: "Colour hunt",
             purpose: "Look around and find colours to anchor your attention outside.",
             stage: .refocus, kind: .grounding, index: 11, prior: 660, seconds: 45, load: .low,
             traits: [.externalAnchor, .gameLike], fits: [.adhd], best: 4...10,
             durations: [.quick, .standard],
             evidence: .moderate, note: "Moderate: distraction studied in healthy samples.",
             healthy: true,
             warnings: ["Look only at safe, nearby things. Stay where you are."],
             steps: [
                ExerciseStep(text: "Look around you. Stay where you are."),
                ExerciseStep(text: "Find something blue. Touch it or point to it.", count: 1),
                ExerciseStep(text: "Now find something red.", count: 1),
                ExerciseStep(text: "Now something round.", count: 1),
                ExerciseStep(text: "Keep going with a colour you choose.", count: 1),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .steps),

        make(.grounding54321, code: "REF-04", name: "5-4-3-2-1 look around",
             purpose: "Use your senses to come back to the room.",
             stage: .refocus, kind: .grounding, index: 12, prior: 630, seconds: 90, load: .low,
             traits: [.externalAnchor], fits: [.bpd], best: 4...10,
             durations: [.standard, .deep],
             evidence: .clinical, note: "Clinical practice. No direct trials.",
             healthy: false,
             warnings: ["Touch items are optional. Skip any sense that feels unwelcome."],
             steps: [
                ExerciseStep(text: "Look around. Name 5 things you can see.", count: 5),
                ExerciseStep(text: "Name 4 things you can touch. Skip if touch isn't okay.", count: 4),
                ExerciseStep(text: "Name 3 things you can hear.", count: 3),
                ExerciseStep(text: "Name 2 things you can smell. Or 2 you like.", count: 2),
                ExerciseStep(text: "Name 1 thing you can taste. Or 1 thing you like.", count: 1),
                ExerciseStep(text: "You're here. Let's check in.")
             ],
             player: .steps),

        make(.grounding321, code: "REF-05", name: "3-2-1 look around",
             purpose: "A shorter version for when words are hard.",
             stage: .refocus, kind: .grounding, index: 13, prior: 640, seconds: 45, load: .low,
             traits: [.externalAnchor], fits: [.adhd], best: 4...10,
             durations: [.quick],
             evidence: .clinical, note: "Clinical practice. No direct trials.",
             healthy: false,
             warnings: ["Skip any sense that feels unwelcome."],
             steps: [
                ExerciseStep(text: "Name 3 things you can see.", count: 3),
                ExerciseStep(text: "Name 2 things you can hear.", count: 2),
                ExerciseStep(text: "Name 1 thing you can feel touching you.", count: 1),
                ExerciseStep(text: "You're here. Let's check in.")
             ],
             player: .steps),

        make(.oneMinuteAnchor, code: "REF-06", name: "One-minute anchor",
             purpose: "Rest your attention on one outside thing.",
             stage: .refocus, kind: .attention, index: 14, prior: 500, seconds: 60, load: .low,
             traits: [.externalAnchor], fits: [], best: 0...6,
             durations: [.quick, .standard],
             evidence: .preliminary, note: "Preliminary: brief attention practice, mostly lab studies in people without ADHD. A practice, not a treatment.",
             healthy: true,
             warnings: ["Eyes open, outside object only. Stop if feelings grow."],
             steps: [
                ExerciseStep(text: "Pick one object near you. Look at it.", seconds: 10),
                ExerciseStep(text: "Notice its shape. Notice its colour.", seconds: 10),
                ExerciseStep(text: "Notice its edges and where light falls.", seconds: 10),
                ExerciseStep(text: "Mind wandering? That's normal. Come back to the object.", seconds: 10),
                ExerciseStep(text: "Eyes open. You can stop any time.", seconds: 10),
                ExerciseStep(text: "Good. Let's check in.")
             ],
             player: .steps)
    ]

    // MARK: - Understand

    static let understand: [Exercise] = [
        make(.nameFeeling, code: "UND-01", name: "Name the feeling",
             purpose: "Finding a word can take some of the heat out.",
             stage: .understand, kind: .thinking, index: 15, prior: 700, seconds: 20, load: .low,
             traits: [], fits: [.adhd, .bpd], best: 0...10,
             durations: [.quick, .standard],
             evidence: .moderate, note: "Moderate: affect labelling, lab studies.",
             healthy: true,
             warnings: ["Single tap. Nothing is required."],
             steps: [
                ExerciseStep(text: "Which word fits best right now? Angry, hurt, ashamed, scared, overwhelmed, numb, sad, frustrated, or not sure."),
                ExerciseStep(text: "Got it. That feeling is allowed here."),
                ExerciseStep(text: "Feelings like this are hard to carry. You're getting through it.")
             ],
             player: .steps),

        make(.anotherWay, code: "UND-02", name: "Another way to see it",
             purpose: "Look at the situation from a little distance.",
             stage: .understand, kind: .thinking, index: 16, prior: 600, seconds: 90, load: .high,
             traits: [], fits: [], best: 0...3,
             durations: [.standard],
             evidence: .moderate, note: "Moderate: reappraisal and distancing, healthy samples. Only at low intensity.",
             healthy: true,
             warnings: ["Only when you feel 3 or lower. Skippable. Never about blame."],
             steps: [
                ExerciseStep(text: "Pick the line that feels most true. Or skip."),
                ExerciseStep(text: "\"This feels big because it matters to me.\""),
                ExerciseStep(text: "\"This feeling will change, even if it doesn't feel that way.\""),
                ExerciseStep(text: "\"Two things can be true at once.\""),
                ExerciseStep(text: "Imagine a friend in this spot. What would you say to them?"),
                ExerciseStep(text: "Thanks. Let's choose your next step.")
             ],
             player: .steps),

        make(.twoLineNote, code: "UND-03", name: "Two-line note",
             purpose: "Capture what happened and what you need.",
             stage: .understand, kind: .thinking, index: 17, prior: 400, seconds: 120, load: .high,
             traits: [], fits: [], best: 0...3,
             durations: [.deep],
             evidence: .preliminary, note: "Preliminary: expressive writing has small effects.",
             healthy: true,
             warnings: ["Only after calming down. No need to go back over details.",
                        "Skip it if it feels like going round in circles."],
             steps: [
                ExerciseStep(text: "In a few words: what set this off? No details needed. Skip if you like."),
                ExerciseStep(text: "In one line: what do you need next?"),
                ExerciseStep(text: "You can save it in the Journal. It stays on this device.")
             ],
             player: .steps)
    ]

    // MARK: - Choose

    static let choose: [Exercise] = [
        make(.stopSkill, code: "CHO-05", name: "Stop and step back",
             purpose: "Pause the urge before you act.",
             stage: .choose, kind: .actionPlan, index: 18, prior: 600, seconds: 40, load: .low,
             traits: [], fits: [.adhd, .bpd], best: 4...10,
             durations: [.quick],
             evidence: .clinical, note: "Clinical practice: a skill taught in skills-based therapy. No trials of this skill on its own.",
             healthy: false,
             warnings: [],
             steps: [
                ExerciseStep(text: "Stop. Don't move. Don't react yet."),
                ExerciseStep(text: "Take a step back. Breathe out once, slowly."),
                ExerciseStep(text: "Notice: what is happening in me? What is around me?"),
                ExerciseStep(text: "Go on with care. What is one small, safe next step?")
             ],
             player: .steps),

        make(.takeBreak, code: "CHO-02", name: "Take a break",
             purpose: "Step away to calm down and come back when ready.",
             stage: .choose, kind: .actionPlan, index: 19, prior: 550, seconds: 45, load: .low,
             traits: [], fits: [.adhd, .bpd], best: 0...10,
             durations: [.quick, .standard],
             evidence: .clinical, note: "Clinical practice. There is no research estimate for breaks on their own; use it as part of your own plan.",
             healthy: false,
             warnings: ["A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away."],
             steps: [
                ExerciseStep(text: "It's okay to pause. You can say: \"I need a break. I'll be back in 20 minutes.\""),
                ExerciseStep(text: "Pick a time: 10 minutes, 20 minutes, or an hour."),
                ExerciseStep(text: "Go somewhere safe. Do something calming."),
                ExerciseStep(text: "A break is to calm down. Not to punish or ignore anyone."),
                ExerciseStep(text: "If someone makes you feel unsafe, you don't have to return. Support options are one tap away.")
             ],
             player: .steps),

        make(.pauseBeforeReplying, code: "CHO-03", name: "Pause before replying",
             purpose: "Delay a reply until the peak has passed.",
             stage: .choose, kind: .actionPlan, index: 20, prior: 500, seconds: 45, load: .low,
             traits: [], fits: [.adhd, .bpd], best: 0...10,
             durations: [.quick, .standard],
             evidence: .theoretical, note: "Based on theory. The app doesn't read your messages.",
             healthy: false,
             warnings: ["The app doesn't read your messages. You set the timer."],
             steps: [
                ExerciseStep(text: "You don't have to answer right now."),
                ExerciseStep(text: "Set a timer for 10 minutes, 20 minutes or an hour."),
                ExerciseStep(text: "Write your reply in Notes if you like. Don't send yet."),
                ExerciseStep(text: "When the timer ends, read it again. Then decide."),
                ExerciseStep(text: "You can also choose not to reply at all.")
             ],
             player: .steps),

        make(.reachOut, code: "CHO-04", name: "Reach out to someone",
             purpose: "Connect with someone you trust.",
             stage: .choose, kind: .actionPlan, index: 21, prior: 500, seconds: 30, load: .low,
             traits: [], fits: [.bpd], best: 0...10,
             durations: [.quick],
             evidence: .clinical, note: "Clinical practice: part of safety planning.",
             healthy: false,
             warnings: ["You send any message yourself. In danger? Use \"I'm in danger\"."],
             steps: [
                ExerciseStep(text: "Who could you contact? Add trusted people in Safety."),
                ExerciseStep(text: "Text idea: \"I'm having a hard time. Can you check in with me?\""),
                ExerciseStep(text: "Messages will open. You press Send."),
                ExerciseStep(text: "In danger? Use \"I'm in danger\" any time.")
             ],
             player: .steps),

        make(.prosCons, code: "CHO-06", name: "Two-sided pros and cons",
             purpose: "Compare acting now with waiting, in two items each.",
             stage: .choose, kind: .actionPlan, index: 22, prior: 450, seconds: 120, load: .high,
             traits: [], fits: [.bpd], best: 0...3,
             durations: [.standard, .deep],
             evidence: .clinical, note: "Clinical practice: a skill taught in skills-based therapy. Only at low intensity.",
             healthy: false,
             warnings: ["Only when you feel 3 or lower. Skippable."],
             steps: [
                ExerciseStep(text: "Acting now: one good thing."),
                ExerciseStep(text: "Acting now: one cost."),
                ExerciseStep(text: "Waiting: one good thing."),
                ExerciseStep(text: "Waiting: one cost."),
                ExerciseStep(text: "Which feels better in a week?")
             ],
             player: .steps),

        make(.oppositeAction, code: "CHO-07", name: "Do the opposite of the urge",
             purpose: "Try the opposite of the urge when it's safe.",
             stage: .choose, kind: .actionPlan, index: 23, prior: 450, seconds: 120, load: .high,
             traits: [], fits: [.bpd], best: 0...3,
             durations: [.standard, .deep],
             evidence: .preliminary, note: "Preliminary: one small uncontrolled app study. Also used in clinical practice.",
             healthy: false,
             warnings: ["Only if it is safe and kind to you. Never to reconcile with someone who hurts you."],
             steps: [
                ExerciseStep(text: "What does the urge want you to do?"),
                ExerciseStep(text: "Is the opposite safe and kind to you? If not, choose a break or reach out."),
                ExerciseStep(text: "Try a small piece for a few minutes. Speak slowly. Take a walk. Talk to someone you trust."),
                ExerciseStep(text: "You can stop any time. You're in charge.")
             ],
             player: .steps),

        make(.sootheSenses, code: "CHO-08", name: "Soothe with the senses",
             purpose: "Comfort yourself through your senses.",
             stage: .choose, kind: .actionPlan, index: 24, prior: 500, seconds: 90, load: .low,
             traits: [.externalAnchor], fits: [.bpd], best: 0...6,
             durations: [.standard],
             evidence: .clinical, note: "Clinical practice: a skill taught in skills-based therapy. No trials of this skill on its own.",
             healthy: false,
             warnings: ["Skip any sense that feels unwelcome."],
             steps: [
                ExerciseStep(text: "Pick one sense: see, hear, smell, taste or touch."),
                ExerciseStep(text: "Choose something comforting."),
                ExerciseStep(text: "Stay with it for a minute. Let it be enough.", seconds: 60),
                ExerciseStep(text: "Skip any sense that feels unwelcome. That's fine.")
             ],
             player: .steps)
    ]

    // MARK: - Later, when calm

    /// Library only. Never part of Emergency Mode and never auto-picked (addendum A1/A2) [CR].
    static let later: [Exercise] = [
        make(.playLater, code: "LAT-01", name: "Play or move with others",
             purpose: "For later, when you feel calmer: playful or social movement.",
             stage: .later, kind: .body, index: 25, prior: 300, seconds: 600, load: .low,
             traits: [.bodyActive, .raisesArousal], fits: [], best: 0...3,
             durations: [.deep],
             neverAuto: true, libraryOnly: true,
             evidence: .preliminary, note: "Preliminary: in one anger meta-analysis, ball sports, PE classes and aerobic exercise lowered anger a little, while jogging raised it. Small studies. This is not a calming step [CR].",
             healthy: true,
             warnings: ["Not for the heat of the moment. Use it when you feel 3 or lower.",
                        "Skip solo running when you're angry: in studies it tended to raise anger.",
                        "Check with your doctor if you have a heart condition or an injury."],
             steps: [
                ExerciseStep(text: "This is for a calm moment, not the peak."),
                ExerciseStep(text: "Pick something playful or social: a ball game, a class, dancing, a walk with a friend."),
                ExerciseStep(text: "Keep it fun. It's not about burning off anger."),
                ExerciseStep(text: "Stop if you feel more wound up. That's useful to know.")
             ],
             player: .steps)
    ]

    // MARK: - Builder

    // swiftlint:disable:next function_parameter_count
    private static func make(_ id: ExerciseID, code: String, name: String, purpose: String,
                             stage: ExerciseStage, kind: ExerciseKind, index: Int, prior: Int,
                             seconds: Int, load: CognitiveLoad, traits: Set<ExerciseTrait>,
                             fits: Set<FitTag>, best: ClosedRange<Int>, durations: Set<DurationVariant>,
                             neverAuto: Bool = false, libraryOnly: Bool = false,
                             hiddenFor: Set<EmotionTag> = [],
                             evidence: EvidenceGrade, note: String, healthy: Bool,
                             warnings: [String], steps: [ExerciseStep], player: PlayerStyle) -> Exercise {
        let keyed = steps.enumerated().map { pair -> ExerciseStep in
            var step = pair.element
            step.key = "exercise.\(id.rawValue).step.\(pair.offset)"
            return step
        }
        return Exercise(id: id, code: code, sourceName: name, sourcePurpose: purpose, stage: stage, kind: kind,
                 catalogIndex: index, priorPoints: prior, typicalSeconds: seconds, cognitiveLoad: load,
                 traits: traits, fits: fits, bestIntensity: best, durations: durations,
                 neverAutoPromote: neverAuto, libraryOnly: libraryOnly, hiddenForTags: hiddenFor, evidence: evidence,
                 sourceEvidenceNote: note, healthySamplesOnly: healthy, sourceWarnings: warnings,
                 steps: keyed, player: player)
    }
}

/// Copy used on the Choose stage. [CR] plus domestic-violence review.
/// Text lives in Localizable.xcstrings ("choose.*").
enum ChooseCopy {
    static var breakCaveat: String { L10n.tr("choose.breakCaveat") }

    static var breakScript: String { L10n.tr("choose.breakScript") }

    static var calmMessages: [String] { (0..<3).map { L10n.tr("choose.calmMessage.\($0)") } }

    static var supportText: String { L10n.tr("choose.supportText") }
}
