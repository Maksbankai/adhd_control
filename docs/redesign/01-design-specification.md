# Steady 2.0 — Phase 1: Design specification ("Quiet Living")

Date: 2026-12-19. Status: draft for Maks's review. Inputs: Steady 2.0 plan, `00-repository-audit.md`, `docs/04-UX-spec.md` (sections 6, 8, 9 remain valid unless overridden here), and Maks's pre-Phase-1 decisions (§0).

This document is the single source of truth for Phases 2–9. Where it conflicts with `docs/04-UX-spec.md`, this document wins for visuals and navigation; `04-UX-spec.md` still wins for Emergency Mode behaviour, timing, haptics patterns and copy rules.

---

## 0. Binding decisions (Maks, 2026-12-19)

1. Exactly five tabs: **Home, Toolkit, Journal, Insights, Settings**.
2. Exercise Library lives **inside Toolkit**.
3. Safety Plan is a **prominent card on Home**.
4. The danger action is **persistently reachable on every primary screen**, not only Home; it must not obscure content and must keep full VoiceOver support.
5. Red is **only** for danger-related elements.
6. Colour roles: `#6D9990` accent backgrounds and soft surfaces (never normal text on light backgrounds); `#416F68` accent text, icons, active states, controls; `#E1ECE7` subtle accent backgrounds; `#B3261E` danger only. All real foreground/background pairs verified against WCAG AA (§3.4).
7. Minimum iOS stays **17.0**; iOS 26 materials only behind `#available`, never required.
8. Install route: iloader + SideStore (free Apple ID). Consequences for widgets in §9.

---

## 1. Design philosophy

**Quiet Living**: a warm, private room, not a clinic and not a meditation app.

- **Paper, not glass.** Warm off-white "paper" backgrounds, white cards that sit on them with a hairline border. Depth comes from tone steps, not blur or heavy shadow.
- **One loud thing per screen.** Each screen has exactly one visually dominant element (Home: Emergency card; flow step: the instruction; editor: the content). Everything else is quieter.
- **Editorial calm.** Generous whitespace, left-aligned text, sentence case, short lines. Typography carries hierarchy, not colour.
- **Warm accent, used sparingly.** Sage green (`#416F68` / `#6D9990`) is the brand voice; clay (`accentWarm`) is a rare secondary for personal items (your plans, your notes). Red is never decoration.
- **Native first.** System tab bar, navigation bars, sheets, swipe-back, Dynamic Type, SF Symbols. Custom only where it serves the person in distress.
- **Functionality before decoration.** If an effect costs one tap, one second or any readability in Emergency Mode, it is cut.

Not allowed anywhere: streaks, points, badges, confetti, percentage "progress", flashing, parallax, particle effects, bouncy springs, continuous decorative motion, ALL-CAPS headings (the current Home hero caps will be removed).

---

## 2. Navigation architecture

### 2.1 Structure

```
RootView (ZStack)
 ├─ Onboarding (first run only; Emergency + Danger work inside it, as today)
 └─ MainTabView  (TabView, 5 tabs, each tab owns its own NavigationStack + path)
     ├─ Home      house / house.fill
     ├─ Toolkit   square.grid.2x2 / .fill
     ├─ Journal   book.closed / .fill
     ├─ Insights  chart.bar / .fill   (today's "Stats")
     └─ Settings  gearshape / .fill
 ├─ LockedView overlay (app lock)              — unchanged behaviour
 └─ PrivacyCover overlay (scene not active)    — unchanged behaviour

Root-level presentations (one owner, AppRouter):
   fullScreenCover: Emergency flow | Crisis screen | Exercise session
```

Tab labels (PL / EN, max ~11 characters so they never truncate at default size): **Start / Home**, **Zestaw / Toolkit**, **Dziennik / Journal**, **Przegląd / Insights**, **Ustawienia / Settings**. Final Polish copy goes into `docs/l10n-review-pl.md`.

### 2.2 Where every existing screen goes

| Existing screen | New home | Presentation |
|---|---|---|
| Home | Home tab root | — |
| Emergency flow (12 stage views) | Root | fullScreenCover (unchanged flow) |
| Crisis screen + country picker | Root | fullScreenCover; picker stays a sheet inside |
| Exercise library | Toolkit tab, segment "All exercises" | push inside Toolkit stack |
| Exercise detail | Toolkit stack (also from Home "recommended") | push |
| Exercise session / player | Root | fullScreenCover |
| Toolkit (favourites, if-then plans, break script, messages) | Toolkit tab, segment "Mine" | root of tab |
| Plan editor | Toolkit | sheet |
| Journal list / editor | Journal tab | root / sheet |
| Triggers | Journal tab, toolbar button "Triggers" | push |
| Stats | Insights tab | root |
| Safety (plan + contacts + crisis lines) | Home "Safety plan" card → push in Home stack; also Settings → "Safety & support" row | push |
| Safety plan editor, trusted contacts | Safety screen | sheet / push (as today) |
| Settings | Settings tab | root |
| Widgets settings (Phase 8) | Settings → "Widgets" | push |
| Onboarding, LockedView, PrivacyCover | Root overlays | unchanged |

Nothing is removed. Every existing `accessibilityIdentifier` keeps its value; new containers use `.accessibilityElement(children: .contain)` so they don't overwrite children's identifiers.

### 2.3 Router

One `@Observable final class AppRouter` in `AppEnvironment`:

- `selectedTab: AppTab` and one `[Route]` path per tab (independent stacks; re-tapping the active tab pops to root — native behaviour).
- `cover: RootCover?` with cases `.emergency(EmergencyViewModel)`, `.crisis(showPersonal: Bool)`, `.exercise(ExerciseSessionModel)`. **Only RootView presents covers.** The six duplicated `fullScreenCover` call sites (Home, LockedView, Onboarding, Safety, ExerciseDetail ×2) call `router.present(...)` instead. This removes the "missing environment" risk (audit finding 2) by construction, and prevents stacked covers.
- From inside the Emergency flow, "I'm in danger" keeps using the flow's own `openCrisis` event (reducer-owned, crisis stage), not the router — the flow's safety logic is untouched.
- Opening Emergency while another cover is up: the router dismisses the current cover first, then presents Emergency (no cover-on-cover stacks). Opening Emergency never changes tab paths, so closing it returns the person exactly where they were.

### 2.4 Deep links

| URL | Action | When app lock is on | During onboarding |
|---|---|---|---|
| `steady://emergency` | present Emergency | present with `includePersonal: false` (fixes audit finding 1) | present with `includePersonal: false` |
| `steady://crisis` | present Crisis | `showPersonal: false` | `showPersonal: false` |
| `steady://exercise/<id>` | Toolkit → detail | ignored until unlock, then routed | deferred |
| `steady://toolkit`, `steady://journal`, `steady://insights`, `steady://settings`, `steady://safety` | select tab (+ push Safety) | deferred until unlock | deferred |

Unknown ids are rejected (no `all[0]` fallback for links). Emergency and Crisis links are never blocked by lock or onboarding.

### 2.5 State restoration

Selected tab stored in `@SceneStorage`. Paths are not restored (sensitive content should not reopen by itself). An interrupted Emergency session is not restored here (FR-24 stays on the roadmap).

### 2.6 Persistent danger control

- **Home:** a full-width secondary "I'm in danger" button directly under the Emergency card (red outline + red icon + text; filled red only inside Crisis/Emergency).
- **Every other tab root and every pushed screen:** a compact trailing toolbar item in the navigation bar: red `exclamationmark.triangle.fill` + short label "Danger"/"Zagrożenie" (label hidden only when the bar can't fit it at large Dynamic Type; the icon stays, VoiceOver label always the full sentence "I'm in danger. Opens emergency numbers."). It lives in the navigation bar, so it never covers content and never scrolls away.
- **Sheets and editors:** same toolbar item on the leading side is not used (Cancel lives there); instead the item is in the trailing group next to Save. Exception: the country picker inside Crisis.
- **Emergency Mode:** unchanged fixed overlay from `04-UX-spec.md` §6.5.
- Implemented once as a `DangerToolbarItem` view modifier (`.dangerAccess()`), so no screen can forget it. A unit-of-UI test asserts it exists on each tab root.

### 2.7 iOS 26 behaviour

On iOS 26 the system tab bar and navigation bars get Liquid Glass automatically; we accept the system look and do **not** add custom glass to content. `tabBarMinimizeBehavior` is **not** used (the bar must stay put; predictable controls matter more than space). On iOS 17–18 the standard opaque/translucent bars are used. No feature depends on 26.

---

## 3. Colour system

### 3.1 Light theme

| Token | Hex | Role |
|---|---|---|
| `backgroundPrimary` | `#F7F5F0` | screen background ("paper") |
| `backgroundSecondary` | `#EEEAE2` | grouped areas, segmented track, sunken wells |
| `surfacePrimary` | `#FFFFFF` | cards, sheets, fields |
| `surfaceSecondary` | `#F1EFE9` | nested cards, list rows inside cards |
| `textPrimary` | `#263238` | headings, body |
| `textSecondary` | **`#5F6866`** | descriptions, metadata (plan's `#78817F` fails AA: 3.67:1) |
| `textTertiary` | `#9BA39F` | **non-text only**: disabled glyphs, placeholder decoration, dividers on dark wells. Never informational text (2.37:1) |
| `accentPrimary` | `#6D9990` | soft brand surfaces without small text: breathing orb, chart fills, illustration, selected-chip background with dark text ≥ large size only |
| `accentStrong` | `#416F68` | accent text, icons, links, active tab, toggles, **primary button fill**, Emergency hero fill |
| `accentSoft` | `#E1ECE7` | subtle accent backgrounds: selected rows, info cards, toolkit tiles |
| `onAccentStrong` | `#FFFFFF` | text/icons on `accentStrong` |
| `accentWarm` | `#C68A6B` | clay decoration (personal items' icon backgrounds, journal mood dots) — non-text |
| `accentWarmText` | `#9A5B3C` | clay text/icons when needed |
| `danger` | `#B3261E` | danger fills, danger icons, danger outline |
| `onDanger` | `#FFFFFF` | text on danger fill |
| `dangerOnSurface` | `#B3261E` | danger text/icon/outline drawn on a surface |
| `border` | `#E3DED3` | hairline card border (decorative) |
| `borderStrong` | `#8C877B` | field and control outlines, Increase Contrast borders (≥ 3:1, WCAG 1.4.11) |

### 3.2 Dark theme (designed, not inverted)

Deep charcoal with a faint green undertone; surfaces step up in lightness instead of using shadows.

| Token | Hex | Notes |
|---|---|---|
| `backgroundPrimary` | `#141816` | not pure black (no halation) |
| `backgroundSecondary` | `#1A1F1C` | |
| `surfacePrimary` | `#1E2421` | |
| `surfaceSecondary` | `#262D29` | |
| `textPrimary` | `#ECEFEA` | |
| `textSecondary` | `#A7B0AB` | |
| `textTertiary` | `#7D8782` | passes 4.5:1 on bg, but still non-text use only, for parity with light |
| `accentPrimary` | `#6D9990` | same hex; on dark it may carry dark text (5.64:1) |
| `accentStrong` | `#8EC2B6` | accent text/icons/active; primary button fill |
| `onAccentStrong` | `#10201C` | text on `accentStrong` |
| `accentSoft` | `#22332F` | |
| `accentWarm` | `#B07A5E` | non-text |
| `accentWarmText` | `#D9A486` | |
| `danger` | `#C8372E` | `#B3261E` is only 2.74:1 against the dark background, below the 3:1 non-text minimum; `#C8372E` keeps the same hue: 3.45:1 vs bg, white text 5.20:1 |
| `onDanger` | `#FFFFFF` | |
| `dangerOnSurface` | `#FF8A80` | the fill red is only 3.45:1 as text on dark; this lighter red is used for outline/toolbar danger text and icons |
| `border` | `#2C3430` | |
| `borderStrong` | `#6A7570` | ≥ 3:1 against dark surfaces |

Increase Contrast (`colorSchemeContrast == .increased`): `textSecondary` → `textPrimary`, `border` → `borderStrong`, cards always get a 1 pt `borderStrong` outline.

### 3.3 Rules

- Red (`danger`) only for: "I'm in danger" controls, emergency call buttons, critical safety warnings. Never selection, errors in forms (use `textPrimary` + icon), charts, or destructive "Delete" (system `.destructive` role is allowed in confirmation dialogs, it is system-styled and not our decoration).
- Never colour-only meaning: every state has icon and/or text.
- Colours are defined once in code (`DesignSystem/Tokens/Colors.swift`, `Palette` table with light/dark/Increase Contrast values) and exposed as `Color.steady.*` semantic tokens. Code rather than asset colour sets so the contrast unit test reads exactly the shipped values. No hex in views.

### 3.4 Verified pairs (WCAG 2.x relative luminance, computed 2026-12-19)

| Pair | Ratio | Use | AA |
|---|---|---|---|
| textPrimary `#263238` on bgPrimary `#F7F5F0` | 12.08 | body | ✅ |
| textPrimary on bgSecondary `#EEEAE2` | 10.97 | body | ✅ |
| textSecondary `#5F6866` on bgPrimary | 5.27 | secondary text | ✅ |
| textSecondary on bgSecondary | 4.78 | secondary text | ✅ |
| textSecondary on surfaceSecondary `#F1EFE9` | 4.99 | secondary text | ✅ |
| accentStrong `#416F68` on bgPrimary | 5.21 | accent text, icons | ✅ |
| accentStrong on white | 5.68 | accent text on cards | ✅ |
| accentStrong on accentSoft `#E1ECE7` | 4.69 | selected row text | ✅ |
| accentStrong on bgSecondary | 4.73 | segmented selected text | ✅ |
| white on accentStrong | 5.68 | primary button, Emergency hero | ✅ |
| textPrimary on accentSoft | 10.87 | info cards | ✅ |
| textPrimary on accentPrimary `#6D9990` | 4.14 | **large text only** (≥ 24 pt / 18.7 pt bold) | ⚠️ large only |
| white on accentPrimary | 3.18 | **not used** | ❌ |
| accentPrimary as text on bgPrimary | 2.92 | **forbidden** (Maks rule) | ❌ |
| accentPrimary vs bgPrimary (non-text shape) | 2.92 | decorative only, never the only boundary of a control | ⚠️ |
| white on danger `#B3261E` | 6.54 | danger button | ✅ |
| danger on bgPrimary | 6.00 | danger icon/outline/text | ✅ |
| accentWarm `#C68A6B` text on bg | 2.66 | **forbidden as text** → use `#9A5B3C` (4.90) | ❌/✅ |
| Dark: textPrimary on bg | 15.44 | | ✅ |
| Dark: textSecondary on bg / surface | 8.06 / 7.10 | | ✅ |
| Dark: accentStrong `#8EC2B6` on bg / surface | 9.00 / 7.93 | | ✅ |
| Dark: onAccentStrong on accentStrong | 8.47 | primary button | ✅ |
| Dark: accentStrong on accentSoft | 6.66 | | ✅ |
| Dark: white on danger `#C8372E` | 5.20 | | ✅ |
| Dark: danger vs bg (non-text) | 3.45 | | ✅ |

Phase 2 added `SteadyTests/DesignTokenContrastTests.swift`: it checks 24 pairs in light, dark and Increase Contrast and fails CI if any drops below its threshold (4.5 text, 3.0 non-text). Dark danger as text on surfaces uses `dangerOnSurface`.

---

## 4. Typography

SF Pro via Dynamic Type text styles only; no fixed point sizes. SF Rounded (`.fontDesign(.rounded)`) only for: Steady wordmark, numbers (intensity, timers, breathing counts), tab-independent hero headings. Everything else default design.

| Token | Text style | Weight | Design | Use |
|---|---|---|---|---|
| `display` | `.largeTitle` | bold | rounded | Emergency hero title, onboarding title |
| `screenTitle` | `.largeTitle` (nav large title) | system | default | tab roots |
| `sectionTitle` | `.title3` | semibold | default | section headers (sentence case, no caps) |
| `cardTitle` | `.headline` | semibold | default | card headings |
| `stepInstruction` | `.title2` | semibold | default | Emergency step text |
| `body` | `.body` | regular | default | |
| `bodyEmphasis` | `.body` | semibold | default | |
| `secondary` | `.subheadline` | regular | default | descriptions (colour `textSecondary`) |
| `metadata` | `.footnote` | regular | default | dates, durations; never for warnings |
| `warning` | `.callout` | medium | default | safety notes |
| `number` | `.title` | medium | rounded, `.monospacedDigit()` | intensity, counters |
| `button` | `.headline` | semibold | default | buttons |

Rules: line spacing ≥ 1.3× (`.lineSpacing(2...4)` per style); step text max ~34 characters per line via `frame(maxWidth:)`; `minimumScaleFactor` is **forbidden** on instructions (the current Home hero uses 0.6, removed); `lineLimit(nil)` for all instructions; at accessibility sizes (`dynamicTypeSize.isAccessibilitySize`) horizontal layouts switch to vertical (`ViewThatFits` or `AnyLayout`).

---

## 5. Spacing, shapes, elevation

**Spacing** (4 pt base, names kept from v1 so existing screens keep their values): `xxs 2, xs 4, s 8, sm 12, m 16, l 24, xl 32, xxl 48`; screen margin 20; card padding 16 (20 for large cards); section gap 24–32; min gap between tap targets 8.

**Radii** (all `.continuous`): `control 14` (fields, chips' container, small buttons), `card 22`, `cardLarge 30` (Emergency hero, Safety card), `sheet` system, `capsule` for chips, pills and the danger toolbar item.

**Elevation** — three levels only:
- `flat`: surface + 1 pt `border` hairline (default for cards).
- `raised`: shadow `black 6%`, radius 16, y 6 (light only); dark uses surface step + border instead. Used only by the Emergency hero card and floating bottom action bars.
- `overlay`: system sheet/cover.
No other shadows. No transparency on content surfaces (system bars excepted).

**Hit targets:** min 44×44; primary actions 56 pt high; Emergency step primary 60 pt; Home hero ≥ 220 pt high at default size (was ≥ 300; it now shares the first screen with the danger button and Safety card while staying the dominant element).

---

## 6. Motion and haptics

| Token | Value | Use |
|---|---|---|
| `quick` | 0.18 s easeOut | press, selection |
| `standard` | 0.28 s easeInOut | content changes, card expand |
| `gentle` | 0.45 s easeInOut | step crossfade in Emergency (spec said 250 ms; keep ≤ 0.45) |
| `breath` | pattern-driven easeInOut | breathing orb only |

- Springs only with `dampingFraction 1.0` (no overshoot). No slide/bounce between Emergency steps: crossfade.
- Press state: scale 0.98 + opacity 0.92, `quick`.
- **Reduce Motion** or **Sensory mode** → all transitions become opacity-only or instant; breathing orb becomes static ring + progress fill + "In/Out" text (as in `04-UX-spec.md` §6.1). Sensory mode will also gate animation (audit: today it only gates haptics/voice).
- Haptics: `sensoryFeedback` for selection/impact; existing Core Haptics patterns for breathing unchanged; sensory mode rules unchanged.

---

## 7. Components (rules for Phase 2)

| Component | Spec |
|---|---|
| `PrimaryButton` | full width, 56 pt min height, `accentStrong` fill, `onAccentStrong` label, radius `control` (capsule for compact variant). One per screen. |
| `SecondaryButton` | `surfacePrimary` fill + `borderStrong` 1 pt, `accentStrong` label |
| `TertiaryButton` | text-only `accentStrong`, 44 pt target |
| `DangerButton` | full: `danger` fill, `onDanger` label, triangle icon; outline variant (Home): `danger` 1.5 pt stroke, `danger` icon+text on surface |
| `DangerToolbarItem` | capsule, icon + short label, `danger` on `surfacePrimary`, 44 pt target |
| `Card` | `surfacePrimary`, radius `card`, `flat` elevation; optional header (cardTitle + secondary) and trailing chevron; whole card is one button when tappable |
| `HeroCard` | Emergency only: `accentStrong` fill, `cardLarge` radius, `raised`, display title + body subtitle in `onAccentStrong`, optional soft `accentPrimary` orb decoration (static) |
| `SafetyPlanCard` | `accentSoft` fill, shield icon in `accentStrong`, title + one-line status ("Filled in" / "Not filled in yet"), never shows plan content when app lock is on |
| `ExerciseCard` | icon tile (`accentSoft` bg + `accentStrong` symbol), name, duration + category metadata, favourite toggle (star, labelled) |
| `ToolkitTile` | 2-column grid tile, `surfacePrimary`, icon + title, used for favourites and if-then plans |
| `Chip` | capsule, unselected `backgroundSecondary` + `textPrimary`; selected `accentSoft` + `accentStrong` text + checkmark icon (not colour-only) |
| `SegmentedControl` | system `Picker(.segmented)` tinted `accentStrong` |
| `TextField / TextEditor` | `surfacePrimary`, radius `control`, `borderStrong` 1 pt, label above (not placeholder-only) |
| `NavigationRow` | icon tile + title + secondary + chevron, 56 pt min |
| `SettingsSection` | custom card-styled grouped section replacing default `Form` look; still built on `List` for native accessibility, with `listRowBackground(surfacePrimary)` and `scrollContentBackground(.hidden)` over `backgroundPrimary` |
| `IntensitySelector` | 0–10, rounded numerals, large targets (2 rows at AX sizes), selected = `accentStrong` fill + number + VoiceOver value "7 of 10"; no colour ramp to red |
| `ProgressDots` | existing behaviour; active dot `accentStrong`, others `borderStrong`; VoiceOver "Step 3 of 7" |
| `EmptyState` | SF Symbol in `accentPrimary` (decorative), title, one sentence, one action |
| `ConfirmationDialog` | system `confirmationDialog`/`alert`; default focus on the safe option ("Stay") |
| `Sheet` | system sheet, `presentationBackground(backgroundPrimary)`, detents where content is short |
| `BreathingOrb` | `accentPrimary` circle with `accentSoft` halo, scale 0.6→1.0; Reduce Motion variant per §6 |

Every component ships with a `#Preview` in a `DesignSystem/Gallery` file covering light, dark, AX5 and Polish strings.

---

## 8. Screen composition guidelines

**Home (top → bottom):** small wordmark "Steady" + neutral greeting by time of day ("Dobry wieczór") → **Emergency hero card** → "I'm in danger" outline danger button → **Safety plan card** → "Your toolkit" horizontal row (up to 4 favourites / plans, "See all" → Toolkit tab) → one recommended exercise card → "Browse exercises" row. No stats, no counters. When app lock is on, Home is behind the lock anyway; personal rows never render in LockedView.

**Toolkit:** segmented "Mine | All exercises". Mine = favourites grid, if-then plans, break script, calm messages. All = existing library with filters/search.

**Journal:** list grouped by day, "New entry" primary in toolbar, Triggers in toolbar. **Insights:** existing charts restyled; neutral wording, no streaks. **Settings:** card-styled sections; new "Safety & support" and (Phase 8) "Widgets".

**Emergency Mode:** structure unchanged; restyle only: `backgroundPrimary`, step instruction `stepInstruction`, single 60 pt primary at a fixed bottom position, secondary actions as tertiary buttons above it, danger overlay unchanged, progress dots top.

---

## 9. Widgets — design + platform constraints (detail in Phase 7)

- **Quick Calm (small):** `accentStrong` background, Steady mark, "Calm down" label; whole widget opens `steady://emergency` (works when locked, per §2.4). **My Toolkit (medium):** up to 3 user-chosen shortcuts (exercise ids / "Toolkit"), titles only, configurable via `AppIntentConfiguration` (iOS 17). **Lock Screen:** circular (mark), rectangular ("Steady · Calm down"), inline ("Steady"). Neutral text only; no journal, trigger, intensity or plan content ever.
- **SideStore / free Apple ID constraints:** each extension needs its own App ID, and free accounts get 10 App IDs per 7 days and 3 active sideloaded apps (SideStore counts as one). The widget extension therefore costs one extra App ID per install/refresh cycle. SideStore re-signs and registers App Groups for the app and its extensions, so App Groups are expected to work, but this is **not verified on Maks's device**. Phase 7 starts with a minimal test build (one static widget + App Group read) to confirm before investing in the rest. Fallback if App Groups fail: widgets that need no shared data (Quick Calm, Lock Screen) still work; My Toolkit would degrade to "Open Toolkit".
- Live Activities: optional, after the above works; no sensitive text.

---

## 10. Accessibility requirements (delta to `04-UX-spec.md` §9)

- Every component previewed and CI-screenshotted at default and **AX5**, light and dark, PL and EN (Phase 9 screenshot test).
- No `minimumScaleFactor` on instructions; tab bar labels may truncate system-side only at AX sizes (iOS then shows large-content viewer on long-press — keep it enabled).
- Danger toolbar item: `accessibilityLabel` full sentence, `accessibilitySortPriority` so it is reached right after the screen title.
- Charts in Insights: `accessibilityChartDescriptor` or summary text.
- Add `performAccessibilityAudit()` UI test for each tab root (iOS 17 API).

## 11. Polish localization rules

- Polish strings are ~30–40 % longer: design every row for 2-line titles; buttons wrap to 2 lines instead of truncating; no fixed-width labels.
- Sentence case in both languages; no uppercase transforms (`.textCase(nil)` on section headers).
- Plural forms only through `L10n.plural`. Dates/numbers through the app locale (`.environment(\.locale)`).
- Tab labels ≤ 11 characters (§2.1). Widget strings ≤ 14 characters for small/inline families.
- New keys go into `Localizable.xcstrings` with both `pl` and `en`; existing `LocalizationTests` enforce completeness. Widget extension gets the catalog as a shared resource (Phase 7).
- All new safety-relevant Polish copy is appended to `docs/l10n-review-pl.md` for clinician review.

## 12. Internal consistency checklist

- [x] Five tabs, Library in Toolkit, Safety card on Home (§2.1, §2.2, §8).
- [x] Danger access on every primary screen without overlaying content (§2.6).
- [x] Colour roles match Maks's rules; every text/fill pair listed with ratio (§3.4).
- [x] `#6D9990` never used for text on light; `accentWarm` never as text.
- [x] Red used only by danger tokens (§3.3).
- [x] Min iOS 17.0; iOS 26 only decorative/system (§2.7).
- [x] Emergency flow logic untouched; only covers centralised and visuals restyled.
- [x] Deep links respect app lock (§2.4) — fixes audit finding 1.
- [x] Single cover owner — removes audit finding 2.
- [ ] Open: Polish tab labels need Maks's OK ("Start / Zestaw / Dziennik / Przegląd / Ustawienia").
- [ ] Open: dark `danger` uses `#C8372E` (not `#B3261E`) for contrast — needs Maks's OK since he named `#B3261E`.
