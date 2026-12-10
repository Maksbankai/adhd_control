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
| 7. Validation report | Not started | — |

## The code has never been built

There is no Mac in the cloud container. The only check was a syntax parse (45 Swift files, 0 parse errors). The first real compile happens on GitHub Actions (`.github/workflows/ios.yml`, runner `macos-26`, Xcode 26.6 with fallback to newest).

Next step: open the Actions tab, read the first run's errors, and fix until both jobs are green. Fix only failing tests on re-runs.

Most likely first-compile problems:
1. SwiftData `ModelConfiguration(url:cloudKitDatabase:)` / `ModelContainer` initialiser signatures.
2. Swift Testing: `@MainActor` suites, parameterised `arguments:`, `#expect` on optionals.
3. XCUIElement main-actor isolation in Xcode 26 UI tests.
4. `.accessibilityValue` on `Text` being read as `XCUIElement.value` in UI tests.
5. UI-test scrolling in long Forms/ScrollViews; timing on a slow simulator.
6. XcodeGen placing `PrivacyInfo.xcprivacy` in resources; simulator signing with no team.
7. Swift Charts y-axis domain type.

## Research update (2026-12-10, branch `feat/research-update`)

`docs/research-addendum-2026-12-10.md` corrects the report from seven full-text papers; `docs/01-research-report.md` carries the corrections. The app changes that were safe to make now are listed in ROADMAP.md ("Done (research update)"); the ones left for a decision or clinical review are listed under "Not done from the addendum".

Behaviour changes to know about:
- Engine priors are equal for every calming technique (`ExerciseCatalog.calmingPrior`). With no history the default Regulate pick is still "Slow out-breath", but only through the catalogue-order tie-break, not an evidence preference. Length no longer breaks ties and Quick no longer boosts short items.
- New stage `keepGoingOffer` (after a Quick regulate when the re-rating is 4+, `FlowConfig.keepGoingThreshold` [CR]). "Keep going" switches the session to the Deep variant (about 5 min of Regulate) and continues the normal sequence.
- New events `setProvoked`, `getDistance`, `setUrgeOutcome`, `keepGoing`. `EmergencySession` gained `provoked`, `urgeOutcomeRaw`, `extendedFromQuick` (optional/defaulted, so SwiftData's automatic lightweight migration covers them; still no `VersionedSchema`).
- "Get some distance" records the choice `timeOut` and a stage completion `steppedAway`, then goes to feedback.
- New library-only exercise `playLater` (stage `later`), never eligible in a route.
- New [CR] items: keep-going threshold and wording, provoked question wording, "Get some distance" copy and its abuse-context caveat, expectation line, play-later item.

## Simplified vs the architecture doc (see ROADMAP.md)
- Swift 5 language mode; view models `@MainActor`.
- Plain Schema, no migration plan.
- "Delete all data" deletes records, does not remove store files.
- Not built: App Intents/widget/quick action, string catalog (RU/PL), accessibility audit test, session resume (FR-24), FR-13 auto-Quick at intensity ≥7, 180-day crisis-data age test.

## Open items needing a human
- **Clinical review [CR]:** intensity cut-offs 7 / 4–6 / ≤3, crisis wording, cold-exposure gate, break/time-out script in abuse contexts, Quick-dose length, minors policy (currently 18+).
- **Crisis numbers:** every unverified line needs an official source; Italy and Kazakhstan lack a dedicated line; Ukraine 7333 was paused on 2026-12-09; RU/PL/KZ/BY/JP are directory-only (findahelpline.com).
- **Papers to retrieve** (PubMed/Europe PMC blocked from the container): Kjærvik & Bushman 2024 Supplemental Materials (the main article was read on 2026-12-10; per-activity breathing/PMR/time-out estimates may be in the supplement); original Linehan 2015; NICE NG87 recs 1.5–1.8; APA 2024 BPD guideline full text; Ebner-Priemer/Trull EMA; PMC12437113, PMC11862682, PMC12409768 (PMC12440486 and doi 10.3389/fpsyt.2025.1640341 were read on 2026-12-10); Heide & Borkovec 1983; Rizvi 2011 DBT Coach; Treleaven 2018. PDFs are fine: extract with `pdftotext` and read only the needed sections.
- **Product decisions:** exclude store from backups (currently yes); show plans while app is locked; raise min iOS to 17.4 if SwiftData bugs appear; final app name and bundle id (`Steady`, `com.maksbankai.steady` are placeholders).
- iOS 17 has no simulator on the runners: check on a real device. File protection is only enforced on a locked real device.
