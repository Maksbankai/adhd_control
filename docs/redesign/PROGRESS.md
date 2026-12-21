# Steady 2.0 redesign — progress

Plan: Steady 2.0 redesign plan (phases 0–10). Work one phase at a time; Maks approves before the next phase starts.

## Current phase

**Phase 7 — Widget architecture: in progress (2026-12-20).** Phase 6 done, CI green.

Latest tested build: [Steady.ipa](https://github.com/Maksbankai/adhd_control/releases/download/latest/Steady.ipa) (rolling `latest` pre-release, replaced by CI after every push whose tests pass).

## Phase log

| Phase | Status | Output | Build | Tests |
|---|---|---|---|---|
| 0 Audit | Done | `docs/redesign/00-repository-audit.md` | No code change (docs only) | n/a |
| 1 Design spec | Done (approved 2026-12-19) | `docs/redesign/01-design-specification.md` | No code change (docs only) | n/a |
| 2 Design system | Done | Tokens, components, gallery, contrast test | ✅ CI run 50541183843 (`c88b74b`): app, simulator .app, device .ipa | ✅ 122 unit (incl. 24 contrast pairs) + 20 UI |
| 3 Navigation | Done | 5 tabs, AppRouter, deep links, danger capsule | ✅ CI run 50544282116 (`6e8a7ca`) | ✅ 127 unit + 22 UI |
| 4 Home | Done | Redesigned Home | ✅ CI run 50546894309 (`2c4a93f`) | ✅ 127 unit + 22 UI |
| 5 App-wide redesign | Done | 7 screen groups on the design system | ✅ CI run 50555578023 (`aa3a1cb`) | ✅ 127 unit + 22 UI |
| 6 Emergency Mode | Done | Stage views, flow chrome, crisis screen; LegacyColors removed | ✅ CI run 50560415480 (`e48b445`) | ✅ 127 unit + 22 UI |
| 7 Widget architecture | In progress | Widget extension, App Group, snapshot | pending | pending |
| 8 Widgets | Not started | | | |
| 9 QA | Not started | | | |
| 10 Final report | Not started | `docs/redesign/10-final-report.md` | | |

## Modified files (Phase 5)

- Changed: `Features/Exercises/*View.swift`, `Features/Toolkit/ToolkitView.swift`, `Features/Journal/JournalViews.swift`, `Features/Stats/StatsView.swift`, `Features/Safety/SafetyView.swift`, `Features/Settings/SettingsView.swift`, `Features/Onboarding/OnboardingView.swift`, `App/SteadyApp.swift` (LockedView, PrivacyCover), `.github/workflows/ios.yml`, `README.md`

## Modified files (Phase 4)

- Changed: `Steady/Features/Home/HomeView.swift` (rewritten), `Localizable.xcstrings` (+8 keys, Emergency title sentence case)

## Modified files (Phase 3)

- New: `Steady/App/Navigation/AppRouter.swift`, `Steady/App/Navigation/MainTabView.swift`, `SteadyTests/DeepLinkTests.swift`, `SteadyUITests/NavigationUITests.swift`
- Changed: `AppEnvironment.swift`, `SteadyApp.swift`, `HomeView.swift`, `OnboardingView.swift`, `SafetyView.swift`, `JournalViews.swift`, `StatsView.swift`, `ExerciseDetailView.swift`, `Localizable.xcstrings` (+11 keys), `UITestHelpers.swift`, `EmergencyScenarioTests.swift`, `LocalizationUITests.swift`

## Modified files (Phase 2)

- New: `Steady/DesignSystem/Tokens/*.swift` (7 files), `Steady/DesignSystem/Components/**` (7 files), `SteadyTests/DesignTokenContrastTests.swift`
- Removed: `Steady/DesignSystem/Tokens.swift`, `Steady/DesignSystem/Components.swift`
- Changed: `Steady/App/SteadyApp.swift`, `Steady/Features/Safety/SafetyView.swift`, `AccentColor.colorset`, `docs/redesign/01-design-specification.md`

## Modified files (Phase 1)

- `docs/redesign/01-design-specification.md` (new)
- `docs/redesign/PROGRESS.md`

## Modified files (Phase 0)

- `docs/redesign/00-repository-audit.md` (new)
- `docs/redesign/PROGRESS.md` (new)

## Known issues carried forward

1. ~~Deep link opens Emergency with personal data over the lock~~ fixed in Phase 3.
2. ~~`SafetyView` crisis presentation~~ fixed in Phase 2.
3. ~~Deep link during onboarding~~ Emergency/Crisis now open at once (Phase 3).
4. No Mac: every build is a CI round; visual checks need CI screenshots.
5. Sideloading support for App Group + widget bundle id not verified.

## Decisions (Maks, 2026-12-19) — binding

- Exactly 5 tabs: Home, Toolkit, Journal, Insights, Settings. Library inside Toolkit. Safety Plan = prominent card on Home.
- Danger action persistently reachable on all primary screens, must not obscure content, full VoiceOver.
- Colours: `#6D9990` accent backgrounds/soft surfaces only (never normal text on light); `#416F68` accent text/icons/active/controls; `#E1ECE7` subtle backgrounds; `#B3261E` danger only. Verify every pair against WCAG AA.
- Install route: iloader + SideStore (free Apple ID).

- Approved by Maks (2026-12-19): Polish tab labels Start / Zestaw / Dziennik / Przegląd / Ustawienia; dark-theme danger fill `#C8372E`.

## Phase 7 notes (in progress)

- New target `SteadyWidgets` (app extension, `com.maksbankai.steady.widgets`), embedded in the app. App Group `group.com.maksbankai.steady` on both (`Steady/Steady.entitlements`, `SteadyWidgets/SteadyWidgets.entitlements`).
- `Shared/` is compiled into both targets: `Colors.swift`, `Spacing.swift`, `WidgetSnapshot.swift` (model, load/save in the App Group, protection `completeUntilFirstUserAuthentication`, fallback PL/EN text).
- The snapshot holds only display strings in the app language plus up to 3 favourite exercise ids, names and icons. Never plans, journal, triggers, intensity or contacts (unit-tested).
- App writes it at launch, on background and after "Delete all data" (`WidgetSnapshotWriter`), only if it changed, then `WidgetCenter.reloadAllTimelines()`. Skipped under UI/unit testing.
- Widgets (first version, also the SideStore App Group test): Quick Calm (small → `steady://emergency`) and My Toolkit (medium: favourites → `steady://exercise/<id>`, `steady://toolkit`). If My Toolkit shows the user's favourites on the phone, the App Group works after SideStore re-signing.
- CI device build: extension and app ad-hoc signed with their entitlements (`codesign -s -`) so SideStore can see the App Group; the step fails if the entitlement is missing.
- Not yet: localized widget gallery names, Lock Screen accessories, configuration intent, Widgets section in Settings (Phase 8).

## Phase 6 notes

- Stage views, flow chrome and crisis screen restyled by Sonnet subagents; identifiers, `accessibilityValue/Label` and `vm.send(...)` calls diffed against the previous commit: identical.
- One primary per screen: `choose.safetyPlanCard`, `choose.plan.N`, `alternative.safetyPlan` now Secondary style (behaviour unchanged).
- Top bar stacks vertically at accessibility sizes; step crossfade (`Motion.gentle`) off under Reduce Motion or sensory mode.
- Emergency call: red fill, ≥ 60 pt, dominant; crisis lines secondary with red icon.
- `LegacyColors.swift` deleted; no old colour names remain.
- Known issue: exit confirmation overlay does not scroll at AX5.

## Phase 5 notes

- Groups: (1) Library, Exercise detail, Player; (2) Toolkit + Plan editor; (3) Journal + Triggers; (4) Insights; (5) Safety, Safety plan, Trusted contacts; (6) Settings; (7) Onboarding, Lock screen, Privacy cover. Written by Sonnet subagents with strict visual-only rules, reviewed, then built together.
- Visual-only: logic, bindings, identifiers unchanged. Lists/Forms keep native behaviour (swipe to delete) on `backgroundPrimary` with surface rows and sentence-case headers.
- Breathing pacer also goes static in sensory mode. Lock screen now scrolls so the danger button stays reachable at AX5.
- Still on legacy colour names: Emergency flow and Crisis views (Phase 6). `LegacyColors.swift` goes after Phase 6.
- CI: new job `publish-latest-ipa` (needs tests + device build, push events only) moves the `latest` tag and uploads `Steady.ipa`; README links to it. Repo stays public (Maks, 2026-12-20).
- Not visually verified.

## Phase 4 notes

- Home order: wordmark + time-of-day greeting → Emergency `HeroCard` → outline "I'm in danger" → safety-plan nudge (when the policy says so) → `SafetyPlanCard` (filled / not filled yet) → "Your toolkit" row (up to 4 favourites or if-then plans, "See all") → "For a calm moment" suggestion (first favourite, else slow-exhale breathing) → Browse exercises.
- No stats, counters or streaks. Navigation bar hidden on the Home root (wordmark replaces it); pushed screens keep theirs.
- Emergency title is now sentence case ("Muszę się uspokoić"); `minimumScaleFactor` removed. Identifiers `home.emergency`, `home.inDanger`, `home.nudge`, `home.safety`, `home.exercises` kept; new `home.toolkit`, `home.quick.*`, `home.suggestion`.
- Not visually verified (no simulator here): check on device or in Phase 9 screenshots, especially AX5 and long Polish.

## Phase 3 notes

- `Steady/App/Navigation/AppRouter.swift`: `AppTab`, `HomeRoute`, `ToolkitRoute`, `ToolkitSegment`, `RootCover`, `DeepLink` (+ lock policy), `AppRouter` (lives in `AppEnvironment.router`).
- `Steady/App/Navigation/MainTabView.swift`: TabView with one NavigationStack per tab, `@SceneStorage` for the selected tab, `ToolkitTabView` (Mine | All exercises), `.persistentDangerAccess()`.
- RootView is the only presenter of Emergency Mode and the crisis screen for Home, Lock, Onboarding and Safety (removed 4 duplicated cover sites).
- Deep links: `steady://emergency|crisis|safety|home|toolkit|journal|insights|settings|exercise/<id>`. Emergency/Crisis open while locked or in onboarding but without personal data (audit finding 1 fixed); the rest wait until unlocked.
- Deviations from the spec: no danger capsule inside sheets (editors) because a root cover cannot open over a sheet, and sheets are one swipe away from a screen that has it; Exercise detail and the exercise session keep their own local crisis cover.
- Known issue: a deep link to Emergency while an exercise session cover is open may not present (root cannot present over a child cover). Revisit in Phase 7 together with widgets.
- UI tests now switch tabs by position (`openTab`), new `NavigationUITests` (danger on all 4 other tabs, Safety card, library in Toolkit), new unit `DeepLinkTests`.

## Phase 2 notes

- Tokens: `Steady/DesignSystem/Tokens/` — Colors (Palette + `Color.steady.*`, light/dark/Increase Contrast), Typography (`TextRole`, `.textRole`), Spacing (+ `HitTarget`), Shapes (`Radius`), Shadows (`.elevation`), Animation (`Motion`, `.calmAnimation`, `\.sensoryMode`).
- `LegacyColors.swift` maps the old names (`bgBase`, `calmPrimary`, …) to the new tokens, so every screen already uses the new palette. Delete it after Phase 6.
- Components: `Steady/DesignSystem/Components/` (Buttons, Cards, Inputs, Navigation incl. `.dangerAccess`, Indicators, Feedback, Gallery with 4 `#Preview`s). Old APIs and accessibility identifiers kept.
- Contrast work added two tokens beyond the plan: `dangerOnSurface` (dark `#FF8A80`, for red text/outline on dark surfaces) and a darker `borderStrong` (`#8C877B` / `#6A7570`) so field outlines reach 3:1.
- `RootView` now injects `\.sensoryMode`; `SafetyView` injects the environment into `CrisisScreen` (audit finding 2).
- Not verified: how the previews look (no Mac; previews are not rendered in CI). Visual check comes with the Phase 9 screenshot tests or on Maks's phone.

## Next

Finish Phase 7 (CI green, Maks confirms on the phone that My Toolkit shows his favourites), then Phase 8 (accessories, configuration, Settings → Widgets, localized names).

## Phase 7.5: palette 4 and Home cleanup (2026-12-20)

Maks saw the build on his phone and disliked the sage palette and the overloaded screens. He picked option 4,
"Słoneczny poranek", in light mode from the mock-up page (warm white FFFBF0, honey yellow FFC93C fill with
2B2416 text, deep amber 8A5A00 for accent text and icons). This supersedes the sage colours in section 3 of
the design specification.

- New tokens `accentFill` / `onAccentFill` for filled primary actions (main button, hero card, selected chip,
  widget); `accentStrong` now means accent text, icons and tints only. `onAccentStrong` is gone.
- Home: one question ("Jak się teraz czujesz?"), the big "Muszę się uspokoić" card with "Zacznij →", two rows
  (safety plan, one exercise) with verb actions, and an "All exercises" link. The quick-toolkit row and the
  "Na spokojną chwilę" section are removed.
- The danger control is a small "SOS" outline pill everywhere (VoiceOver still says the full label).
- Toolkit title and favourite buttons say "Zestaw", not "Przybornik".
- Widgets (Phase 7) are paused until Maks has checked the new look.

## Steady 3 · S3-1 Foundation (2026-12-20, branch claude/steady-3-discovery)

- Minimum iOS raised to 26.0. Light mode forced in RootView.
- One token source: `docs/redesign/02-visual-prototypes/tokens.json` → `Scripts/gen-tokens.py` → `Shared/Tokens.generated.swift`.
  CI fails if the generated file is stale (`--check`).
- Palette "Krem i miód" mapped onto the existing `Color.steady` names (light only), new stage/pearl colours. New contrast test pairs.
- Fonts: Pally (display) + Nunito (text), downloaded by `Scripts/fetch-fonts.sh` in CI into `Shared/Fonts/` (gitignored, licence forbids
  redistributing from a public repo). Text roles in `Typography.swift` scale with Dynamic Type.
- Solar icons: `Scripts/gen-icons.py` + `Scripts/icons.txt` → `Assets.xcassets/Solar/` (template SVG). Use `Image.solar("name")`.
- Screens themselves are not redesigned yet (S3-2+).

## Steady 3 · S3-2 Start (2026-12-21)

- `PearlView` (mesh-gradient pearl, float, sheen, inhale/exhale) and `OrbitView` (4 targets: Oddech, Check-in, Plan,
  Zestaw; drag the pearl onto a target or tap it; hold the pearl to breathe 4 s in / 6 s out).
- `OrbitListFallback` at accessibility text sizes and with VoiceOver.
- `PillButtonStyle` (sticker primary, ghost, danger); SOS pill restyled with the Solar icon.
- Start rebuilt: wordmark + SOS, greeting, "Co robimy?" (changes to the target's preview while dragging), orbit, hint,
  "Muszę się uspokoić →". Identifiers kept: home.emergency, home.inDanger, home.safety, home.exercises, home.suggestion.
- Check-in target opens the Journal tab for now; the check-in wheel comes in S3-4.
- 2026-12-21 Maks: the orbit looked crooked and extra. Start now = pearl on top + 2×2 grid of real buttons
  (`PearlDock`); dragging the pearl onto a button still opens it. Tapping the pearl opens `PearlBreathView`:
  full-screen honey stage, pearl breathes with the user's pace, 6 cycles, close any time, SOS kept.
- 2026-12-21 Maks: back to the orbit (pearl in the centre, targets on the circle); the pearl only opens
  "Let go of a thought". Motion (Maks picked "Раскрытие-капля"): targets fly outward, the pearl swells, the next
  screen grows out of the pearl as a circle (`CircleReveal`); a released thought spirals into the pearl letter
  by letter (`SpiralFly`). Reduce Motion / sensory mode: plain fades.

## Steady 3 · S3-3 Editorial screens (2026-12-21)

- Shared: `Editorial.swift` (ScreenHeader, EditorialSectionTitle, EditorialDivider, EditorialRow, SegmentedPill,
  `.editorialScreen`), Solar tab icons.
- Zestaw: header + SegmentedPill, numbered rows, library grouped by kind; delete via context menu.
- Dziennik: month kicker, date column rows, ghost "+ Nowa notatka"; editor restyled.
- Przegląd: range pill, one statement with the key number underlined, weekday bars, editorial sections.
- Ustawienia: editorial sections, credits (Solar CC BY 4.0, Pally, Nunito) in About.
- Mój plan: 7 numbered rows, each opens its own field editor.
- 2026-12-21 polish (Maks): orbit turns slowly (3 min per turn, frozen while dragging), bigger pearl (128) and
  targets (62); heavy pearl on a soft spring with bubble squash + wobble; hot targets use hysteresis (70/100 pt)
  so the pearl no longer jitters on the edge; privacy cover only in background (not for Control Center);
  new app icon (Scripts/make-app-icon.py).

- 2026-12-21 · Start: transition for each orbit button. Tap or drop → pearl dives into the button, it swells, the others fly off, the honey stage floods the screen from the button and the icon plays its own gesture (Oddech: waves, Check-in: nod, Plan: shield pulse, Zestaw: tiles turn), then the screen opens (~0.65 s). Reduce Motion / sensory mode: opens at once.
