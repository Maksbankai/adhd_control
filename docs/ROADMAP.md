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
- Exercise library of 23 exercises with filters, search, detail view and a stand-alone player.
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

## Next

1. Home Screen / Lock Screen widget that opens `steady://emergency`.
2. App Intents / Shortcuts action and Action Button support ("Start calming down").
3. Home Screen quick action (long press on the icon).
4. Resume an interrupted session (FR-24).
5. String Catalog (`Localizable.xcstrings`) and the first localisations (UK, RU, PL).
6. SwiftData `VersionedSchema` and `SchemaMigrationPlan` before the first public schema change.
7. Automated accessibility audit UI test (`performAccessibilityAudit`) and a manual VoiceOver / Dynamic Type pass.
8. App-level encryption for journal text, with crypto-erase on "Delete all data".
9. Optional gentle reminders: practise once a week, review the safety plan.
10. Export (PDF/plain text) of the safety plan and journal for a therapist.
11. Ship a fixed copy of the crisis directory with each release, and add a CI warning when `verifiedOn` is more than 180 days old.
12. Usability testing with people with ADHD/BPD, then tune the recommendation priors.
