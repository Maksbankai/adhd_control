# Steady 3: design specification

Status: approved direction (Maks, 2026-12-20): concept **B · Orbit** on Start, concept **C** typography everywhere
else, palette **Krem i miód**, light theme only, iOS 26 minimum. Visual reference:
`02-visual-prototypes/` (tab "B + C · Финал"). Decisions: `04-design-decisions.md`.

This document is what the SwiftUI code is written from. Where it and the prototype disagree, this document wins
and the prototype is fixed.

---

## 1. Principles

1. **One anchor, one sentence, one action per screen.** Everything else is quiet.
2. **The pearl is the product.** It breathes, it can be held and dragged, it is never decoration only.
3. **Typography does the structure.** Lines and numbers instead of stacked cards. Cards only when grouping helps.
4. **Calm motion.** Slow, eased, purposeful. No bounce, no confetti, no streaks.
5. **Danger is red and only red.** The SOS pill is on every primary screen.
6. **Every gesture has a button.** Hold, drag and swipe are shortcuts, never the only way.

---

## 2. Tokens

Single source: `docs/redesign/02-visual-prototypes/tokens.json`. A build script (`Scripts/gen-tokens.py`)
generates `Shared/Tokens.generated.swift` from it, so the prototype and the app cannot drift. Generated code is
committed; CI fails if regenerating changes it.

### 2.1 Colour (Krem i miód, light)

| Token | Hex | Use | Checked pairs (WCAG AA ≥ 4.5) |
|---|---|---|---|
| `bg` | #FBF7EF | screen background | ink 15.9, ink2 6.4, accentInk 5.9 |
| `bg2` | #F4EEE2 | segmented track, quiet fills | ink2 5.9 |
| `surface` | #FFFFFF | satellites, ghost pills, tab bar, pads | ink2 6.4, accentInk 6.6 |
| `ink` | #2B2416 | primary text, icons on light | — |
| `ink2` | #6A5F48 | secondary text, inactive tab labels | — |
| `accent` | #FFC93C | primary pill fill, highlight bars | onAccent 10.0 |
| `onAccent` | #2B2416 | text on `accent` | — |
| `accentInk` | #8A5A00 | accent text, active tab, list numerals, links | on soft 5.1 |
| `soft` | #FFF0C2 | selected chip, hot satellite, icon tiles | ink 13.5 |
| `stageFrom` → `stageTo` | #FFE7A3 → #FFC46B | full-screen stage (exercises, Emergency) | ink 9+ |
| `pearl1/2/3` | #FFFDF6 / #F6E7C8 / #E2C79A | pearl gradient | non-text |
| `glow` | #FFC93C | pearl glow, halo | non-text |
| `danger` | #B3261E | SOS pill, "Tak, potrzebuję pomocy", call buttons | white 6.5, on bg 6.1 |

`DesignTokenContrastTests` is rewritten to check exactly this table.

### 2.2 Type

Display font **Pally** (Fontshare, ITF FFL), text font **Nunito** (SIL OFL). Both scale with Dynamic Type through
`UIFontMetrics(forTextStyle:)`; at accessibility sizes Pally titles cap at 1.6× to avoid one-word lines.

| Role | Font | Size / line height | Text style it scales with | Where |
|---|---|---|---|---|
| `homeTitle` | Pally 700 | 38 / 1.08 | largeTitle | "Co robimy?" on Start |
| `display` | Pally 700 | 34 / 1.08 | largeTitle | section titles (Zestaw, Dziennik…), Emergency question |
| `title` | Pally 700 | 30 / 1.08 | title | screen questions ("Gdzie teraz jesteś?") |
| `numeral` | Pally 700 | 84 / 0.9 | largeTitle | big date, exercise countdown (150 in exercise) |
| `statement` | Pally 700 | 20 / 1.25 | title3 | Insights sentence |
| `listItem` | Pally 700 | 17 / 1.25 | headline | editorial list rows |
| `body` | Nunito 400 | 17 / 1.45 | body | paragraphs |
| `label` | Nunito 700 | 15–17 / 1.3 | callout | pills, chips, settings rows |
| `caption` | Nunito 500 | 13–15 / 1.35 | footnote | hints, metadata |
| `tab` | Nunito 500/700 | 10 | caption2 | tab bar labels (system) |

### 2.3 Space, shape, depth

- Spacing scale: 4, 8, 12, 16, 24, 32, 48, 64. Screen margin 22. List row padding 13 vertical.
- Radii: pill 999, card/pad 28, tile 16, icon tile 12.
- **Sticker pill:** primary pill has a 3 pt bottom edge in `accent` darkened 30%; pressed = moves down 2 pt and
  the edge shrinks to 1 pt (Duolingo-style, quiet).
- Shadows: satellites and floating buttons `0 6 18 -8 rgba(0,0,0,.25)`; tab bar `0 8 24 -12 rgba(0,0,0,.18)`.
- Separators: 1 pt `ink` at 12% between editorial rows.

### 2.4 Motion

| Name | Value | Use |
|---|---|---|
| `ambient` | 7 s ease-in-out loop, scale 1 → 1.04, y −3 | idle pearl |
| `inhale` / `exhale` | 4 s / 6 s, `.easeInOut` | breathing pearl, ring |
| `snap` | spring(response 0.5, damping 0.85) | pearl returning from a drag |
| `press` | 0.12 s | pill press |
| `sheen` | 14 s linear rotation | pearl iridescent overlay |

Reduce Motion: no ambient, no sheen, breathing becomes a static pearl plus a counting label; drag still works
but the return is instant. Sensory mode (existing setting): same as Reduce Motion, plus no sound by default.

---

## 3. Components

| Component | Notes |
|---|---|
| `PearlView(size:, state:)` | iOS 26 `MeshGradient` body + radial highlight + `.visualEffect` sheen; states `idle`, `inhale`, `exhale`, `dragging`, `hot`. Accessibility: element "Perła", hint per screen, custom actions "Oddychaj", "Otwórz cel…". |
| `OrbitView(targets:)` | Pearl in the centre, 4 `OrbitTarget`s on a dashed circle (radius 112 at default size). Drag the pearl: target within 80 pt becomes `hot`, title above changes to the target's preview ("Oddech · 2 min"), hint "Puść, żeby zacząć"; release on target = open, elsewhere = spring back. Tap a target = open. Haptic `.selection` on hot change, `.success` on open. |
| `OrbitTarget` | 52 pt white circle, Solar Bold Duotone icon in `accentInk`, label 14 pt below. 64 pt hit area. |
| `OrbitListFallback` | Used when Dynamic Type ≥ accessibilityMedium or VoiceOver is on: small pearl, big pill, then the 4 targets as an editorial list with icons. |
| `PrimaryPill` / `GhostPill` / `DangerPill` | 56 pt min height (64 at AX), full width, label + optional trailing arrow. |
| `SOSPill` | Outline `danger`, "SOS" + Solar `danger-circle`, 32 pt visual / 44 pt hit; VoiceOver "Potrzebuję pilnej pomocy". Top-right of every primary screen; identifier keeps `nav.inDanger` / `home.inDanger`. |
| `ScreenHeader(title:, kicker:)` | kicker in `caption` `ink2` above `display` title. |
| `EditorialList` / `EditorialRow` | numeral or date column (`accentInk` 15 pt or `numeral` 24 pt), title `listItem`, trailing metadata `caption`, optional chevron/star. Thin separators, no cards. |
| `SegmentedPill` | `bg2` track, white selected thumb. |
| `CheckInWheel` | Circle pad (B): angle = emotion family (Złość, Lęk, Smutek, Spokój, + Radość, Wstyd as 6 sectors), distance = intensity 0–10; knob is a small pearl. Arrow keys / VoiceOver adjustable action move it. Below: live label "Złość · 7 z 10", chips for finer words, `PrimaryPill` "Zapisz". |
| `BreathRing` | progress ring around a 92 pt pearl on the stage background; phase word inside. |
| `StageBackground` | `stageFrom` → `stageTo` 170° gradient. Exercises and Emergency only. |
| `TabBar` | native `TabView`, tint `accentInk`, Solar icons (Linear / Bold Duotone selected). |
| `IllustrationView` | 3–5 soft 3D (3dicons) + flat drawn illustrations for empty states and onboarding; never on Start. |

Icons: Solar SVGs exported from `@iconify-json/solar` into `Assets.xcassets` as template symbols. Credit in About:
"Solar Icon Set by 480 Design, CC BY 4.0".

---

## 4. Screens

### 4.1 Start (tab 1)
Top bar: "Steady" wordmark (Pally 19, `accentInk`), `SOSPill`. Greeting 17 `ink2` ("Dobry wieczór, Maks" — name
optional). `homeTitle` "Co robimy?". `OrbitView` with targets **Oddech** (opens the favourite or slow exhale),
**Check-in**, **Plan** (Safety plan), **Zestaw**. Hint 15 "Przeciągnij perłę do celu albo dotknij ikony".
`PrimaryPill` "Muszę się uspokoić →" starts Emergency Mode (identifier `home.emergency`). Safety-plan nudge, when
due, replaces the hint line with a one-line link. Large text / VoiceOver: `OrbitListFallback`.

### 4.2 Check-in (sheet from Start)
Kicker "Szybki check-in", `title` "Jak mocno to czujesz?", `CheckInWheel`, chips, "Zapisz". Saves a
`JournalEntry` with `emotion` + `intensity` only (no schema change). After saving: one line "Zapisane" and a
suggestion pill ("Spróbuj: Wolny wydech · 2 min") when intensity ≥ 6.

### 4.3 Exercise player
`StageBackground`; top: close (left), `SOSPill` (right). Kicker = exercise name. `BreathRing` with pearl and phase
word (breathing), or giant countdown numeral (timed steps). Footer: "Oddech 2 z 5 · zostało ok. 1 min", pause and
sound buttons (52 pt). Haptic tick at each phase change. Sound cues per §6.

### 4.4 Zestaw (tab 2)
`ScreenHeader("Zestaw")`, `SegmentedPill` Moje | Wszystkie, `EditorialList` numbered 01…, title, duration, star
for favourites. "Wszystkie" groups by category with text sub-headers (Oddech, Ciało, Uwaga, Uziemienie,
Myślenie, Plany). If-then plans appear as rows with metadata "plan".

### 4.5 Dziennik (tab 3)
Kicker = month, `display` "Dziennik". Rows: date `numeral` 24, emotion (Pally 16) + intensity change in
`accentInk` ("7 → 3"), one-line note. `GhostPill` "+ Nowy wpis" at the bottom. Triggers live inside an entry.

### 4.6 Przegląd (tab 4)
Kicker "Ostatnie 7 dni", `display` "Przegląd", one `statement` sentence with the key number highlighted by an
`accent` underline bar, weekday bars (`accent`), one caption with the pattern. No streaks, no scores.

### 4.7 Ustawienia (tab 5)
`display` title; editorial rows: Język, Dźwięki, Wibracje, Tryb przeciążenia, Blokada aplikacji, Moje dane,
O aplikacji (credits, widget group line, version).

### 4.8 Mój plan (from Start)
Kicker "Na naprawdę trudne chwile", `display` "Mój plan", 7 numbered rows → each opens an editor. Existing
`CrisisPlan` fields.

### 4.9 Emergency Mode
Restyle only: `StageBackground`, "Krok n z 4" centred, `display` question, stacked pills at the bottom. Danger
answer uses `DangerPill`. All identifiers, reducer events and copy keys stay (UI tests depend on them).

### 4.10 Onboarding (3 screens)
1 pearl + "Cześć. Jestem Steady." + promise line + "Zaczynamy"; 2 "Jak to działa" (hold / drag the pearl, with a
live mini demo and a button alternative); 3 privacy + no-diagnosis statement (existing content). Page dots.

### 4.11 App icon
Cream field, single pearl with honey glow, no text. Exported 1024 px from the same gradient values.

### 4.12 Widgets
Quick Calm (small): `stage` gradient, small pearl, "Muszę się uspokoić". My Toolkit (medium): cream, 3 editorial
rows of favourites. Fonts: widgets use the same bundled fonts.

---

## 5. Accessibility

- Dynamic Type everywhere; Start switches to `OrbitListFallback` at AX sizes; no truncation of Polish strings.
- VoiceOver: pearl and targets are separate elements with actions; drag never required.
- Reduce Motion and sensory mode as in §2.4. Haptics and sound respect existing settings.
- Contrast: §2.1 table enforced by tests. No colour-only meaning (intensity always also as a number).
- Touch targets ≥ 44 pt; pills ≥ 56 pt.

## 6. Sound

Bundled AAC, ≤ 300 KB each, offline: breath-in and breath-out cues, singing bowl (start/end), completion tone,
3 ambient loops (rain, soft wind, brown noise). Default on, volume follows the system; off in sensory mode.
Sources: Pixabay / Freesound CC0 candidates in `/mnt/project-files/redesign/assets-research.md`; Maks downloads
the final picks.

## 7. Localization

Polish default, English second. New keys only for new strings; existing keys reused where the meaning is the same
(UI tests read English labels). Warm informal "ty" in Polish.

## 8. Implementation phases

| Phase | Scope | Proof |
|---|---|---|
| S3-1 | iOS 26 minimum, token generator, fonts fetched by CI, Solar asset export, new contrast tests | CI green, gallery preview |
| S3-2 | Start: `PearlView`, `OrbitView`, fallback list, SOS pill | .ipa on Maks's phone |
| S3-3 | Editorial screens: Zestaw, Dziennik, Przegląd, Ustawienia, Mój plan | .ipa |
| S3-4 | Check-in wheel, exercise player stage, sounds | .ipa |
| S3-5 | Emergency restyle, onboarding, app icon | .ipa, all UI tests green |
| S3-6 | Widgets restyle, final QA screenshots | .ipa |
