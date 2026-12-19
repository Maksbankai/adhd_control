# Steady 2.0 redesign — progress

Plan: Steady 2.0 redesign plan (phases 0–10). Work one phase at a time; Maks approves before the next phase starts.

## Current phase

**Phase 4 — Home: done (2026-12-19), CI green.** Waiting for Maks before Phase 5 (app-wide redesign).

## Phase log

| Phase | Status | Output | Build | Tests |
|---|---|---|---|---|
| 0 Audit | Done | `docs/redesign/00-repository-audit.md` | No code change (docs only) | n/a |
| 1 Design spec | Done (approved 2026-12-19) | `docs/redesign/01-design-specification.md` | No code change (docs only) | n/a |
| 2 Design system | Done | Tokens, components, gallery, contrast test | ✅ CI run 50541183843 (`c88b74b`): app, simulator .app, device .ipa | ✅ 122 unit (incl. 24 contrast pairs) + 20 UI |
| 3 Navigation | Done | 5 tabs, AppRouter, deep links, danger capsule | ✅ CI run 50544282116 (`6e8a7ca`) | ✅ 127 unit + 22 UI |
| 4 Home | Done | Redesigned Home | ✅ CI run 50546894309 (`2c4a93f`) | ✅ 127 unit + 22 UI |
| 5 App-wide redesign | Not started | | | |
| 6 Emergency Mode | Not started | | | |
| 7 Widget architecture | Not started | | | |
| 8 Widgets | Not started | | | |
| 9 QA | Not started | | | |
| 10 Final report | Not started | `docs/redesign/10-final-report.md` | | |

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

Phase 5: move the remaining screens to the design system in small groups: Library/Detail/Player → Toolkit/Plan editor → Journal/Triggers → Insights → Safety/Plan/Contacts → Settings → Onboarding/Lock.
