# Steady 2.0 redesign — progress

Plan: Steady 2.0 redesign plan (phases 0–10). Work one phase at a time; Maks approves before the next phase starts.

## Current phase

**Phase 2 — Design system: done (2026-12-19), CI green.** Waiting for Maks before Phase 3 (navigation).

## Phase log

| Phase | Status | Output | Build | Tests |
|---|---|---|---|---|
| 0 Audit | Done | `docs/redesign/00-repository-audit.md` | No code change (docs only) | n/a |
| 1 Design spec | Done (approved 2026-12-19) | `docs/redesign/01-design-specification.md` | No code change (docs only) | n/a |
| 2 Design system | Done | Tokens, components, gallery, contrast test | ✅ CI run 50541183843 (`c88b74b`): app, simulator .app, device .ipa | ✅ 122 unit (incl. 24 contrast pairs) + 20 UI |
| 3 Navigation | Not started | | | |
| 4 Home | Not started | | | |
| 5 App-wide redesign | Not started | | | |
| 6 Emergency Mode | Not started | | | |
| 7 Widget architecture | Not started | | | |
| 8 Widgets | Not started | | | |
| 9 QA | Not started | | | |
| 10 Final report | Not started | `docs/redesign/10-final-report.md` | | |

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

1. Deep link `steady://emergency` opens Emergency Mode with personal data over the app lock. Fix before widgets (Phase 7).
2. ~~`SafetyView` crisis presentation~~ fixed in Phase 2.
3. Deep link during onboarding is deferred until Home appears.
4. No Mac: every build is a CI round; visual checks need CI screenshots.
5. Sideloading support for App Group + widget bundle id not verified.

## Decisions (Maks, 2026-12-19) — binding

- Exactly 5 tabs: Home, Toolkit, Journal, Insights, Settings. Library inside Toolkit. Safety Plan = prominent card on Home.
- Danger action persistently reachable on all primary screens, must not obscure content, full VoiceOver.
- Colours: `#6D9990` accent backgrounds/soft surfaces only (never normal text on light); `#416F68` accent text/icons/active/controls; `#E1ECE7` subtle backgrounds; `#B3261E` danger only. Verify every pair against WCAG AA.
- Install route: iloader + SideStore (free Apple ID).

- Approved by Maks (2026-12-19): Polish tab labels Start / Zestaw / Dziennik / Przegląd / Ustawienia; dark-theme danger fill `#C8372E`.

## Phase 2 notes

- Tokens: `Steady/DesignSystem/Tokens/` — Colors (Palette + `Color.steady.*`, light/dark/Increase Contrast), Typography (`TextRole`, `.textRole`), Spacing (+ `HitTarget`), Shapes (`Radius`), Shadows (`.elevation`), Animation (`Motion`, `.calmAnimation`, `\.sensoryMode`).
- `LegacyColors.swift` maps the old names (`bgBase`, `calmPrimary`, …) to the new tokens, so every screen already uses the new palette. Delete it after Phase 6.
- Components: `Steady/DesignSystem/Components/` (Buttons, Cards, Inputs, Navigation incl. `.dangerAccess`, Indicators, Feedback, Gallery with 4 `#Preview`s). Old APIs and accessibility identifiers kept.
- Contrast work added two tokens beyond the plan: `dangerOnSurface` (dark `#FF8A80`, for red text/outline on dark surfaces) and a darker `borderStrong` (`#8C877B` / `#6A7570`) so field outlines reach 3:1.
- `RootView` now injects `\.sensoryMode`; `SafetyView` injects the environment into `CrisisScreen` (audit finding 2).
- Not verified: how the previews look (no Mac; previews are not rendered in CI). Visual check comes with the Phase 9 screenshot tests or on Maks's phone.

## Next

Phase 3: five-tab navigation, AppRouter as single owner of full-screen covers, deep links that respect app lock (fixes audit finding 1), danger toolbar item on every tab.
