# Steady 2.0 redesign — progress

Plan: Steady 2.0 redesign plan (phases 0–10). Work one phase at a time; Maks approves before the next phase starts.

## Current phase

**Phase 1 — Design specification: draft written (2026-12-19), waiting for Maks's review.** Phase 2 not started.

## Phase log

| Phase | Status | Output | Build | Tests |
|---|---|---|---|---|
| 0 Audit | Done | `docs/redesign/00-repository-audit.md` | No code change (docs only) | n/a |
| 1 Design spec | Draft, in review | `docs/redesign/01-design-specification.md` | No code change (docs only) | n/a |
| 2 Design system | Not started | | | |
| 3 Navigation | Not started | | | |
| 4 Home | Not started | | | |
| 5 App-wide redesign | Not started | | | |
| 6 Emergency Mode | Not started | | | |
| 7 Widget architecture | Not started | | | |
| 8 Widgets | Not started | | | |
| 9 QA | Not started | | | |
| 10 Final report | Not started | `docs/redesign/10-final-report.md` | | |

## Modified files (Phase 1)

- `docs/redesign/01-design-specification.md` (new)
- `docs/redesign/PROGRESS.md`

## Modified files (Phase 0)

- `docs/redesign/00-repository-audit.md` (new)
- `docs/redesign/PROGRESS.md` (new)

## Known issues carried forward

1. Deep link `steady://emergency` opens Emergency Mode with personal data over the app lock. Fix before widgets (Phase 7).
2. `SafetyView` presents `CrisisScreen` without explicit `.environment(env)`; possible crash, fix in Phase 2/3.
3. Deep link during onboarding is deferred until Home appears.
4. No Mac: every build is a CI round; visual checks need CI screenshots.
5. Sideloading support for App Group + widget bundle id not verified.

## Decisions (Maks, 2026-12-19) — binding

- Exactly 5 tabs: Home, Toolkit, Journal, Insights, Settings. Library inside Toolkit. Safety Plan = prominent card on Home.
- Danger action persistently reachable on all primary screens, must not obscure content, full VoiceOver.
- Colours: `#6D9990` accent backgrounds/soft surfaces only (never normal text on light); `#416F68` accent text/icons/active/controls; `#E1ECE7` subtle backgrounds; `#B3261E` danger only. Verify every pair against WCAG AA.
- Install route: iloader + SideStore (free Apple ID).

## Open questions for Maks (Phase 1 review)

- Polish tab labels: Start / Zestaw / Dziennik / Przegląd / Ustawienia.
- Dark-theme danger `#C8372E` instead of `#B3261E` (the latter is 2.74:1 on the dark background).

## Next

After Maks approves Phase 1: Phase 2, design tokens + components + preview gallery (+ fix SafetyView crisis presentation).
