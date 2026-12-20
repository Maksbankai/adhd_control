# Handoff — Steady (ADHD/BPD emotional regulation iOS app)

Paused on 2026-12-09 at the owner's request.

## Where things are

| Deliverable | Status | Location |
|---|---|---|
| 1. Research report + 2. Emergency Mode protocol | Done | `docs/01-research-report.md` (also `/mnt/project-files/research/reports/`) |
| 3. PRD (with exercise catalogue text) | Done | `docs/03-PRD.md` |
| 4. UX/UI spec | Done | `docs/04-UX-spec.md` |
| 5. Technical architecture | Done | `docs/05-technical-architecture.md` |
| 6. iOS app (SwiftUI, XcodeGen, tests, CI) | Written, **never compiled** | this repo |
| 7. Validation report | Done | `docs/07-validation-report.md` |

## Build status

CI (`.github/workflows/ios.yml`, runner `macos-26`, Xcode 26.6) is the only compiler; there is no Mac in the cloud container. `fix/ui-test05` was green (run 48479789084). `feat/research-update` was green on its first run (run 48483701481): 76 unit tests (82 with parameterised cases) and 18 UI tests passed, none skipped. `feat/polish-l10n` was green on its first run (run 48538086942): 90 unit tests (96 with parameterised cases) and 20 UI tests passed, none skipped, no retries.

When CI fails, read the job log through the REST API (`gh api repos/Maksbankai/adhd_control/actions/jobs/<id>/logs`) and fix only the failing tests. UI-test tips: use accessibility identifiers; put `.accessibilityElement(children: .contain)` before a container's `.accessibilityIdentifier`, or SwiftUI copies the identifier onto every child.

## Research update (2026-12-10, branch `feat/research-update`)

`docs/research-addendum-2026-12-10.md` corrects the report from seven full-text papers; `docs/01-research-report.md` carries the corrections. The app changes that were safe to make now are listed in ROADMAP.md ("Done (research update)"); the ones left for a decision or clinical review are listed under "Not done from the addendum".

Behaviour changes to know about:
- Engine priors are equal for every calming technique (`ExerciseCatalog.calmingPrior`). With no history the default Regulate pick is still "Slow out-breath", but only through the catalogue-order tie-break, not an evidence preference. Length no longer breaks ties and Quick no longer boosts short items.
- New stage `keepGoingOffer` (after a Quick regulate when the re-rating is 4+, `FlowConfig.keepGoingThreshold` [CR]). "Keep going" switches the session to the Deep variant (about 5 min of Regulate) and continues the normal sequence.
- New events `setProvoked`, `getDistance`, `setUrgeOutcome`, `keepGoing`. `EmergencySession` gained `provoked`, `urgeOutcomeRaw`, `extendedFromQuick` (optional/defaulted, so SwiftData's automatic lightweight migration covers them; still no `VersionedSchema`).
- "Get some distance" records the choice `timeOut` and a stage completion `steppedAway`, then goes to feedback.
- New library-only exercise `playLater` (stage `later`), never eligible in a route.
- New [CR] items: keep-going threshold and wording, provoked question wording, "Get some distance" copy and its abuse-context caveat, expectation line, play-later item.

## Polish localization (2026-12-10, branch `feat/polish-l10n`)

Polish is the default language; English is optional in Settings ("Język / Language"). See ROADMAP.md "Done (Polish localization)".

How it works, for the next person:
- Strings live in `Steady/Resources/Localizable.xcstrings` (semantic keys, e.g. `home.emergency.label`; catalogue copy uses `exercise.<id>.name|purpose|note|warning.N|step.N`). Add a string by adding a key with `en` and `pl` values, then call `L10n.tr("key")` (or `L10n.f` for `%@` placeholders, `L10n.plural` for counts). Do not use `Text("literal")` for user-facing copy: it would not follow the in-app language.
- The English catalogue copy is also kept in `ExerciseCatalog.swift` as the source/fallback; a unit test fails if the two drift apart.
- UI tests launch with `-appLanguage en` by default (`SteadyUITestCase.launch`); `language: nil` launches in Polish. Under `-uiTesting` the stored choice is cleared at launch, so each test starts from the default.
- Understand-stage words use stable keys (`angry`, `notsure`, ...) for identifiers and record the English word, so stored data does not depend on the display language. Journal emotions are stored in English and shown translated.
- "Delete all data" keeps the language choice (a display preference, not personal data).
- Risk: the compiled `.lproj` bundles come from the String Catalog build step; if a future Xcode stops emitting `pl.lproj/Localizable.strings`, `L10n` falls back to English (unit test `bothLanguagesAreCompiledIntoTheApp` catches it).

## Simplified vs the architecture doc (see ROADMAP.md)
- Swift 5 language mode; view models `@MainActor`.
- Plain Schema, no migration plan.
- "Delete all data" deletes records, does not remove store files.
- Not built: App Intents/widget/quick action, RU/UK localisations, accessibility audit test, session resume (FR-24), FR-13 auto-Quick at intensity ≥7, 180-day crisis-data age test.

## Open items needing a human
- **Clinical review [CR]:** Polish copy (`docs/l10n-review-pl.md`, needs a Polish-speaking clinician), intensity cut-offs 7 / 4–6 / ≤3, crisis wording, cold-exposure gate, break/time-out script in abuse contexts, Quick-dose length, minors policy (currently 18+).
- **Crisis numbers (updated 2026-12-10, `dataVersion` 2026-12-10):** verified against official/operator pages: PL (112, 999, 116 123 adults 24/7, 116 111 children and youth 24/7, 800 70 2222 adults 24/7; gov.pl), RU EMERCOM +7 495 989-50-50 and 8-800-2000-122 (children), KZ 111 (women/children/family contact centre, not a general suicide line; plus 112), JP 0120-279-338, 0120-061-338, 0570-064-556, TELL (mhlw.go.jp, telljp.com), IT Telefono Amico 02 2327 2327 and Telefono Azzurro 19696 (added), GB Shout (text SHOUT to 85258, now shown), EU 112 for DE/FR/IT/NL, NL 113 24/7. Still directory-only: BY 133 and Minsk line, RU 112, JP 119, KZ 103. Still unverified and hidden: RU 8-800-220-8000, NL 0800 0113 (not on official pages), FR 15, BR 190/192, DE/IN/BR 112 etc. Ukraine 7333 stays paused (lifelineukraine.com, checked 2026-12-10). Not checked for liveness this round: US/CA/AU/NZ/IE/DE/FR/ES/IN/BR URLs. Per-line source URLs are not in the schema; sources are per country.
- **Papers to retrieve** (PubMed/Europe PMC blocked from the container): Kjærvik & Bushman 2024 Supplemental Materials (the main article was read on 2026-12-10; per-activity breathing/PMR/time-out estimates may be in the supplement); original Linehan 2015; NICE NG87 recs 1.5–1.8; APA 2024 BPD guideline full text; Ebner-Priemer/Trull EMA; PMC12437113, PMC11862682, PMC12409768 (PMC12440486 and doi 10.3389/fpsyt.2025.1640341 were read on 2026-12-10); Heide & Borkovec 1983; Rizvi 2011 DBT Coach; Treleaven 2018. PDFs are fine: extract with `pdftotext` and read only the needed sections.
- **Product decisions:** exclude store from backups (currently yes); show plans while app is locked; raise min iOS to 17.4 if SwiftData bugs appear; final app name and bundle id (`Steady`, `com.maksbankai.steady` are placeholders).
- Minimum is iOS 26 since Steady 3 (S3-1). Run Scripts/fetch-fonts.sh before XcodeGen; tokens come from Scripts/gen-tokens.py, Solar icons from Scripts/gen-icons.py. File protection is only enforced on a locked real device.
