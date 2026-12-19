# Steady 2.0 redesign — progress

Plan: Steady 2.0 redesign plan (phases 0–10). Work one phase at a time; Maks approves before the next phase starts.

## Current phase

**Phase 0 — Repository audit: done (2026-12-19).** Waiting for Maks before Phase 1.

## Phase log

| Phase | Status | Output | Build | Tests |
|---|---|---|---|---|
| 0 Audit | Done | `docs/redesign/00-repository-audit.md` | No code change (docs only) | n/a |
| 1 Design spec | Not started | `docs/redesign/01-design-specification.md` | — | — |
| 2 Design system | Not started | | | |
| 3 Navigation | Not started | | | |
| 4 Home | Not started | | | |
| 5 App-wide redesign | Not started | | | |
| 6 Emergency Mode | Not started | | | |
| 7 Widget architecture | Not started | | | |
| 8 Widgets | Not started | | | |
| 9 QA | Not started | | | |
| 10 Final report | Not started | `docs/redesign/10-final-report.md` | | |

## Modified files (Phase 0)

- `docs/redesign/00-repository-audit.md` (new)
- `docs/redesign/PROGRESS.md` (new)

## Known issues carried forward

1. Deep link `steady://emergency` opens Emergency Mode with personal data over the app lock. Fix before widgets (Phase 7).
2. `SafetyView` presents `CrisisScreen` without explicit `.environment(env)`; possible crash, fix in Phase 2/3.
3. Deep link during onboarding is deferred until Home appears.
4. No Mac: every build is a CI round; visual checks need CI screenshots.
5. Sideloading support for App Group + widget bundle id not verified.

## Decisions needed before Phase 1

- Where the Exercise library and Safety live in a 5-tab layout (proposal in audit §12).
- Accent colour contrast (plan `#6D9990` is below AA for text).

## Next

Phase 1: design specification + navigation architecture (docs only).
