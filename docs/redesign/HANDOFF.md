# Steady 2.0 redesign — handoff (paused 2026-12-20, 01:38 Warsaw)

Paused at Maks's request after pushing Phase 6. **First thing next session: check the CI result for `8fc998b` and the `latest` release, then report to Maks.**

## Where things are

- Branch `claude/project-thread-hpl2mx`, open as [PR #1](https://github.com/Maksbankai/adhd_control/pull/1) (assigned to Maks). Plan source: Maks's `plan.md` (phases 0–10); log: `docs/redesign/PROGRESS.md`.
- Phases 0–5: done, CI green (last green: `aa3a1cb`, 127 unit + 22 UI).
- Phase 6 (Emergency Mode + crisis screen visuals, `LegacyColors.swift` removed): **pushed as `8fc998b`, CI result not checked yet.**
- Working rule: one phase at a time, wait for Maks's "go" before the next phase. Sweeps and mechanical restyles go to Sonnet subagents; review their diffs (identifiers and `vm.send` calls must match 1:1).

## How to check the publish result

```sh
gh api "repos/Maksbankai/adhd_control/actions/runs?per_page=3&branch=claude/project-thread-hpl2mx" \
  --jq '.workflow_runs[]|[.id,.head_sha[0:7],.status,.conclusion]|@tsv'
gh api repos/Maksbankai/adhd_control/releases/tags/latest --jq '[.name,(.assets[]|.name)]'
```

- Green → the `latest` release title should say `(8fc998b)`; README link https://github.com/Maksbankai/adhd_control/releases/download/latest/Steady.ipa then serves Phase 6. Update PROGRESS.md (Phase 6 row + notes below), report to Maks, ask "go" for Phase 7.
- Red → job logs via `gh api repos/Maksbankai/adhd_control/actions/jobs/<job_id>/logs`, grep `error:` / failing test names. Most likely spots: `AnyLayout` top bar in `EmergencyFlowView.swift`, `@ViewBuilder` `callButton` in `CrisisViews.swift`, a stray old colour name after `LegacyColors.swift` removal. Fix, push, re-check only failing tests.

## Phase 6 notes to copy into PROGRESS.md once green

- Stage views, flow chrome and crisis screen restyled by Sonnet subagents; identifiers, `accessibilityValue/Label` and `vm.send(...)` calls diffed against HEAD: identical.
- One primary per screen: `choose.safetyPlanCard`, `choose.plan.N`, `alternative.safetyPlan` demoted to Secondary style (behaviour unchanged).
- Top bar stacks vertically at accessibility sizes; step crossfade (`Motion.gentle`) off under Reduce Motion or sensory mode.
- Emergency call button: red fill, ≥60 pt, dominant; line buttons secondary with red icon.
- Known issue: exit confirmation overlay is not scrollable at AX5.

## Next phases

- **Phase 7, widget architecture.** Start with a minimal test widget (one static widget plus an App Group read) to confirm that SideStore with a free Apple ID re-signs the extension and its App Group. Each extension costs one App ID (10 per 7 days). Then build the shared snapshot (non-sensitive ids and titles only, `completeUntilFirstUserAuthentication`), the extension target in `project.yml`, and the deep links (already handled by `AppRouter`).
- Phase 8 widgets → Phase 9 QA (CI screenshot tests at default size and AX5, light and dark, PL and EN) → Phase 10 final report.

## Standing rules from Maks

- README must always link the latest tested `.ipa`. The `publish-latest-ipa` CI job does this; keep it working.
- The repo stays public. Making it private would multiply macOS CI minutes by about 10.
- Replies in Russian, short, bro tone.
