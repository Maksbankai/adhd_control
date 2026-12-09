# 04 - UX Specification

**Product:** Steady (working name) - iOS 17+, SwiftUI. Companion to `03-PRD.md` (FR-/NFR-/exercise IDs referenced below).
**Status:** Draft v0.1. **[CR]** = needs clinical review before release.

---

## 1. UX principles

1. **One thing per screen** in Emergency Mode: one instruction (about 10 words), one primary button.
2. **Calm, not clinical.** Soft colour, rounded shapes, slow motion, warm plain words. No medical icons, no red alarm styling except the danger control.
3. **Always an exit.** Pause, Skip, Switch, Exit and "I'm in danger" are visible on every Emergency Mode screen.
4. **Never blame, never rush.** No timers that scold, no "you should", no streak loss.
5. **Validate first.** Short acknowledging sentence before asking anything.
6. **Do not need to read.** Haptics, sound and motion carry the rhythm; text confirms.
7. **State, not label.** Copy describes what's happening now, never "you're an ADHD/BPD person".

---

## 2. Information architecture

```
App root (TabView, 5 tabs + persistent danger control)
|
+-- Home
|     +-- [I NEED TO CALM DOWN] -> Emergency Mode (full-screen cover)
|     +-- Shortcut chips (favourites, My plan)
|     +-- [I'm in danger] -> Crisis
|
+-- Exercises (library)
|     +-- Filters: intensity | duration | type | suits (ADHD / BPD)
|     +-- Exercise detail (name, purpose, duration, evidence, warnings, audio, Start, Favourite)
|     +-- Exercise runner (same controls as Emergency Mode)
|
+-- Toolkit (Personal)
|     +-- Favourites
|     +-- My if-then plans
|     +-- Break scripts / reply-pause
|     +-- Soothing items
|     +-- Support people
|
+-- Insights
|     +-- Journal (list, entry)
|     +-- Trigger Tracker
|     +-- Statistics
|
+-- Settings
|     +-- Profile (None / ADHD / BPD / Both) - optional
|     +-- Breathing comfort | Voice | Haptics | Sensory-overload mode
|     +-- Session defaults | Appearance | App lock | Reminders (off)
|     +-- Privacy and data (consent, delete all)
|     +-- Safety & Support  (also reachable from Home)
|           +-- Crisis plan (Safety plan)
|           +-- Trusted contact
|           +-- Local emergency numbers (country)
|           +-- Disclaimer and About
|
Entry points outside app: Lock-screen widget, Control Center control, Action Button, Siri/Shortcuts -> Emergency Mode
Overlay: "I'm in danger" (persistent) -> Crisis
```
Rationale: Emergency Mode is not a tab; it is a full-screen cover with its own persistent controls, so no tab bar competes. Home has no other competing primary action. Journal and Trigger Tracker sit under Insights to keep the tab bar short.

---

## 3. Core flows

### 3.1 Emergency Mode (master flow)
```
[Home: I NEED TO CALM DOWN] / [widget] / [Action Button]
        |
   (1) INTERRUPT  "Pause. You opened this. That's a first step."  (haptic pulse, dim UI)
        |
   (2) DANGER CHECK  "Are you or anyone else in danger right now?"
        |-- Yes ------------> CRISIS (3.2)
        |-- Not sure -------> CRISIS (3.2)
        |-- No
        v
   (3) INTENSITY 0-10  (+ optional emotion tag, optional length)
        |
   (4) REGULATE  default Slow out-breath (REG-01)
        |        [I don't want to focus on breathing] -> REG-03 | REG-04 | REG-05 | REG-06 (if gate passed)
        |        [Dizzy / tingly] -> stop pacing, offer non-breath alternatives
        v
   (5) RE-RATE
        |-- 7-10 --> REFOCUS (mini-task / grounding) -> RE-RATE
        |              loop max 2x (1x if profile Both/None [CR])
        |              then: "Want your safety plan or someone to talk to?" -> Safety plan / Reach out / Keep going
        |-- 4-6  --> short REFOCUS -> UNDERSTAND (label only)
        |-- 0-3  --> UNDERSTAND (label + one concrete reappraisal or distancing prompt)
        v
   (6) CHOOSE  user's own if-then plan first; then Break | Pause before replying | Reach out | STOP | Pros-cons* | Opposite action* | I'm OK for now      (*rating 3 or below)
        v
   (7) FEEDBACK  post-rating + Helped / No change / Made it worse + Use this again
        |-- Made it worse --> ALTERNATIVE (3.3)
        v
   (8) OPTIONAL "Save a note?" [Not now] (default) | [Yes] -> Journal entry
        v
   Home
At every step: Pause | Skip stage | Switch technique | Exit | I'm in danger
```

### 3.2 Crisis exit
```
Trigger: "I'm in danger" (any screen) OR danger check Yes / Not sure
   v
 CRISIS 1/3  "Call [local emergency number]"  (large tel: button)   [Next]
   v
 CRISIS 2/3  "Talk to someone now"  [Call 988] [Text 988]  (country config; or findahelpline.com)   [Next]
   v
 CRISIS 3/3  "Your plan"  warning signs, coping, people, professionals, safer space   [Back to Home] [Keep a person with you]
   Danger to others: "Put distance between you and the other person if you can do so safely." + emergency number [CR]
   Always-visible: "Call [emergency number]" persistent bar; "I'm safe now" (leaves, no questions asked)
   Never: claims of monitoring, "help is on its way", "stay in the app instead of calling".
```
Crisis screens work offline; they do not depend on SwiftData. The user can skip forward in any order; every screen has "Back to Home".

### 3.3 "Made it worse" alternative
```
FEEDBACK -> [Made it worse]
   v
 "Thanks for telling me. That didn't work for you. That's useful, and it's okay."
 Alternatives (2 cards, different category from what just ran; non-breath if breath):
   [Try: Look around (REF-05)]  [Try: Let go of tension (REG-04)]
   [Stop for now]  [I'm in danger]
   (If post-intensity >= 7: also [My safety plan] [Reach out])
 -> immediate; no questions before the alternatives
```

### 3.4 Switch technique and skip
```
Any Regulate/Refocus screen -> [Try something else] -> bottom sheet: 3 suggestions for current intensity (favourites first), [More...] opens filtered library
Skip stage -> next stage loads; if skipping Regulate with intensity >= 7, a one-line reminder "Skip is okay. Want a quick option instead?" [Quick breathing] [Skip anyway]
Pause -> overlay [Resume] [Exit]; timers, audio and haptics stop
```

### 3.5 Calm-state setup (not emergency)
```
Onboarding / Toolkit -> write one if-then plan -> write safety plan -> add trusted contact -> pick favourites
```
Setup is encouraged (card on Home, dismissible, shows only until completed or dismissed for 30 days) but never required.

---

## 4. Screen-by-screen descriptions

### 4.1 Onboarding (max 5 screens; Emergency Mode works before it ends)
1. **Welcome / what this is.** "Steady helps you slow down when feelings spike. It isn't a diagnosis or treatment." [Continue]
2. **Your data.** Plain explanation, per-toggle consent (journal; statistics) off by default, "Don't store anything" option. "Everything stays on this device. No accounts. No tracking."
3. **Safety.** Country for emergency numbers (detected, changeable); optional trusted contact; disclaimer acknowledged.
4. **Make it yours (optional).** Profile (None / ADHD / BPD / Both), breathing comfort, haptics. Skip.
5. **Prepare one plan (optional).** "Want to write one if-then plan now?" [Write one] [Later]
Footer on every screen: "Skip", progress dots.

### 4.2 Home
- Dominant full-width button, "I NEED TO CALM DOWN". Under it small text: "Takes about a minute."
- "I'm in danger" secondary control, always visible, labelled with icon plus text.
- Up to three chips: favourites or "My plan".
- Setup card (dismissible).
- No streaks, counts, or greetings that depend on usage.

### 4.3 Emergency Mode screens
- **Interrupt.** Dimmed calm background, short sentence, haptic pulse, auto-advance after 2 s or tap.
- **Danger check.** Yes / No / Not sure as three large buttons. "No" is not pre-focused.
- **Intensity.** 0-10 tappable scale plus optional emotion tags (Skip). Duration selector (Quick / Standard / Deep). A single "Start" button.
- **Regulate (breathing).** Circle pacer, phase word ("In" / "Out"), progress segments, controls row (Pause, Switch, Skip).
- **Regulate alt.** Large-text step with cue.
- **Re-rate.** Same 0-10 control, shows previous rating as a small marker.
- **Refocus.** Mini-task or one-sense-per-tap grounding; auto-advance after 3 s of inactivity only for non-input steps.
- **Understand.** Word grid (single choice) then a validating line; optional selectable reappraisal at rating 3 or below.
- **Choose.** Card list: user's plan first, then options; one big primary card.
- **Feedback.** Three big buttons, a "Use this again" toggle, optional post-intensity.
- **Alternative.** See 3.3.
- **Save a note?** "Not now" has default focus.

### 4.4 Crisis (see 3.2)
Three single-purpose screens; emergency number button at least 64 pt tall, white text on deep-red (the only red in the app).

### 4.5 Exercises (library)
Search bar, filter chips (Intensity, Duration, Type, Suits: ADHD / BPD), list of rows: name, one-line purpose, duration, evidence badge (letter plus word), small ADHD/BPD suitability icons. Detail screen: purpose, steps count, duration, evidence ("?" explainer), warnings (visible, not collapsed), Audio toggle if available, [Start], [Favourite].

### 4.6 Personal Toolkit
Sections: Favourites (reorder), My plans ("If ___ then I ___", add/edit), Break scripts, Soothing items (per sense), Support people. Empty states are quiet and short.

### 4.7 Emotional Journal
List grouped by date (newest first). Entry form fields: trigger, emotion, intensity, urge, response, what helped, what didn't. Everything optional (at least one field to save). Edit and delete. Prompt only after regulation.

### 4.8 Trigger Tracker
List of user-defined triggers with count and last time. [+] to add. Collapsible "Ideas" (neutral examples, none preselected). Rename, merge, delete.

### 4.9 Statistics
Range picker (7 days / 30 days / All). Cards: Times used; Intensity before and after (paired dots or simple bars); Most effective tools (3 or more uses; "average change and number of uses"); Common triggers (counts). Footnote: "Based only on what you entered. Not an assessment."

### 4.10 Settings and Safety & Support
Standard grouped list. Profile with the note "Not a diagnosis. Only changes setup." Safety & Support: Crisis plan, Trusted contact, Emergency numbers (country, "verified [date]" text), Disclaimer. Privacy: consent toggles, Delete all data (destructive confirmation).

---

## 5. ASCII wireframes (portrait iPhone; not to scale)

### 5.1 Home
```
+--------------------------------------+
|  Steady                         (gear)|
|                                      |
|  +--------------------------------+  |
|  |                                |  |
|  |                                |  |
|  |      I NEED TO                 |  |
|  |      CALM DOWN                 |  |
|  |                                |  |
|  |      Takes about a minute      |  |
|  +--------------------------------+  |
|                                      |
|  [ My plan ] [ Slow out-breath ] [+] |
|                                      |
|  +--------------------------------+  |
|  | Set up (optional): write one   |  |
|  | plan for hard moments  [x]     |  |
|  +--------------------------------+  |
|                                      |
|  ( ! ) I'm in danger                 |
|  Home  Exercises  Toolkit  Insights  |
+--------------------------------------+
```

### 5.2 Danger check
```
+--------------------------------------+
|  ( ! ) I'm in danger            Exit |
|                                      |
|                                      |
|    Are you or anyone else            |
|    in danger right now?              |
|                                      |
|  +--------------------------------+  |
|  |               Yes              |  |
|  +--------------------------------+  |
|  +--------------------------------+  |
|  |               No               |  |
|  +--------------------------------+  |
|  +--------------------------------+  |
|  |            Not sure            |  |
|  +--------------------------------+  |
|                                      |
|  o  o  o  o  o   (progress)          |
+--------------------------------------+
```

### 5.3 Intensity
```
+--------------------------------------+
|  ( ! ) I'm in danger     Pause  Exit |
|                                      |
|   How strong is this right now?      |
|   0 is calm. 10 is the most.         |
|                                      |
|   [0][1][2][3][4][5]                 |
|   [6][7][8][9][10]                   |
|   Selected: 8                        |
|                                      |
|   What's closest? (optional)         |
|   (Anger)(Fear)(Hurt)(Shame)         |
|   (Numb)(Other)(Skip)                |
|                                      |
|   Length: (Quick) Standard  Deep     |
|  +--------------------------------+  |
|  |             Start              |  |
|  +--------------------------------+  |
+--------------------------------------+
```

### 5.4 Breathing
```
+--------------------------------------+
|  ( ! ) I'm in danger                 |
|                                      |
|           Breathe out slowly         |
|                                      |
|              .-"""-.                 |
|            /         \               |
|           |    OUT    |   (circle     |
|            \         /     shrinks)   |
|              '-...-'                 |
|                                      |
|   [=====----------]   cycle 3 of 5   |
|                                      |
|  [ I don't want to focus on breath ] |
|  [ Dizzy or tingly ]                 |
|  Pause     Switch      Skip    Exit  |
+--------------------------------------+
```

### 5.5 Grounding step
```
+--------------------------------------+
|  ( ! ) I'm in danger                 |
|                                      |
|         Step 2 of 5                  |
|                                      |
|    Name 4 things you can touch.      |
|                                      |
|     o  o  o  .                      |
|     (tap for each one)               |
|                                      |
|  +--------------------------------+  |
|  |            I named one         |  |
|  +--------------------------------+  |
|  Skip this sense                     |
|  Pause     Switch      Skip    Exit  |
+--------------------------------------+
```

### 5.6 Understand
```
+--------------------------------------+
|  ( ! ) I'm in danger                 |
|                                      |
|   Which word fits best right now?    |
|                                      |
|   [Angry]      [Hurt]                |
|   [Ashamed]    [Scared]              |
|   [Overwhelmed][Numb]                |
|   [Sad]        [Frustrated]          |
|   [Not sure]                         |
|                                      |
|   Skip                               |
|  Pause     Switch      Skip    Exit  |
+--------------------------------------+
```

### 5.7 Choose
```
+--------------------------------------+
|  ( ! ) I'm in danger                 |
|                                      |
|   Feelings like this are hard to     |
|   carry. What would help next?       |
|                                      |
|  +--------------------------------+  |
|  | YOUR PLAN                      |  |
|  | If I feel heat in my face,     |  |
|  | then I breathe out slowly.     |  |
|  |           [ Do my plan ]       |  |
|  +--------------------------------+  |
|  [ Take a break ]                    |
|  [ Pause before replying ]           |
|  [ Reach out to someone ]            |
|  [ STOP ]   [ I'm OK for now ]       |
+--------------------------------------+
```

### 5.8 Feedback
```
+--------------------------------------+
|   How strong is it now?  [ 4 ]       |
|                                      |
|   Did that help?                     |
|  +--------------------------------+  |
|  |            Helped              |  |
|  +--------------------------------+  |
|  +--------------------------------+  |
|  |           No change            |  |
|  +--------------------------------+  |
|  +--------------------------------+  |
|  |         Made it worse          |  |
|  +--------------------------------+  |
|   (o) Use this again                 |
|   Skip                               |
+--------------------------------------+
```

### 5.9 Crisis
```
+--------------------------------------+
|  Back to Home                        |
|                                      |
|   You matter. Help is available.     |
|   If you are in danger, call now.    |
|                                      |
|  +--------------------------------+  |
|  |  CALL 911  (emergency)         |  |
|  +--------------------------------+  |
|                                      |
|   Talk to someone now                |
|  [ Call 988 ]       [ Text 988 ]     |
|                                      |
|  [ My safety plan ]                  |
|   Danger to someone else? Put        |
|   distance between you and them if   |
|   you can do so safely.              |
|                                      |
|   I'm safe now                       |
+--------------------------------------+
```
(Countries per config. Wording [CR].)

### 5.10 Personal Toolkit
```
+--------------------------------------+
|  Toolkit                          (+) |
|                                      |
|  Favourites                          |
|   * Slow out-breath             [=]  |
|   * Look around (3-2-1)         [=]  |
|                                      |
|  My plans                            |
|   If ___ then I ___                  |
|   If I want to reply upset, then I   |
|   wait 20 minutes.                   |
|   [ Add a plan ]                     |
|                                      |
|  Support people                      |
|   Sam   [Call] [Text]                |
|                                      |
|  Soothing things  [Edit]             |
+--------------------------------------+
```

### 5.11 Journal entry
```
+--------------------------------------+
|  Cancel      Note             Save   |
|                                      |
|  All fields are optional.            |
|                                      |
|  What set it off?   (your triggers)  |
|  (Waiting)(Plans changed)(+ add)     |
|  Feeling            (Angry v)        |
|  How strong?        [ 0 ..... 10 ]   |
|  What did you want to do? ______     |
|  What did you do?        ______      |
|  What helped?            ______      |
|  What didn't?            ______      |
|                                      |
|  Saved on this device only.          |
+--------------------------------------+
```

### 5.12 Statistics
```
+--------------------------------------+
|  Statistics       (7d)(30d)(All)     |
|                                      |
|  Times used          12              |
|                                      |
|  Rating before -> after              |
|   9->5  8->6  7->4  6->3  ...        |
|   average change: 3 points           |
|                                      |
|  Most effective tools (3+ uses)      |
|   Slow out-breath   -3 avg   6 uses  |
|   Look around       -2 avg   4 uses  |
|                                      |
|  Common triggers                     |
|   Waiting            5               |
|   Plans changed      3               |
|                                      |
|  Based only on what you entered.     |
|  Not an assessment.                  |
+--------------------------------------+
```

### 5.13 Settings / Profile
```
+--------------------------------------+
|  Settings                            |
|  Profile (optional)                  |
|   (o) None / prefer not to say       |
|   ( ) ADHD  ( ) BPD  ( ) Both        |
|   This isn't a diagnosis. It only    |
|   changes how the app is set up.     |
|                                      |
|  Breathing comfort                   |
|   Pace: 3/5  [4/6]  5/7              |
|   (o) Breathe normally (no counting) |
|  Voice (o)   Haptics (o) [Medium]    |
|  Sensory overload mode (o)           |
|  Default length: Quick               |
|  Safety & Support        >           |
|  Privacy and data        >           |
+--------------------------------------+
```

### 5.14 Onboarding (data screen)
```
+--------------------------------------+
|  o o * o o                      Skip |
|                                      |
|   Your data stays on this phone.     |
|   No account. No tracking.           |
|                                      |
|   Save my notes on this device (o)   |
|   Save my statistics        (o)      |
|   (both off until you choose)        |
|                                      |
|   You can delete everything any time.|
|                                      |
|  +--------------------------------+  |
|  |           Continue             |  |
|  +--------------------------------+  |
|   Don't store anything               |
+--------------------------------------+
```

---

## 6. Interaction behaviour

### 6.1 Animation
- **Breathing pacer:** circle scales smoothly between 60 and 100 percent over the in/out durations (ease-in-out); no flashing or rapid movement; background gradient shifts very slowly (over 20 s) if allowed.
- **Transitions:** crossfade 250 ms between steps; no sliding, bouncing or springs. Buttons have a soft scale-to-0.98 press state.
- **Reduce Motion:** pacer becomes a static ring with a fill progress bar and text "In" / "Out"; all transitions become instant opacity changes; background shifts removed.
- No confetti, celebrations or score animations anywhere.

### 6.2 Haptics (Core Haptics; all adjustable and off-able; intensity soft/medium/strong)
| Event | Pattern |
|---|---|
| Emergency Mode start | One soft transient tap |
| Breathing in | Gentle rising continuous ramp (about 4 s), low sharpness |
| Breathing out | Longer, gently decaying continuous pulse (about 6 s) |
| Cycle end | One light tap |
| Pulse counting (REG-05) | Slow transient, about 1 per second |
| Tense / release | 5 soft ticks, then one long soft pulse |
| Stage change | Single soft tap |
| Selection | Standard light impact |
| Danger / Crisis open | One firm tap, no repeating |
| "Made it worse" tap | One soft tap, no buzz |
Sensory-overload mode: only selection and Crisis haptics, at low intensity. No haptics on devices that don't support it; fall back to visual cue.

### 6.3 Audio and voice
- Bundled audio (offline) with a calm, neutral voice; speaking rate adjustable; captions equal the on-screen step.
- Never autoplays above the system volume; respects silent mode and interruptions (calls). Audio is optional per exercise.
- Voice cues are short: "In." "Out." "Well done." No background music by default; optional soft tone (off by default).
- VoiceOver users can choose to use haptics or announcements for breathing phases.

### 6.4 Timing and auto-advance
- Interrupt auto-advances after 2 s or tap. Timed steps (breathing, pulses) advance on their own; steps requiring input wait.
- No step auto-exits. Inactivity for 60 s dims the screen and shows "Still here? [Continue] [Pause]"; the session is not lost.

### 6.5 Controls
- Pause freezes timers, haptics and audio; Resume restores the exact step.
- Exit asks one question: "Leave now? Nothing is lost." Default focus on "Stay".
- Skip stage: immediate. Switch: bottom sheet with three suggestions.
- Danger control is a fixed overlay on every Emergency Mode screen and does not scroll.

---

## 7. Copy guidelines

### 7.1 Voice
Warm, plain, steady, short sentences. Second person. Validate before asking. Avoid exclamation marks, all-caps (except the one Home button label and crisis numbers), jargon and clinical terms.

### 7.2 Rules
- One instruction per screen, about 10 words or fewer for Emergency Mode steps.
- Never say or imply: irrational, dramatic, overreacting, calm down (as an order), you should, just, simply, obviously, "snap out of it".
- Never assume abandonment fears, relationship pattern, or cause of a feeling. Triggers are the user's own.
- Name states, not labels. Never show "ADHD" or "BPD" in widgets, notifications or step text.
- Distraction is "getting through the peak" or "a bridge", not "avoiding".
- Do not push reconciliation or contact. In break/reply contexts, add safety options.
- Statistics: describe, never judge or predict.
- Safety copy: no claims of monitoring or sending help.

### 7.3 Do and don't
| Don't | Do |
|---|---|
| "You're overreacting." | "This feels big right now. That makes sense." |
| "Calm down!" | "Let's slow things down together." |
| "You're being irrational." | "Your feelings are real. We'll take it one step at a time." |
| "Stop being so dramatic." | "A lot is happening. You don't have to figure it all out now." |
| "You must be afraid of being abandoned." | "What set it off? You decide what goes here." |
| "Just breathe." | "Breathe in. Then out, a bit longer. Or choose something else." |
| "You missed 3 days. Your streak is gone." | (Nothing. No streak exists.) |
| "Your anger level is high - seek help." | "That's a lot. Want your plan or someone to talk to?" |
| "Great job! You've got this!!" | "Well done. Let's check how you feel." |
| "Are you sure you want to quit?" | "Leave now? Nothing is lost." |
| "Reconcile with them." | "A break is okay. You can decide what comes next." |
| "Your results show improvement." | "On average your rating went from 8 to 5." |
| "Help is on the way." | "If you are in danger, call [number] now." |

### 7.4 Localisation notes
String Catalog keys by feature; no concatenation; allow 40 percent expansion; use plural variants; avoid idioms; crisis numbers from config, not strings. Russian and Polish later; both need clinical copy review.

---

## 8. Visual design tokens

### 8.1 Colour (semantic; WCAG 2.2 AA verified pairs)
| Token | Light | Dark | Use |
|---|---|---|---|
| bg.base | #F6F4EF (warm off-white) | #14181C (deep slate) | Screen background |
| bg.surface | #FFFFFF | #1E252B | Cards |
| bg.sunken | #ECE9E1 | #0F1316 | Inset areas |
| text.primary | #1D2A33 | #EEF1F3 | Body (contrast over base about 13:1 / 14:1) |
| text.secondary | #4B5A64 | #B4C0C8 | Secondary (over 4.5:1) |
| calm.primary | #2F6F73 (teal) | #6FC3C6 | Primary button fill / ring (white text on light fill 5.6:1; dark text #0F1316 on dark fill) |
| calm.primaryText | #FFFFFF | #0F1316 | Text on primary |
| calm.soft | #D8ECEC | #1F3A3C | Chips, tint |
| accent.warm | #B26A3C (muted terracotta) | #E3A27A | Secondary highlights, selection ring |
| focus.ring | #1F5FAF | #8EC1FF | Focus outline |
| danger.bg | #B3261E | #F2B8B5 | Crisis/danger control only (white or #410E0B text) |
| danger.text | #FFFFFF | #410E0B | Text on danger |
| divider | #D7D3C9 | #2E383F | Lines |
Rules: not colour alone (icons and words always); no red/green for good/bad in statistics; no pure #FFFFFF page backgrounds in dark; avoid saturated yellows. Increase Contrast mode raises text.secondary and borders one step. All pairs to be re-checked in the contrast audit.

### 8.2 Typography
System font (SF Pro), Dynamic Type via text styles; no fixed sizes.
| Role | Style | Weight | Notes |
|---|---|---|---|
| Home button | .largeTitle (min 28 pt base) | Bold | All caps allowed; scales to AX5 |
| Step instruction | .title2 | Semibold | Max ~10 words |
| Body | .body | Regular | |
| Caption | .footnote | Regular | Warnings use .callout, not small |
| Numbers (rating) | .title, monospaced digits | Medium | |
Line height 1.3 or more; left aligned; max line width about 34 characters in step screens; letter spacing default.

### 8.3 Shape, spacing, targets
- 8 pt grid. Screen margins 20 pt. Corner radius 20 pt (cards), 28 pt (primary buttons), capsule chips.
- Targets: minimum 44x44 pt; primary 56 pt tall; Home button at least 40 percent of screen height; danger control 48 pt tall.
- Shadows soft or none; borders 1 pt for contrast in Increase Contrast mode.
- Icons: SF Symbols, rounded variants, always with text labels for key actions.

### 8.4 Dark and light
Both are first-class; follow system by default with override. Emergency Mode background uses bg.base with a slowly shifting tint (disabled by Reduce Motion). Dark mode avoids pure black to prevent halation; both modes use same layout.

---

## 9. Accessibility requirements

| Area | Requirement |
|---|---|
| VoiceOver | Every control labelled; hints for non-obvious actions; focus order: step text, primary action, secondary controls, danger control; announce stage changes, breathing phases ("Breathe in", "Breathe out") and the re-rate result; custom actions on cards (Start, Favourite). Danger control labelled "I'm in danger. Opens emergency numbers." |
| Dynamic Type | Supports up to AX5; layouts switch to vertical stacks; no clipped instruction text; scrollable only for non-critical content; primary action remains reachable (sticky bottom). |
| Reduce Motion | Static ring pacer, instant transitions, no animated gradients. Haptics unaffected unless user disables. |
| Contrast | AA in both modes; Increase Contrast supported; focus ring visible. |
| Touch | 44 pt minimum; spacing at least 8 pt between targets; no gestures required (swipe optional only); no time-limited taps. |
| Haptics and audio | All cues have visual or textual equivalents and vice versa; haptics can be turned off; audio has captions. |
| Voice Control and Switch Control | Visible labels match accessibility names; all actions reachable sequentially. |
| Cognitive | One instruction per screen; plain language; consistent control placement across stages; no hidden gestures; no mandatory writing; generous time. |
| Sensory | Sensory-overload mode removes motion, audio and haptic pulses, lowers brightness contrast peaks, favours external grounding. |
| Localisation | Right-to-left readiness for future locales; no text in images. |
| Testing | VoiceOver walk-through of the 10 scenarios; AX5 screenshots of all key screens; Accessibility Inspector audit; testing with users with ADHD and BPD where possible. |

---

## 10. States and edge cases

- **Interruptions:** phone call or app switch pauses the session; return shows "Continue / Start over / Exit".
- **No haptics (iPad, older devices):** visual cue only; no error.
- **Silent mode:** audio muted automatically with in-app note once.
- **Airplane mode:** everything works; Crisis shows the note about calling.
- **No profile or data:** default flows work; empty states neutral.
- **Data deletion:** after Delete all data, onboarding appears; widgets reset.
- **App lock on:** Emergency Mode generic flow and public numbers open without unlock; personal items prompt for Face ID or passcode **[CR]**.
- **Unknown country:** 112 and findahelpline.com.
- **Loop at high intensity:** after the allowed Refocus loops, safety plan and contacts are offered; the user may continue.
- **Repeated danger or loops (3 in 24 h):** a gentle, dismissible card suggests talking to a professional and reviewing the plan **[CR]**.
- **Exit during Crisis:** "I'm safe now" leaves without questions.

---

## 11. Handoff checklist for design and engineering

1. Wireframes above become Figma frames at 393x852 and at AX5 text size.
2. Tokens exported to an Asset Catalog colour set with light/dark/high-contrast variants.
3. Copy lives in String Catalogs; run copy lint for banned words (7.2).
4. Haptic patterns prototyped on device; breathing audio recorded and loudness-normalised.
5. Prototype test of: Emergency Mode launch time (under 1 s), 1-tap reachability, VoiceOver flow, Reduce Motion.
6. Clinical review sessions to approve all **[CR]** items before build freeze.
