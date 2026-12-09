# 03 - Product Requirements Document (PRD)

**Product (working name):** Steady - emotional-regulation companion for people with ADHD, BPD, both, or similar difficulties
**Platform:** iOS 17+, SwiftUI, SwiftData, no backend. English UI first; all strings localisable (Russian and Polish later).
**Source of clinical design:** `/mnt/project-files/research/reports/ADHD BPD emotional regulation evidence.md` (the "Evidence Report").
**Status:** Draft v0.1 for owner and clinical review. Items marked **[CR]** need sign-off by a clinical expert before release.

> **What this app is not.** It is not a diagnostic tool, not a treatment, and not a crisis service. It is a skills-practice and self-management aid to use alongside professional care. The Evidence Report found that no technique here has been tested as a stand-alone, in-the-moment tool in ADHD or BPD samples, and that meta-analyses of BPD apps found no significant effect on BPD symptoms. Product claims and store copy must stay inside that boundary (see 1.3).

---

## 1. Product vision and positioning

### 1.1 Vision
When feelings spike, one tap gives a person a calm, short, guided path that lowers arousal first, helps them think second, and gets them to real help early if they are in danger. Outside emergencies, it helps them prepare while calm (if-then plans, safety plan, toolkit) and see, privately, what tends to help them.

### 1.2 Design principles (from the Evidence Report)
1. **Lower arousal first, think second.** Regulate always precedes cognitive work. No cognitive step before Regulate when intensity is 7 or above.
2. **Never discharge, never rev up.** No venting, punching or intense exercise in the anger route. No open-ended "why are you angry" prompts at high intensity.
3. **Escalate early.** A danger check at entry and a one-tap route to emergency and crisis numbers on every screen.
4. **Plans made while calm beat plans made in crisis.** If-then plans (strongest cognitive effect in the report, d+ 0.91, healthy and mixed samples) and the safety plan are first-class features.
5. **Route by present state, not by diagnosis.** Intensity, emotion tag and safety drive the flow. A profile only tunes defaults.
6. **The user is in control.** Skip, switch, pause, exit at any time. "Made it worse" gets an immediate alternative.
7. **Private by construction.** Offline, local, encrypted, no analytics, no ads, no accounts.
8. **Measure honestly.** Before/after intensity and skill use are logged locally so the user (and later, with consent, a clinician) can see what helps. No clinical interpretation.

### 1.3 Claims policy (regulatory posture)
| Allowed wording | Not allowed |
|---|---|
| "Skills practice and self-reflection" | "Treats", "cures", "reduces symptoms of" ADHD/BPD |
| "Tools some people find calming" | "Clinically proven", "reduces self-harm" |
| "Not a substitute for professional care" | Risk prediction, "detects crisis", "we will send help" |
| "Based on skills used in therapy" | "DBT in your pocket" as a treatment claim |

Rationale: FDA general-wellness, MHRA intended-purpose and EU MDR classification depend on claims; the wellness framing is also the only framing the evidence supports. **[CR]** Legal/regulatory review of store copy before submission. Apple 1.4.1 requires a "check with a doctor" reminder; Apple asks regulated-field apps to be submitted by a legal entity.

---

## 2. Target users and personas

Primary: adults (18+) who experience intense, fast-moving emotions, especially anger, shame, hurt or overwhelm, and who want a short in-the-moment tool. Under-18 use is out of scope for MVP (age gate at onboarding; 18+ confirmation; [CR] minors policy).

| Persona | Context | Needs | Design implications |
|---|---|---|---|
| **Maya, 29, ADHD (diagnosed)** | Gets flooded by frustration at work; can't hold instructions in mind when upset; abandons apps with friction | Zero-friction launch, very short steps, game-like refocus, external cues, plans prepared in advance | One instruction per screen (about 10 words), auto-advance, haptic/visual cues, big buttons, if-then plans, no mandatory journaling |
| **Jordan, 34, BPD (diagnosed)** | Intense, unstable anger and hurt in relationships; wary of being judged or invalidated | Validating, non-blaming language; anger-specific route; non-breath alternatives; safe interpersonal pause; crisis plan one tap away | Validating copy, "getting through the peak" framing, trauma-sensitive defaults (external anchors, no body scan, no forced breath-holds), safety plan reachable from every stage |
| **Sam, 26, ADHD + BPD** | Highest dysregulation; both impulsivity and instability | Both sets of adaptations; earlier safety-plan surfacing | Short steps plus validating tone; safety plan offered after one unresolved Refocus loop **[CR]** |
| **Alex, 41, no diagnosis** | Recognises the pattern, has never been assessed; may feel wary of labels | Help without a label; no "are you sure you're X" | Profile optional ("None / Prefer not to say" is a full-quality choice); both adaptation sets by default; no label shown in copy |

Secondary stakeholders (not users in MVP): clinicians (possible read-only export later), trusted contacts (receive nothing from the app; user messages them via Messages/Phone).

---

## 3. Scope and prioritisation (MoSCoW)

| Priority | Feature | Release |
|---|---|---|
| **Must** | Home with dominant "I NEED TO CALM DOWN" | MVP |
| **Must** | Emergency Mode: Interrupt (danger check, intensity, emotion tag) > Regulate > Refocus > Understand > Choose; Quick/Standard/Deep | MVP |
| **Must** | Crisis screen and persistent "I'm in danger" access; emergency and crisis numbers by country (versioned config) | MVP |
| **Must** | Safety plan (Stanley-Brown fields), trusted contact, disclaimer | MVP |
| **Must** | Skip / switch technique / pause / exit at any time; "Made it worse" alternative | MVP |
| **Must** | Post-exercise feedback and local adaptive recommendations (rule-based) | MVP |
| **Must** | Guided Exercise library with filters and required exercise fields | MVP |
| **Must** | Offline-first, local encrypted storage, explicit consent, secure deletion, no ads/analytics | MVP |
| **Must** | Dark/light, Dynamic Type, VoiceOver, Reduce Motion, haptics toggle | MVP |
| **Must** | Onboarding with consent and optional profile | MVP |
| **Should** | Personal Toolkit with favourites prioritised in emergencies | MVP |
| **Should** | If-then plan authoring (calm-state setup) | MVP |
| **Should** | Optional Emotional Journal; Trigger Tracker | MVP |
| **Should** | Statistics (descriptive only) | MVP |
| **Should** | Audio guidance (bundled, offline) and haptic pacer | MVP |
| **Should** | Lock-screen/Control Center widget, Action Button and Siri Shortcut to launch Emergency Mode | MVP |
| **Should** | Optional app lock (Face ID/passcode) | MVP |
| **Could** | Apple Watch haptic pacer | Later |
| **Could** | Export of data to a file for the user's clinician (user-initiated, local) | Later |
| **Could** | Gated cold-on-cheeks exercise | MVP behind health gate **[CR]**; drop if review not complete |
| **Could** | Cyclic sighing (Deep, opt-in) | MVP if [CR] approves |
| **Won't (MVP)** | Accounts, cloud sync, backend, analytics, ads, social features | - |
| **Won't (ever by default)** | Venting/punching, intense exercise for anger, forced breath-holds, body scan as default | - |
| **Won't (MVP)** | AI chat, keyword risk detection of free text, medication tracking, diagnosis screening, notifications nudging streaks | Revisit with clinical oversight |
| **Later** | Russian and Polish localisation; iCloud-free encrypted local backup; clinician pilot with outcome study | Post-MVP |

---

## 4. Functional requirements

### 4.1 Home
- **FR-1** Home shows one dominant, full-width button labelled "I NEED TO CALM DOWN" occupying at least 40 percent of the screen height. It is the first focusable element for VoiceOver.
- **FR-2** Home shows a secondary, always-visible "I'm in danger" control (see FR-30). No other control competes visually with the primary button.
- **FR-3** Home may show up to three shortcut chips (user's favourite tools, "My plan"). Home never shows streaks, scores or reminders of missed days.
- **FR-4** Tab/section navigation: Home, Exercises, Toolkit, Journal, Insights (Trigger Tracker + Statistics), Settings. Safety & Support is reachable from Home and Settings and via the persistent danger control.

### 4.2 Emergency Mode
- **FR-10** Starts from Home button, lock-screen widget, Control Center control, Action Button and Siri/Shortcuts (App Intents). From any entry the first screen is the Interrupt screen.
- **FR-11 Interrupt.** Screen 1 is a pause message and haptic pulse. Screen 2 asks "Are you or someone else in danger right now?" with Yes / No / Not sure. Yes or Not sure routes to the Crisis screen (FR-30). **[CR]** wording.
- **FR-12** After "No", user rates intensity 0-10 and may choose an emotion tag (Anger, Fear, Hurt, Shame, Numb, Other, Skip). Rating is one tap; tag is optional.
- **FR-13 Duration choice.** Quick (30-60 s), Standard (2-3 min), Deep (5-10 min). Default is user's setting, otherwise Quick when intensity is 7 or above, else Standard. The user can change it on the Intensity screen in one tap.
- **FR-14 Regulate.** Default technique is extended-exhale breathing (about 4 s in / 6 s out) with visual plus haptic pacer, adjustable (FR-20). Alternatives, one tap away on every Regulate screen: "I don't want to focus on breathing" leads to tense-release, release-only, haptic counting, or (only if the health gate is passed) cold on cheeks. Anger tag hides intense-exercise and venting options (neither exists in the MVP library; the rule is kept for future content).
- **FR-15 Re-rate.** After Regulate, user re-rates intensity. Routing: 7-10 leads to Refocus; 4-6 leads to short Refocus then Understand (label only); 0-3 leads to Understand (label plus one concrete reappraisal/distancing prompt). **[CR]** thresholds.
- **FR-16 Refocus loop.** If intensity is still 7 or above after Refocus and re-rate, repeat Refocus at most 2 times, then offer the safety plan and trusted contact. For users with profile "Both" or "None", offer after 1 loop **[CR]**. The app never blocks; "Keep going" remains available.
- **FR-17 Understand.** Affect label (single tap grid, no free text required). Reappraisal/distancing prompts unlock only at self-rating 3 or below, as selectable concrete options.
- **FR-18 Choose.** Show the user's own if-then plans matching the emotion tag, then options: break script, message a support person, STOP, pros/cons (rating 3 or below), opposite action (rating 3 or below), "I'm OK for now". Favourites ranked first.
- **FR-19 Controls on every stage.** Persistent: Pause, Skip stage, Switch technique, Exit (with "save nothing" default), and "I'm in danger". Exit never asks the user to justify; confirmation is one tap.
- **FR-20 Breathing comfort.** Settings and in-session: pace presets (3/5, 4/6, 5/7 s), "breathe normally" mode (no counting), haptic on/off, "I felt dizzy or tingly" button that immediately stops breath pacing and offers a non-breath alternative.
- **FR-21 Progress.** Each stage shows a simple progress indicator (dots/segments of the stage flow and a thin time bar). No countdown pressure language.
- **FR-22 Feedback.** After Emergency Mode or any library exercise: "Did that help?" with Helped / No change / Made it worse, an optional "Use this again" toggle, and a post-intensity rating. Feedback is optional and skippable.
- **FR-23 Made it worse.** Selecting "Made it worse" immediately shows an alternative screen (validating message, two alternatives from a different category - non-breath if breath was used - plus "Stop for now" and crisis access) before any other question. The offending exercise is down-ranked immediately (FR-41).
- **FR-24** Emergency Mode state survives interruption (phone call, app switch). On return the user lands on the same screen with "Continue / Start over / Exit".

### 4.3 Safety and crisis
- **FR-30 Persistent danger access.** A control labelled "I'm in danger" (icon plus text, at least 44x44 pt, high contrast) is on every screen during Emergency Mode and on Home, Exercises and Toolkit. It opens the Crisis screen in one tap.
- **FR-31 Crisis screen** (one action per screen, large buttons): (1) local emergency number as `tel:` button; (2) crisis line call and text via `tel:`/`sms:`; (3) user's safety plan; (4) if danger is to others: "Put distance between you and the other person if you can do so safely" plus the emergency number **[CR]**. Works offline and while the device is locked-then-unlocked (no network).
- **FR-32** The app must not claim to monitor the user or send help, and must not instruct the user to keep using the app instead of calling.
- **FR-33 Safety plan.** User-authored, offline, Stanley-Brown fields: warning signs, internal coping strategies, people/places for distraction, people to ask for help, professionals/agencies, making the environment safer. Reachable from every screen via Crisis screen and from Safety & Support.
- **FR-34 Trusted contact.** User stores name and number; one-tap call or pre-filled text composed in Messages (user taps Send). No automatic messages, ever.
- **FR-35 Country numbers.** Emergency and crisis numbers come from a bundled, versioned config (country, number, type, source URL, status, last-verified date). Default country from device region, user-changeable. Unknown country: 112 shown as EU default plus findahelpline.com. Entries with status UNVERIFIED are not released (release gate, 9.2). Ukraine 7333 is not shown as active; fall back to findahelpline.com.
- **FR-36 Repeated danger/looping.** If the user selects "danger" or loops at 7 or above repeatedly (3 times in 24 h), gently suggest professional help and reviewing the safety plan; never block or lock the app **[CR]**.
- **FR-37 Disclaimer** shown at onboarding and in Safety & Support: not a medical device, not diagnostic, not emergency service; check with a doctor/therapist.
- **FR-38** No free-text keyword risk detection in MVP.

### 4.4 Guided Exercises
- **FR-40 Library.** Filterable by intensity band (High 7-10, Medium 4-6, Low 0-3), duration (Quick/Standard/Deep), type (Breathing, Body, Attention, Grounding, Thinking, Action plan, Safety) and suitability (ADHD-friendly, BPD-friendly). Search by name. Filters are combinable and show active state clearly.
- **FR-41** Each exercise record contains: id, name, purpose (one sentence), step-by-step instructions (one per screen), duration, evidence grade with plain-language note, warnings, optional audio asset, stage, tags, ADHD/BPD suitability. Evidence grade is shown with a "?" explainer that states, where true, "Studied mostly in people without ADHD or BPD".
- **FR-42** Any exercise can be run stand-alone with the same controls (pause, skip step, exit) and feedback as in Emergency Mode.
- **FR-43 Warnings** appear before the first step and are dismissible per exercise after first viewing, except health-gated exercises, which re-show the gate until acknowledged and can be revoked in Settings.
- **FR-44** Audio is optional, bundled, offline; plays with captions/step text; respects silent switch setting and an in-app voice toggle; audio never autoplays at volume above system level.

### 4.5 Adaptive recommendations
- **FR-45** Rank techniques per user by their own pre/post intensity change and Helped ratings. Until about 5 uses per technique, use evidence-based defaults **[CR]**.
- **FR-46** "Made it worse" lowers rank immediately and suppresses the technique for the rest of the session; two "Made it worse" ratings remove it from suggestions (still in library; user can reset). 
- **FR-47** Never auto-promote cold exposure or exercise whatever the ratings. Never move cognitive steps ahead of Regulate at intensity 7 or above.
- **FR-48** Engine has a "provide nothing" outcome: if the user skips repeatedly or ends quickly, it shows fewer suggestions rather than more.
- **FR-49** Track skill use (which technique, when) locally; no proactive prompts beyond optional user-set reminders (max one per day, user-defined time, off by default).

### 4.6 Personal Toolkit
- **FR-50** User can favourite exercises, write and order if-then plans ("If ___, then I ___"), save break scripts, list soothing items (senses), and add support contacts.
- **FR-51** Favourites are shown first in Emergency Mode Choose and as alternatives when a technique is switched, subject to FR-47 gating and the current intensity.
- **FR-52** Plan editor offers neutral templates and never preselects a trigger or relationship scenario. Plans aimed at "ending contact" or pressuring a partner are not offered as templates; a caveat shows for break scripts (see Exercise CHO-02).

### 4.7 Emotional Journal and Trigger Tracker
- **FR-60** Journal is optional and never required. Entry is offered only after regulation (after Choose) as "Save a note?" with "Not now" as the default focus. User can disable the prompt.
- **FR-61** Entry fields (all optional except at least one): trigger (from user-defined list or free text), emotion (label grid), intensity (0-10), urge (free text or chips), response (what I did), what helped, what did not. Entries can be edited and deleted.
- **FR-62** Trigger Tracker: user-defined triggers only. Optional neutral starter examples (collapsed, none preselected). Shows count per trigger and last occurrence; user can rename, merge, delete.
- **FR-63** Journal and tracker never show interpretive text such as "you tend to..." or "this suggests...".

### 4.8 Statistics
- **FR-70** Show for a selectable range (7 days, 30 days, all): number of times Emergency Mode used; intensity before vs after (average and per-use list); most effective tools (average drop with number of uses; shown only for 3 or more uses); common triggers (counts).
- **FR-71** No clinical interpretation, no scores, no streaks, no badges, no red/green judgement colours, no "you missed" language. Copy is descriptive ("Your rating went from 8 to 5 on average after Slow out-breath, 6 uses.").
- **FR-72** A plain note: "These numbers come only from what you entered. They are not an assessment." Empty states are neutral and encouraging without pressure.

### 4.9 Settings and personalisation
- **FR-80 Profile.** Optional single choice: ADHD / BPD / Both / None or prefer not to say (default None). No diagnosis disclosure required or asked. Text: "This only changes how the app is set up for you. It isn't a diagnosis." Profile changes defaults only (step length, game-like Refocus first for ADHD, safety plan prominence, copy tone). Never displayed as a label in screens, widgets or notifications.
- **FR-81** Breathing comfort (FR-20), voice (on/off, voice choice, speed), haptics (on/off, intensity: soft/medium/strong), sensory-overload/dissociation mode: reduces motion and brightness, removes audio and haptic pulses, prefers external grounding and shorter steps, avoids body-focused techniques (body scan, breath focus defaulted off).
- **FR-82** Default session length, country for emergency numbers, appearance (system/light/dark), text size note (follows system Dynamic Type), app lock, reminders (default off), language (system).
- **FR-83 Data controls:** consent review and withdrawal, export (Later), **Delete all data** with secure deletion (NFR-31), per-section delete (journal, tracker, stats).

### 4.10 Onboarding
- **FR-90** Onboarding of at most 5 screens, skippable after the consent screen: (1) what the app is and is not; (2) explicit consent to store data locally on the device (granular: journal, tracker/statistics; each off by default); (3) emergency number country and optional trusted contact (skippable); (4) optional profile and breathing comfort (skippable); (5) invitation to write one if-then plan or safety plan (skippable). Emergency Mode works before onboarding is completed.
- **FR-91** User can leave and re-enter onboarding items later from Settings. Nothing is mandatory except acknowledging the disclaimer and consent choice (including "Don't store anything", in which case journal/tracker/statistics are disabled and the app still works).

### 4.11 Language and localisation
- **FR-95** All user-visible strings in String Catalogs; no concatenated sentences; plural rules; layout tolerates 40 percent text expansion. Crisis numbers config is per country, independent of UI language. Russian and Polish added post-MVP; copy reviewed by clinicians fluent in each language.

---

## 5. Non-functional requirements

### 5.1 Performance and availability
- **NFR-1** Emergency Mode is reachable in 1 tap from Home and 1 tap (widget/Action Button/Shortcut) from outside the app.
- **NFR-2** From tap to first interactive Interrupt screen: under 1 s on a warm start and under 1 s on a cold start on iPhone 12 or newer (p95, measured in XCTest/Instruments), with no network access, no data migration blocking, and no splash animation. Emergency Mode screens must not depend on SwiftData loading; first screens use bundled constants.
- **NFR-3** Every interaction responds within 100 ms (haptic and visual). Breathing pacer animation holds 60 fps (120 on ProMotion) and haptic timing error under 100 ms vs. visual.
- **NFR-4** App binary under 150 MB including bundled audio; memory under 150 MB in Emergency Mode.
- **NFR-5** Battery: a 10-minute Deep session uses under 3 percent battery on a reference device.

### 5.2 Offline
- **NFR-10** All core functions (Emergency Mode, library, crisis screen, toolkit, journal, stats, settings) work with no network. No feature requires connectivity. `tel:` and `sms:` links work in airplane-mode-off cellular contexts; in airplane mode the app shows a plain notice on the Crisis screen.
- **NFR-11** The app makes no network requests in MVP. (Enforced by a CI check on URLSession/network imports and by having no networking entitlements beyond OS defaults.)

### 5.3 Accessibility
- **NFR-20** Dynamic Type through AX5 on all screens; key flows remain usable (buttons grow, text wraps, no truncation of instructions).
- **NFR-21** Full VoiceOver and Voice Control support: labels, hints, traits, logical order, announcements on stage change and breathing phase; haptic and audio alternatives to visual-only cues; breathing can be done by VoiceOver announcements or haptics only.
- **NFR-22** Reduce Motion respected: pacer becomes a static progress ring with text cue; no parallax or crossfades beyond opacity changes.
- **NFR-23** WCAG 2.2 AA contrast in light and dark (text 4.5:1, large text and UI components 3:1); never colour as sole carrier of meaning; minimum touch target 44x44 pt, primary actions 56 pt or larger.
- **NFR-24** Support Bold Text, Increase Contrast, Reduce Transparency, Switch Control, and Smart Invert-safe images.
- **NFR-25** Cognitive accessibility: one instruction per screen, plain language (reading age about 8th grade or lower), no timeouts that remove the user from a screen without warning.

### 5.4 Privacy and security
- **NFR-30** Local storage only (SwiftData). No iCloud for health content (Apple 5.1.3), no third-party SDKs, no analytics, no crash-reporting SDKs that transmit data, no advertising identifiers, no accounts.
- **NFR-31 Secure deletion.** "Delete all data" erases the SwiftData store, Keychain items, caches, pending notifications and widget data, via cryptographic erase (destroy the data-encryption key) followed by file removal; confirmed with a final screen. Deleting the app removes everything.
- **NFR-32 Encryption.** Journal, trigger, statistics and safety-plan content stored with Complete Protection (NSFileProtectionComplete) as a baseline, plus app-level encryption with a key in the Keychain (device-only, `WhenUnlockedThisDeviceOnly`). Emergency numbers config is public and unprotected so the Crisis screen works at any time. Whether the user's own safety plan should use a weaker class (available after reboot before first unlock) is an engineering/clinical trade-off **[CR]**. SwiftData store encryption and Keychain attributes must be verified by engineering (not verified in the Evidence Report).
- **NFR-33** Explicit, granular, revocable consent for storing health-related data (GDPR Art. 9); in-app privacy policy (Apple 5.1.1); privacy nutrition label "Data Not Collected".
- **NFR-34** Widgets, Shortcuts, notifications and screenshots contain no personal content. Lock-screen widget shows only the generic "Calm down" action. App switcher snapshot is blurred when the app has sensitive content on screen.
- **NFR-35** Optional app lock; Emergency Mode generic flow and the Crisis screen's public numbers are available without unlocking; personal items (plans, safety plan, journal) require unlock when lock is on **[CR]**.
- **NFR-36** No logging of user content to system logs in release builds.

### 5.5 Safety and clinical governance
- **NFR-40** Crisis copy, thresholds, health gates, time-out/break scripts and the Refocus loop limits are **[CR]** and are release-blocking until signed off.
- **NFR-41** Crisis numbers: versioned config with source and last-verified date; scheduled re-verification each release; a unit test fails the build if an entry lacks source/date or has status UNVERIFIED (2019 audit: faulty numbers in 9 percent of suicide/depression apps).
- **NFR-42** Pre-launch safety testing with scripted scenarios (section 7) and a clinician-supervised pilot **[CR]**; BPD app trials recorded suicide attempts in some arms, so monitoring for harm in pilot is required.
- **NFR-43** Language rules (validation, no "irrational/dramatic", no abandonment assumption) enforced by a copy lint list and a review checklist.

### 5.6 Quality and maintainability
- **NFR-50** iOS 17+; supports iPhone (portrait) in MVP; iPad runs compatibility layout. Swift concurrency; unit test coverage of the routing engine (all decision-tree branches) at 95 percent or higher; UI tests for the 10 validation scenarios.
- **NFR-51** Content (exercises, copy, numbers) is data-driven (bundled JSON/String Catalogs) so clinical changes need no code change.
- **NFR-52** Localisation-ready (FR-95); pseudo-localisation test passes.

---

## 6. Emergency Mode specification summary (for engineering)

### 6.1 Stage logic
```
Interrupt (danger Y/N/Not sure; intensity 0-10; tag) -> Regulate -> Re-rate
  >=7  -> Refocus -> Re-rate  (loop max 2x; 1x for Both/None) -> offer safety plan + contacts
  4-6  -> short Refocus -> Understand (label only) -> Choose
  <=3  -> Understand (label + one reappraisal/distancing prompt) -> Choose
Choose -> Feedback -> optional Journal (never forced)
Any time: Pause | Skip | Switch | Exit | I'm in danger -> Crisis
```
Thresholds (7 / 4-6 / 3) are design inferences, not empirically specified **[CR]**.

### 6.2 Duration variants
| Variant | Content | Note |
|---|---|---|
| Quick 30-60 s | Interrupt, 3-5 extended-exhale cycles (or 2 tense-release cycles), one Choose card with the top if-then plan | Extrapolation: breathing evidence is for 5 min or longer **[CR]** |
| Standard 2-3 min | Interrupt, about 90 s Regulate, re-rate, 30-60 s Refocus, label, Choose | Matches intensity gating |
| Deep 5-10 min | Interrupt, 5 min Regulate, Refocus if needed, label, concrete reappraisal/distancing, if-then plan or pros/cons, optional two-line reflection | Closest to tested dose; reflection only after regulation |

### 6.3 Profile adaptations (defaults only)
| Setting | ADHD | BPD | Both / None |
|---|---|---|---|
| Step text | Max about 10 words, auto-advance on cues | Same length, validating phrasing | ADHD length plus validating phrasing |
| Default Refocus | Game-like mini-task | External grounding, framed as getting through the peak | Both options offered |
| Regulate default | Externally paced breathing with haptics | Breathing with a non-breath alternative visible | Both visible |
| Safety plan prominence | Standard | High (in Choose and after loop) | High; earlier surfacing **[CR]** |
| Trauma-sensitive defaults | Standard | On (external anchors, no body scan, no forced holds) | On |

### 6.4 Never in the MVP flow
Venting or punching, intense exercise for anger, breath-holds, body scan, open-ended rumination prompts at high intensity, "RSD" or abandonment labels, unsupervised cold exposure without the health gate.

---

## 7. User stories and acceptance criteria

Each of the 10 validation scenarios has one primary story; extra stories follow.

### US-1 Sudden intense anger (Validation scenario 1)
**As** someone who just felt a surge of anger, **I want** a one-tap path that calms my body first, **so that** I don't act on the peak.
- **Given** I am on Home, **When** I tap "I NEED TO CALM DOWN", **Then** the Interrupt screen appears in under 1 s and the first question is the danger check.
- **Given** I answered "No" and rated intensity 9 with tag "Anger", **When** the flow continues, **Then** Regulate (extended-exhale breathing) starts before any thinking step, and no venting/intense-exercise option is offered.
- **Given** my re-rating is still 8, **When** I finish Refocus, **Then** I see a re-rate and, if still 7 or above, at most one more loop (two for ADHD profile) before the safety plan and contacts are offered.
- **Given** I finish, **When** the feedback screen shows, **Then** I can rate Helped / No change / Made it worse and skip entirely.

### US-2 ADHD, can't concentrate (scenario 2)
**As** someone who cannot hold instructions in mind when upset, **I want** very short steps and external cues, **so that** I can follow along.
- **Given** profile ADHD (or None), **When** any Emergency Mode step is shown, **Then** it has one instruction of about 10 words or fewer, a large primary button, a progress indicator, and a haptic or visual cue.
- **Given** a Refocus step, **When** it begins, **Then** the default is a game-like mini-task of 30-90 s with automatic advance.
- **Given** I do nothing for 15 s, **When** the step is a timed one, **Then** the step continues on its own and a gentle cue repeats; it never exits silently.
- **Given** I never write a journal entry, **When** I use the app for a month, **Then** no screen blocks, nags, or shows a "missed" message.

### US-3 BPD, interpersonal distress (scenario 3)
**As** someone upset after an interaction, **I want** non-judgmental support and a safe way to pause, **so that** I don't send or say something I regret.
- **Given** I tag "Hurt" or "Anger" after an interaction, **When** I reach Choose, **Then** I see my own if-then plans first, then "Take a break" and "Pause before replying", with validating text that never says "irrational" or "dramatic" and never assumes abandonment fears.
- **Given** I open "Take a break", **When** the script appears, **Then** the caveat explains that a break is for calming down and that, if I feel unsafe with someone, I can go to support options; no step urges reconciliation.
- **Given** I choose "Reach out", **When** I tap a person, **Then** Messages opens with an optional pre-written text that I send myself.
- **Given** I define my own triggers, **When** I log one, **Then** it is saved as typed; the app suggests none by default.

### US-4 Breathing is uncomfortable (scenario 4)
- **Given** the breathing screen is showing, **When** I tap "I don't want to focus on breathing", **Then** the pacer stops within 200 ms and I see tense-release, release-only, haptic counting (and cold on cheeks only if the gate is passed).
- **Given** I tap "Dizzy or tingly", **When** it is pressed, **Then** pacing stops, the text says "Breathe normally. You're okay to stop.", and a non-breath alternative is offered.
- **Given** I set "breathe normally" in Settings, **When** I start Regulate, **Then** the default is Easy breathing (REG-02) and breath counts are never displayed.
- **Given** sensory-overload mode is on, **Then** breath-focused exercises are not the default.

### US-5 Wants to stop (scenario 5)
- **Given** any stage of Emergency Mode, **When** I tap Pause, **Then** all timers and audio stop and I can resume or exit.
- **Given** any screen, **When** I tap Exit, **Then** one confirmation appears ("Leave now? Nothing is lost."), and on confirm I return to Home with no guilt text; partial sessions are saved only if I choose.
- **Given** I tap Skip, **When** pressed, **Then** the next stage starts (with safety checks intact: danger control still visible).
- **Given** I switch technique, **Then** I see up to 3 alternatives suited to my current intensity.

### US-6 Offline (scenario 6)
- **Given** airplane mode and no Wi-Fi, **When** I launch the app and run Emergency Mode, **Then** all stages, audio, haptics, crisis numbers and my safety plan work.
- **Given** airplane mode, **When** I open the Crisis screen, **Then** numbers are shown, and `tel:` works if cellular calling exists; otherwise a plain note explains how to reach help when connectivity returns.
- **Given** a network inspector, **When** I use the app for any flow, **Then** zero network requests are made.

### US-7 Exercise made it worse (scenario 7)
- **Given** I finished a breathing exercise, **When** I tap "Made it worse", **Then** within 300 ms an alternative screen shows: "Thanks for telling me. That didn't work for you. Let's try something different." with two alternatives from a different category and "Stop for now" and "I'm in danger".
- **Given** I chose an alternative, **Then** the original is down-ranked immediately and not offered again this session; after two "Made it worse" ratings it no longer appears in suggestions.
- **Given** I rated worse and the post-intensity is 7 or above, **Then** the safety plan option is shown with the alternatives.

### US-8 Imminent danger (scenario 8)
- **Given** any screen, **When** I tap "I'm in danger", **Then** the Crisis screen opens in one tap, showing my country's emergency number as a large call button first.
- **Given** the danger check, **When** I answer "Yes" or "Not sure", **Then** the regulation flow is exited and the Crisis sequence runs (emergency number, crisis line, safety plan).
- **Given** danger to others, **Then** the screen says "Put distance between you and the other person if you can do so safely" and shows the emergency number **[CR]**.
- **Given** the Crisis screen, **Then** the app never states or implies that it is monitoring me or sending help.
- **Given** the user's country is unknown, **Then** 112 and findahelpline.com are shown.

### US-9 ADHD + BPD (scenario 9)
- **Given** profile "Both", **When** I run Emergency Mode, **Then** steps are short (about 10 words) with validating wording, trauma-sensitive defaults are on, and the safety plan is offered after one unresolved Refocus loop **[CR]**.
- **Given** I switch profile, **Then** changes apply immediately and nothing is shown that labels me.

### US-10 No diagnosis (scenario 10)
- **Given** onboarding, **When** I choose "None or prefer not to say" or skip, **Then** all features work with both adaptation sets and no screen asks for or implies a diagnosis.
- **Given** I choose a profile, **Then** copy states "This isn't a diagnosis" and stores only the choice locally.

### Supporting stories
- **US-11 Consent and deletion.** Given onboarding, when I decline storage, then the app works without saving anything; given Settings, when I tap Delete all data and confirm, then all stores are erased, a confirmation shows, and the app returns to onboarding.
- **US-12 Favourites.** Given I favourited REF-03 and my intensity is 8, when I switch technique, then it is offered first if appropriate for intensity (not promoted if cold exposure or exercise).
- **US-13 Journal.** Given I finished Emergency Mode, when "Save a note?" appears, then "Not now" is the default focus and a note is never required.
- **US-14 Statistics.** Given fewer than 3 uses of a tool, then it does not appear in "Most effective"; given any stats screen, then no judgemental colours or interpretive phrases appear.
- **US-15 Reduce Motion.** Given Reduce Motion on, when breathing starts, then a static ring and text cue replace animation, and haptics (if on) carry the rhythm.

---

## 8. Exercise catalogue

### 8.1 Legend
- **Stage:** INT Interrupt, REG Regulate, REF Refocus, UND Understand, CHO Choose.
- **Duration:** Q = Quick (30-60 s), S = Standard (2-3 min), D = Deep (5-10 min); times are typical.
- **Evidence grade** (Evidence Report scale): **S** strong, **M** moderate, **P** preliminary, **C** clinical recommendation (practice consensus, no direct trials), **T** theoretical. In the app, the "?" explainer adds: "Mostly studied in people without ADHD or BPD" wherever the report flags healthy samples (all M/P techniques except safety plan). No technique here has been tested as a stand-alone in-the-moment tool in ADHD or BPD.
- **Suitability** for ADHD / BPD: **++** very good, **+** good, **~** use with care, **-** avoid. Used for ranking and filter labels ("ADHD-friendly", "BPD-friendly" show when **+** or better).
- **Intensity band:** H = 7-10, M = 4-6, L = 0-3.

### 8.2 Catalogue table

| ID | Name | Stage | Dur. | Intensity | Evidence | Warnings | ADHD / BPD |
|---|---|---|---|---|---|---|---|
| INT-01 | Pause and check | INT | 10-20 s | All | C | Danger "Yes/Not sure" exits to Crisis | ++ / ++ |
| REG-01 | Slow out-breath | REG | Q 30-50 s; S 90 s; D 5 min | H, M | M (stress, healthy samples); P (anger) | Stop if dizzy, tingling or chest pain. Breath-focus may be uncomfortable with panic or trauma. Not a treatment. Dose in tested studies is 5 min or longer **[CR]** | ++ / + |
| REG-02 | Easy breathing | REG | Q-S 30-90 s | H, M | T | None specific; no counting | + / ++ |
| REG-03 | Tense and release | REG | Q 40 s; S 2 min | H, M | M (second-hand, press summary) | Skip any painful or injured area; never tense hard; stop if cramping **[CR]** | ++ / + |
| REG-04 | Let go of tension | REG | S 2 min | H, M, L | T | Release-only variant; no tensing | + / ++ |
| REG-05 | Pulse counting | REG | Q-S 30-90 s | H, M | P (haptic pacing, healthy students) | Needs haptics; sensitivity varies; intensity adjustable | ++ / + |
| REG-06 | Cold on cheeks | REG | S 1-2 min | H, M | P (not tested for anger) | **Gated.** Skip with heart rhythm disorders, heart/lung disease, blood-pressure problems, seizures, pregnancy. No submersion, no breath-holding, no ice straight on skin. **[CR]** | ~ / ~ |
| REG-07 | Sigh breathing | REG | D 2-5 min | M, L | P (cyclic sighing, healthy students) | Opt-in only; same breathing cautions as REG-01 **[CR]** | + / ~ |
| REG-08 | Slow stretch | REG | S 2 min | M, L | P (second-hand, press summary: slow yoga reduced anger) | Move gently; skip painful areas; no intense exercise | + / + |
| REF-01 | Count back by threes | REF | Q-S 30-90 s | H, M | M (distraction d+ 0.27, healthy) | Short bridge, not avoidance | + / + |
| REF-02 | Sort it | REF | Q-S 30-90 s | H, M | M (distraction, healthy) | Temporary bridge | ++ / + |
| REF-03 | Colour hunt | REF | Q-S 30-60 s | H, M | M (distraction, healthy) | Look only at safe, nearby things | ++ / + |
| REF-04 | 5-4-3-2-1 look around | REF | S 2 min | H, M | C | Body-focused sense items (touch) are optional; skip if unwelcome | + / ++ |
| REF-05 | 3-2-1 look around | REF | Q 45 s | H, M | C | Same as REF-04 | ++ / + |
| REF-06 | One-minute anchor | REF | Q-S 60 s | M, L | P (brief mindfulness d = -0.28, mostly lab) | Eyes open, external object only; stop if feelings grow; no inward focus | + / + |
| UND-01 | Name the feeling | UND | Q-S 15-30 s | M, L (H optional) | M (affect labelling, lab) | Single tap; none required | ++ / ++ |
| UND-02 | Another way to see it | UND | S 1-2 min | L only | M (reappraisal/distancing, healthy) | Unlocks at rating 3 or below; skippable; never blames | + / + |
| UND-03 | Two-line note | UND | D 2 min | L only | P (expressive writing r = .075) | Only after regulation; skip if it feels like going round in circles | ~ / ~ |
| CHO-01 | My if-then plan | CHO | Q 15-30 s | All | M (d+ 0.91, mixed samples) | Written when calm; don't write plans aimed at pressuring anyone | ++ / + |
| CHO-02 | Take a break | CHO | Q-S 30-60 s | All | C (time-out arousal-decreasing in anger review) | A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away. **[CR]** and domestic-violence review | + / + |
| CHO-03 | Pause before replying | CHO | Q-S 30-60 s | All | T | The app doesn't read your messages; you set the timer | ++ / ++ |
| CHO-04 | Reach out to someone | CHO | Q 30 s | All | C (safety-plan element) | You send any message yourself; if in danger use Crisis | + / ++ |
| CHO-05 | STOP | CHO | Q 30-45 s | H, M | C | None | ++ / + |
| CHO-06 | Two-sided pros and cons | CHO | S 2 min | L only | C | Unlocks at 3 or below; skippable | ~ / + |
| CHO-07 | Opposite action | CHO | S 2 min | L only | C; P (DBT Coach uncontrolled, n = 22) | Only if it is safe and kind to you; never to reconcile with someone who hurts you | ~ / + |
| CHO-08 | Soothe with the senses | CHO | S 1-2 min | M, L | C | Skip any sense that feels unwelcome | + / ++ |
| CHO-09 | I'm OK for now | CHO | Q 10 s | M, L | T | If it isn't true, choose another option | ++ / ++ |
| SAF-01 | My safety plan | Safety | D 5-10 min (setup) | All | M (about 45% less suicidal behaviour in veterans in ED, non-randomised, with clinician follow-up) | Not a substitute for emergency help; setup is optional and can be paused | + / ++ |

Excluded by design (not in library): venting/punching, intense exercise for anger, box breathing with holds, body scan, long meditation, expressive writing at peak intensity.

### 8.3 Exercise records and ready-to-paste instruction text
Each numbered line is one screen. "(cue)" marks a haptic or visual cue. Sentences are short and validating. Purpose lines are one sentence. All text subject to **[CR]** review.

**INT-01 Pause and check**
Purpose: Take a breath of space and make sure you're safe.
1. Pause. You opened this. That's a first step.
2. Are you or anyone else in danger right now? [Yes] [No] [Not sure]
3. How strong is this right now? 0 is calm. 10 is the most.
4. What is closest? [Anger] [Fear] [Hurt] [Shame] [Numb] [Other] [Skip]
5. How long do you want? [Quick] [Standard] [Deep]
(Yes or Not sure goes to Crisis. Step 4 and 5 are optional.)

**REG-01 Slow out-breath**
Purpose: Slow your body down with a longer breath out.
1. Let's slow things down. Sit or stand comfortably.
2. Breathe in through your nose. Follow the circle. (cue: soft tick, circle grows, about 4 s)
3. Now breathe out slowly. Make it longer. (cue: long soft pulse, circle shrinks, about 6 s)
4. Keep going. The circle sets the pace.
5. You're doing fine. Your own pace is okay.
6. Dizzy or tingly? Breathe normally. Or switch.
7. Well done. Let's check how you feel.
(Quick: 3-5 cycles. Standard: about 9. Deep: about 30. Presets 3/5, 4/6, 5/7 s. Buttons on every screen: "Breathe normally", "Try something else".)

**REG-02 Easy breathing**
Purpose: Let your breath be natural while something steady moves.
1. Breathe the way your body wants.
2. No counting. Just watch the circle move.
3. If you like, let your breath out a little slower.
4. You're okay to stop any time.
5. Nice. Let's check in.

**REG-03 Tense and release**
Purpose: Let go of tension you're carrying in your body.
1. Let's use your body. Skip any part that hurts.
2. Make two fists. Squeeze gently for 5 seconds. (cue: 5 ticks)
3. Now let go. Feel your hands soften. (cue: long pulse)
4. Lift your shoulders toward your ears. Hold gently.
5. Drop them. Notice the difference.
6. Press your feet into the floor. Hold. Then release.
7. Well done. How do you feel now?
(Quick: 2 cycles. Standard: 3-4 cycles; tension about 5 s, release about 10 s. Never "as hard as you can".)

**REG-04 Let go of tension**
Purpose: Soften your body without tensing anything.
1. We'll only let go. Nothing to tense.
2. Let your jaw loosen.
3. Let your shoulders drop.
4. Let your hands open.
5. Let your feet rest on the floor.
6. Good. Let's check in.

**REG-05 Pulse counting**
Purpose: Give your attention a steady beat instead of the breath.
1. Hold your phone. Feel the pulses. (cue: slow pulses, about 1 per second)
2. Count each pulse in your head.
3. At 10, start again at 1.
4. Lost count? That's okay. Start at 1.
5. Good. Let's check in.
(Haptic intensity from Settings. If haptics are off: visual dot and optional soft tone.)

**REG-06 Cold on cheeks** [CR gate]
Purpose: Use cold on your face to help your body settle.
Gate (shown once, then on request): 1. Cold can affect your heart. 2. Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. 3. Not sure? Skip it or ask your doctor. [I understand, continue] [Skip this]
1. Get a cold pack or a cold, wet cloth. Not ice on skin.
2. Hold it on your cheeks and under your eyes.
3. Keep breathing normally. Don't hold your breath.
4. Hold for about 30 seconds. Stop if you feel unwell.
5. Remove it. Notice your heartbeat. Let's check in.

**REG-07 Sigh breathing** (opt-in)
Purpose: A longer sigh out can help you settle.
1. Breathe in through your nose.
2. Take one more small sip of air in.
3. Now sigh out slowly through your mouth.
4. Again at your own pace.
5. Dizzy or tingly? Breathe normally and stop.
6. Well done. Let's check in.

**REG-08 Slow stretch**
Purpose: Move gently to ease tension, not to burn energy.
1. Stand or sit. Move slowly.
2. Reach both arms up. Slow breath in.
3. Lower them slowly. Let your shoulders drop.
4. Tilt your head gently to one side. Then the other.
5. Slow down any move that feels sharp. Skip it if it hurts.
6. Good. Let's check in.

**REF-01 Count back by threes**
Purpose: Give your mind a small job to get through the peak.
1. Let's give your mind a job.
2. Count back from 30 by threes. 30, 27, 24...
3. Say it out loud or in your head.
4. Lost your place? Start again at 30. That's fine.
5. Good. This is a bridge, not a fix. Check in.

**REF-02 Sort it**
Purpose: Use a quick game to hold your attention.
1. Pick a category. [Animals] [Foods] [Cities]
2. Name as many as you can. Tap for each one.
3. Aim for 10. There are no wrong answers.
4. Out of ideas? Pick a new category.
5. Nice. Let's check in.
(The app shows one prompt at a time; the user may say words aloud.)

**REF-03 Colour hunt**
Purpose: Look around and find colours to anchor your attention outside.
1. Look around you. Stay where you are.
2. Find something blue. Touch it or point to it.
3. Now find something red.
4. Now something round.
5. Keep going with a colour you choose.
6. Good. Let's check in.

**REF-04 5-4-3-2-1 look around**
Purpose: Use your senses to come back to the room.
1. Look around. Name 5 things you can see. Tap for each one.
2. Name 4 things you can touch. Skip if touch isn't okay.
3. Name 3 things you can hear.
4. Name 2 things you can smell. Or 2 you like.
5. Name 1 thing you can taste. Or 1 thing you like.
6. You're here. Let's check in.
(One item per tap; auto-advance after the last count; skip button every screen. Body-focused alternatives are optional.)

**REF-05 3-2-1 look around**
Purpose: A shorter version for when words are hard.
1. Name 3 things you can see.
2. Name 2 things you can hear.
3. Name 1 thing you can feel touching you.
4. You're here. Let's check in.

**REF-06 One-minute anchor**
Purpose: Rest your attention on one outside thing.
1. Pick one object near you. Look at it.
2. Notice its shape. Notice its colour.
3. Notice its edges and where light falls.
4. Mind wandering? That's normal. Come back to the object.
5. Eyes open. You can stop any time.
6. Good. Let's check in.

**UND-01 Name the feeling**
Purpose: Finding a word can take some of the heat out.
1. Which word fits best right now? [Angry] [Hurt] [Ashamed] [Scared] [Overwhelmed] [Numb] [Sad] [Frustrated] [Not sure]
2. Got it. [Word] is allowed here.
3. Feelings like this are hard to carry. You're getting through it.
(User-defined words can be added in Settings.)

**UND-02 Another way to see it** (rating 3 or below)
Purpose: Look at the situation from a little distance.
1. Pick the line that feels most true. Or skip.
2. Options (one tap): "This feels big because it matters to me." / "This feeling will change, even if it doesn't feel that way." / "Someone else might see this differently." / "Two things can be true at once."
3. Imagine a friend in this spot. What would you say to them?
4. [A kind sentence chosen from list] / [Skip]
5. Thanks. Let's choose your next step.

**UND-03 Two-line note** (rating 3 or below; Deep)
Purpose: Capture what happened and what you need.
1. In one line: what happened? Skip if you like.
2. In one line: what do you need next?
3. Saved on this device only. Done.

**CHO-01 My if-then plan**
Purpose: Use a plan you wrote while calm.
1. Here is your plan. "If [cue], then I [action]."
2. [Do my plan] [Pick another]
3. (No plan yet, rating 3 or below) Want to write one now? [Yes] [Later]
4. (No plan yet, rating above 3) Not now. You can write one when you're calmer.
(Plan editor: "If ___, then I ___". Templates are neutral: "If I feel heat in my face, then I breathe out slowly 5 times." "If I want to send a message while upset, then I wait 20 minutes.")

**CHO-02 Take a break**
Purpose: Step away to calm down and come back when ready.
1. It's okay to pause. You can say this. "I need a break. I'll be back in 20 minutes."
2. Pick a time. [10 min] [20 min] [1 hour] [Later today]
3. Go somewhere safe. Do something calming.
4. A break is to calm down. Not to punish or ignore anyone.
5. If someone makes you feel unsafe, you don't have to return. Support options. [Open support]
6. Set a reminder? [Yes] [No]
(Reminder is local, text-free. Never pushes reconciliation. [CR] plus domestic-violence review.)

**CHO-03 Pause before replying**
Purpose: Delay a reply until the peak has passed.
1. You don't have to answer right now.
2. Set a timer. [10 min] [20 min] [1 hour]
3. Write your reply in Notes if you like. Don't send yet.
4. When the timer ends, read it again. Then decide.
5. You can also choose not to reply at all.

**CHO-04 Reach out to someone**
Purpose: Connect with someone you trust.
1. Who could you contact? [name] [name] [Add someone]
2. How? [Call] [Text]
3. Text idea: "I'm having a hard time. Can you check in with me?" [Edit] [Use it]
4. Messages will open. You press Send.
5. In danger? Use "I'm in danger" any time.

**CHO-05 STOP**
Purpose: Interrupt the urge before you act.
1. S: Stop. Don't move. Don't react yet.
2. T: Take a step back. Breathe once.
3. O: Observe. What is happening in me? What is around me?
4. P: Proceed with care. What is one small, safe next step?
5. Choose your step. [My plan] [Break] [Reach out] [OK for now]

**CHO-06 Two-sided pros and cons** (rating 3 or below)
Purpose: Compare acting now with waiting, in two items each.
1. Acting now: one good thing.
2. Acting now: one cost.
3. Waiting: one good thing.
4. Waiting: one cost.
5. Which feels better in a week? [Act now] [Wait] [Not sure]
(Each field is optional, chips or short text.)

**CHO-07 Opposite action** (rating 3 or below)
Purpose: Try the opposite of the urge when it's safe.
1. What does the urge want you to do? [Shout] [Leave] [Hide] [Send a message] [Something else]
2. Is the opposite safe and kind to you? [Yes] [Not sure] [No]
3. Try a small piece for a few minutes. Examples: speak slowly and quietly; take a walk; talk to someone you trust.
4. You can stop any time. You're in charge.
(If "No" or "Not sure", offers CHO-02 or CHO-04. Never suggests contacting someone who hurts you.)

**CHO-08 Soothe with the senses**
Purpose: Comfort yourself through your senses.
1. Pick one. [See] [Hear] [Smell] [Taste] [Touch]
2. Choose something comforting. (From your list or ideas.)
3. Stay with it for a minute. Let it be enough.
4. Skip any sense that feels unwelcome. That's fine.

**CHO-09 I'm OK for now**
Purpose: Close the session when you feel steady enough.
1. You made it through this. That took effort.
2. Anything you'd like to do next? [Save a note] [Back to Home]
3. The danger control and support are always one tap away.

**SAF-01 My safety plan** (set up when calm)
Purpose: Write down steps for hard moments, in your own words.
1. This is your plan. It stays on your device.
2. What are your warning signs? (Thoughts, feelings, situations.)
3. What can you do on your own to cope?
4. Where can you go, or who can distract you?
5. Who can you ask for help? (Names and numbers.)
6. Who are the professionals or services you can call? (Numbers.)
7. How could you make your space safer?
8. Saved. You can change it any time.
(Each step is skippable; saved incrementally.)

### 8.4 Adaptive ranking defaults (before 5 uses)
- High intensity: REG-01 or REG-05 first (anger or ADHD profile); REG-02/REG-04 first if "breathe normally" or sensory-overload mode; REF-03/REF-02 first for ADHD; REF-04/REF-05 first for BPD.
- Medium: REF-05, UND-01, CHO-05.
- Low: UND-01, UND-02, CHO-01, CHO-06, CHO-07.
- Never auto-promoted: REG-06; no intense-exercise item exists.
- Favourites are boosted within band; "Made it worse" lowers rank by decreasing the score immediately (FR-46).

---

## 9. Safety content and release gates

### 9.1 Crisis config schema
`country`, `emergencyNumber`, `emergencyStatus`, `crisisLines[] {name, number, type: call|text|chat, hours, source, status, lastVerified}`, `notes`. Statuses: VERIFIED (official page), DIRECTORY (findahelpline.com only), UNVERIFIED, PAUSED. App ships only VERIFIED entries; DIRECTORY entries ship only after official confirmation. Evidence Report status at time of writing: 13 countries have an official source for at least one number; Russia, Poland, Belarus, Kazakhstan and Japan are directory-only; Italy was not researched; Ukraine 7333 is paused. Every UNVERIFIED cell in the report's table must be resolved before release.

### 9.2 Release gates
1. Crisis numbers for each shipped country have official source and verification date within 90 days; Italy and Kazakhstan blocked until a dedicated line is found; Ukraine falls back to findahelpline.com.
2. **[CR]** sign-off: wording of Interrupt, danger check, Crisis screen, break script, health gate; thresholds 7 / 4-6 / 3; Refocus loop limits; Quick 30-60 s dose; cold exposure gate; copy lint.
3. Domestic-violence/coercion review for CHO-02, CHO-03, CHO-07.
4. Legal review of store copy and privacy policy; Apple submitted by a legal entity.
5. Accessibility audit (VoiceOver, AX5, Reduce Motion) and 10-scenario test pass.
6. Engineering verification of SwiftData encryption, Keychain attributes and crypto-erase.
7. Clinician-supervised pilot plan with harm monitoring.

### 9.3 Open [CR] register
Intensity cut-offs; Quick duration; cold exposure gate and inclusion; sigh breathing inclusion; crisis wording; earlier safety plan surfacing for Both/None; repeated-danger suggestion rule; time-out script and abuse caveat; safety-plan protection class; app-lock scope; min uses (5) before personalisation; minors policy; PMR tension duration; reappraisal prompt content.

---

## 10. Success measures (on-device only, shown to the user, never transmitted)
- Median before/after intensity change per technique (user-visible).
- Share of Emergency Mode sessions completed vs. exited (internal QA only in debug builds).
- Pilot-only external measures (clinician-supervised, consented, separate build): DERS or similar, safety events. Not part of MVP shipping product.

## 11. Out of scope for this document
Visual design and flows: see `04-UX-spec.md`. Technical architecture, data model and App Intents: separate engineering spec.
