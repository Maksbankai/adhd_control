# Roadmap

## Done (v0.1)

- XcodeGen project with three targets: app, unit tests (Swift Testing), UI tests (XCTest). GitHub Actions CI builds and tests on a simulator and uploads a simulator `.app` build.
- Home has one dominant "I need to calm down" button and an "I'm in danger" button on every screen.
- Emergency flow is a pure state machine:
  - danger check → intensity → STOP → Regulate → Refocus → Understand → Choose → feedback;
  - Back, pause, exit with confirmation;
  - an intensity recheck after Regulate;
  - an alternative is offered at once on "made it worse";
  - breathing can be turned off, with a dizziness exit.
- Recommendation engine: rule-based, integer scores, uses profile and history. Exercises the user rated "worse" are never auto-picked again.
- Exercise library (26 exercises after the 2026-12-10 research update) with filters, search, detail view and a stand-alone player.
- Toolkit (favourites, if-then plans, break script, calm messages), Journal, Triggers, Stats (Swift Charts).
- Safety:
  - safety plan and trusted contacts;
  - crisis lines for 19 countries, each with a verification status;
  - unverified or paused lines are hidden;
  - fallback to 112 and findahelpline.com.
- Settings: profile, breathing, sensory mode, haptics, voice, country, history storage, app lock, delete all data.
- Onboarding with a consent step and an optional profile choice that is not a diagnosis.
- Privacy:
  - no network code;
  - complete file protection, excluded from backup;
  - privacy cover in the app switcher;
  - PrivacyInfo.xcprivacy.

## Done (research update, 2026-12-10)

Applied from `docs/research-addendum-2026-12-10.md` (section 4). Items marked [CR] still need clinical review.

- Engine: equal starting priors for all calming techniques (B1); no "shorter is better" tie-break or Quick bonus (no dose-response evidence). Ratings and the user's own history still personalise the order.
- Jogging, venting and any arousal-raising activity are never eligible in a route. Play-style movement is a library-only "Later, when calm" item, never auto-picked (A1, A2) [CR].
- Muscle relaxation items renamed to plain "Relaxation: ..." names (A3); every auto-pickable Regulate item guides attention (count, pacer, "notice ...") (A4).
- Quick is framed as "a first step": after a Quick regulate with a re-rating of 4 or more, the app offers "Keep going (about 5 min)", which continues into a longer regulate (Deep variant) and then the full sequence (C2) [CR].
- Optional "Did someone provoke this, or is it about a person?" on the first rating, stored on the session. When provoked and intensity is 7+, Interrupt and Regulate show "Get some distance" next to breathing (B2, B4) [CR].
- Optional behavioural outcome on feedback ("Did you avoid doing the thing you felt the urge to do?" yes / partly / no / skip), stored on the session and shown in Stats (B3).
- Expectation line on Regulate: calming can feel weaker in the heat of the moment, and that is normal (D1) [CR copy].
- Plain language instead of DBT names (STOP, opposite action) in user-facing copy; internal ids unchanged (D2). Disclaimer now says "a practice aid to use alongside care, not treatment" (D3). No mindfulness benefit claims (D5).
- "I'm in danger" added to the Done screen and the exit confirmation; Deep-mode prompts ask for "a few words", never detailed recall (D3, D6) [CR].
- Evidence notes in the catalogue match the corrected report (relaxation category, no separate breathing/time-out estimate, opposite action preliminary).

## Done (Polish localization, 2026-12-10)

- All user-facing text is in `Steady/Resources/Localizable.xcstrings` (708 keys, source language `en`, every key has `en` and `pl`): views, the exercise catalogue (names, purposes, steps, warnings, evidence notes), crisis screen, onboarding, settings, stats, alerts, accessibility labels/hints and voice-guidance lines.
- **Polish is the default language whatever the device language is.** English is a choice in Settings ("Język / Language"), stored in UserDefaults (`appLanguage`) and applied at once without a relaunch.
- One lookup helper, `L10n` (`Steady/Core/Localization/L10n.swift`), resolves every string from the chosen language's `.lproj` bundle (compiled from the catalog), then English, then the key. Views use `Text(L10n.tr(...))` rather than `LocalizedStringKey`, so the in-app choice always wins; `LanguageStore` is `@Observable`, so views re-render on a switch. The root view also sets `.environment(\.locale, ...)` for dates and numbers.
- Polish plural forms (one / few / many) through `L10n.plural`; country names in the app language.
- Voice guidance speaks with a `pl-PL` or `en-US` voice to match the app language, falling back to any voice of that language, then the system default.
- Crisis data keeps names and numbers as data; Polish labels and descriptions added as `labelPl`, `namePl`, `notePl` in `crisis_resources.json`. No numbers were added.
- `project.yml`: development language `pl`, `CFBundleDevelopmentRegion` `pl`, `CFBundleLocalizations` [pl, en]; `InfoPlist.strings` for both languages (Face ID prompt).
- Tests: catalogue completeness in both languages (compiled bundles and the `.xcstrings` JSON), placeholder parity, default `pl`, switching to `en`, plural rules, catalogue/source sync, banned judgemental words in Polish, Polish crisis labels. UI tests pin English with `-appLanguage en`; two new UI tests cover the Polish default (Home + danger check + crisis screen) and switching to English in Settings.
- Safety-critical Polish strings are listed for a Polish-speaking clinician in `docs/l10n-review-pl.md` [CR].

## Not done from the addendum (needs a decision or clinical review first)

- B4 second half: do not repeat the same technique after two failed re-ratings.
- B5 "used a skill outside the app?" secondary outcome; B6 frequency-based nudge to review with a clinician.
- C3 "keep going" control inside the Standard variant (Regulate up to about 5 min).
- A5 calm-state "Practice" module for longer mindfulness/meditation.
- D4 onboarding line that structured psychotherapy is the recommended BPD treatment (names a diagnosis; needs [CR] wording).
- D7 refresher prompts for plans and skills (overlaps with Next item 9).
- Local analysis of outcomes by provoked vs not (data is stored; no analysis view yet).

## Next

1. Home Screen / Lock Screen widget that opens `steady://emergency`.
2. App Intents / Shortcuts action and Action Button support ("Start calming down").
3. Home Screen quick action (long press on the icon).
4. Resume an interrupted session (FR-24).
5. More localisations (UK, RU) in the existing String Catalog; clinical review of the Polish copy (`docs/l10n-review-pl.md`).
6. SwiftData `VersionedSchema` and `SchemaMigrationPlan` before the first public schema change.
7. Automated accessibility audit UI test (`performAccessibilityAudit`) and a manual VoiceOver / Dynamic Type pass.
8. App-level encryption for journal text, with crypto-erase on "Delete all data".
9. Optional gentle reminders: practise once a week, review the safety plan.
10. Export (PDF/plain text) of the safety plan and journal for a therapist.
11. Ship a fixed copy of the crisis directory with each release, and add a CI warning when `verifiedOn` is more than 180 days old.
12. Usability testing with people with ADHD/BPD, then tune the recommendation priors.

Validation: see `docs/07-validation-report.md` (CI run 48486352259: 76 unit + 18 UI tests green; not evidence of clinical efficacy).
