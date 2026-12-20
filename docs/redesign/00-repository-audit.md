# Steady 2.0 — Phase 0: Repository audit

Date: 2026-12-19. Branch audited: `main` at `9398b60`. Method: static reading of the source (no Mac in the audit environment, nothing was compiled). Every claim below cites a file; anything not checked is marked **not verified**.

## 1. Repository at a glance

| Item | Value | Source |
|---|---|---|
| Project generator | XcodeGen (`Steady.xcodeproj` is generated, not committed) | `project.yml` |
| Targets | `Steady` (app), `SteadyTests` (unit, Swift Testing), `SteadyUITests` (XCTest UI) | `project.yml` |
| Extensions | **None** (no widget, intents or Live Activity target) | `project.yml` |
| Deployment target | **iOS 17.0**, iPhone only, portrait only | `project.yml` |
| Swift | `SWIFT_VERSION 5.0`, `SWIFT_STRICT_CONCURRENCY minimal` | `project.yml` |
| Bundle id | `com.maksbankai.steady` (placeholder per HANDOFF) | `project.yml` |
| Signing | No team. Simulator ad-hoc; device `.ipa` built unsigned | `project.yml`, `ios.yml` |
| Entitlements / App Groups | **None** (no `.entitlements` file) | repo tree |
| URL scheme | `steady://emergency` | `project.yml`, `SteadyApp.swift:62` |
| Source size | 45 Swift files, ~9.3k lines; features ~4k lines | `wc` |
| Assets | `AppIcon` (single 1024 png), `AccentColor`. No colour sets | `Assets.xcassets` |
| SwiftUI previews | **0** `#Preview` blocks in the codebase | grep |
| CI | GitHub Actions `macos-26`, Xcode 26.6 (fallback newest): unit + UI tests, simulator `.app`, unsigned device `.ipa` | `.github/workflows/ios.yml` |
| Last CI | `9398b60` green on `feat/unsigned-ipa` (2026-12-16). The `main` run of the same commit was **cancelled**, not failed | Actions API |

## 2. Architecture

- **App entry** `SteadyApp` creates one `AppEnvironment` (`@Observable` service container) and injects it with `.environment(env)` + `.modelContainer(env.container)` (`SteadyApp.swift:20-28`).
- **RootView** is a `ZStack`: Onboarding *or* Home, then `LockedView` overlay when app lock is on, then `PrivacyCover` when the scene is not active (`SteadyApp.swift:32-68`).
- **Layers:** `Core/Engine` (pure logic, no SwiftUI), `Core/Persistence` (SwiftData), `Core/Safety` (crisis directory), `Core/Feedback` (haptics, speech), `Core/Localization`, `DesignSystem`, `Features/*` (views + one view model for Emergency).
- **Emergency flow** is a pure reducer `EmergencyFlow.send(_:) -> [EmergencyEffect]` (`Core/Engine/EmergencyFlow.swift:187`); `EmergencyViewModel` applies effects; `SessionRecorder` writes them to SwiftData. This separation is good for the redesign: views can be restyled without touching safety logic.

## 3. Navigation (current)

- One `NavigationStack(path:)` on Home with `HomeDestination` = `exercises, toolkit, journal, stats, settings, safety` (`HomeView.swift:5, 31, 113`). No `TabView`, no `SceneStorage`, no state restoration.
- **Full-screen covers:** Emergency flow, Crisis screen, exercise session. Presented from Home, LockedView, Onboarding, Safety, Exercise detail, and from inside the flow (`StageViews.swift:653`).
- **Sheets:** plan editor, journal editor, country picker, safety-plan editor.
- **Deep link:** `steady://emergency` sets `env.emergencyRequested`; `HomeView` observes it and starts the flow (`HomeView.swift:127-138`). No other routes.
- **Screens (35 view structs):** Home; Emergency flow + 12 stage views; Exercise library/row/detail/session/player (+ breathing pacer, pulse counting, steps); Toolkit + PlanEditor; Journal list/row/editor + Triggers; Stats; Safety + SafetyPlanEditor + TrustedContacts; Crisis content/screen + CountryPicker; Settings; Onboarding; LockedView; PrivacyCover.
- **Style split:** Journal, Toolkit, Settings, Safety editors and Library use `Form`/`List` with grouped sections; Home, Emergency, Crisis, Player use custom `ScrollView` layouts. This is the "inconsistency" the plan wants removed.

## 4. Data and persistence

- **SwiftData**, 9 `@Model` types, every field defaulted or optional: `EmergencySession` (+ cascade `StageResult`), `ExerciseFeedback`, `UserProfile`, `ToolkitItem` (favourites and if-then plans share one model via `kindRaw`), `JournalEntry`, `TriggerItem`, `CrisisPlan`, `TrustedContact` (`Persistence/Models/*`).
- Store at `Application Support/Store/Steady.store`, `cloudKitDatabase: .none`, folder and every file (incl. `-wal`/`-shm`) at `FileProtectionType.complete`, excluded from backup (`PersistenceController.swift:19-45`). Protection is re-applied on every scene-active.
- **No `VersionedSchema` / migration plan.** Lightweight migration only.
- **UserDefaults** holds only `appLanguage` and `appLockEnabled`. No `@AppStorage`. All other settings live in `UserProfile` (SwiftData).
- "History storage" switch = `UserProfile.storeHistory`; when off, `SessionRecorder` skips stage results and ratings.
- "Delete all data" deletes rows (keeps a reset profile), clears UserDefaults except language, turns lock off. Store files stay.
- **Exercise ids** are stable string-raw enum cases (26), stored raw. Good for widgets: a widget can reference an exercise by id without the database.

**Consequence for widgets:** a widget extension **cannot** read the main store: it is in the app's private container and under `.complete` protection (unreadable while the device is locked, which is exactly when Lock Screen widgets render). The plan's "small shared data layer" is therefore required, not optional: a tiny App Group file/`UserDefaults(suiteName:)` written by the app, containing only non-sensitive ids and titles, with weaker protection (`completeUntilFirstUserAuthentication`).

## 5. Design system (current)

- `DesignSystem/Tokens.swift` (47 lines): 12 colour tokens with light/dark hex pairs (`bgBase`, `bgSurface`, `bgSunken`, `textPrimary`, `textSecondary`, `calmPrimary`, `calmPrimaryText`, `calmSoft`, `accentWarm`, `dangerBg`, `dangerText`, `divider`); `Spacing` (4/8/16/24/32, margin 20); `Radius` (card 20, button 28). No typography, shadow, motion or shape tokens.
- `DesignSystem/Components.swift` (200 lines): `PrimaryButtonStyle`, `SecondaryButtonStyle`, `ChromeButtonStyle`, `ChipButton`, `InDangerButton`, `Card`, `ProgressDots`, `IntensityPicker`, `FlowRows`.
- Hardcoded visual values in feature views: ~23 literal sizes/radii/paddings (e.g. hero `cornerRadius: 32`, `minHeight: 300` in `HomeView.swift`). Small, easy to migrate.
- Colour tokens differ from the plan's palette (e.g. plan `accentPrimary #6D9990` vs current `calmPrimary #2F6F73`). The plan's `#6D9990` on white is ~3.3:1, below WCAG AA for text; it can only be a fill behind dark/large text. To resolve in Phase 1.

## 6. Localization

- `Localizable.xcstrings`: 709 keys, source `en`, every key has `en` + `pl`. All UI text goes through `L10n.tr` (in-app language switch, Polish default regardless of device language, re-renders live).
- Widgets: the extension will **not** see `LanguageStore`'s choice unless the language is written to the App Group too, and it needs its own string catalog (or a shared one added to both targets).

## 7. Accessibility and sensory settings

- `accessibilityReduceMotion` is read in `EmergencyFlowView` and `ExercisePlayerView` only.
- Sensory mode (`UserProfile.sensoryMode`) turns off haptics and voice (`AppEnvironment.swift:67-69`); whether it also reduces animation is **not verified**.
- Many `accessibilityIdentifier`s exist (UI tests depend on them — must be kept during the redesign). No automated accessibility audit; AX5 layouts **not verified** on a simulator.

## 8. Tests

- Unit (Swift Testing): EmergencyFlow 31, RecommendationEngine 21, CrisisResolver 15, Localization 14, Persistence 9 = **90**.
- UI (XCTest): EmergencyScenario 15, LocalizationUI 2, OnboardingNoDiagnosis 3 = **20**. They pin English with `-appLanguage en` and drive screens by identifiers.
- Launch args (`LaunchConfig.swift`, DEBUG): `-uiTesting -resetData -showOnboarding -skipOnboarding -profile -duration -breathing -region -seed -timeScale -autoAdvance`.
- Risk: redesign changes view hierarchy → identifiers and `accessibilityElement(children:)` must survive (known gotcha in project memory: a container's identifier is copied to children unless `.accessibilityElement(children: .contain)`).

## 9. Findings / bugs found during the audit

1. **Deep link bypasses app lock and shows personal data (real, confirmed in code).** `steady://emergency` → `HomeView.startEmergency()` → `EmergencyViewModel.make(... includePersonal: true default)`, presented as a `fullScreenCover` from Home, which covers the `LockedView` overlay (`HomeView.swift:127-138, 150`; `EmergencyViewModel.swift:66,78`). The lock screen's own button uses `includePersonal: false`. Today the URL is only reachable by typing it; once a widget uses it this becomes a privacy leak (if-then plans and favourites visible on a locked app). **Must be fixed before widgets (Phase 7).**
2. **Crisis screen from Safety without explicit environment (possible, not confirmed).** `SafetyView.swift:52-54` presents `CrisisScreen()` with no `.environment(env)` / `.modelContainer`, unlike every other call site. `CrisisContentView` and `CountryPickerView` require `@Environment(AppEnvironment.self)`. On iOS 17+ covers normally inherit the presenter's environment, so it probably works, but a missing `@Observable` environment object crashes at runtime, and no UI test opens Crisis from Safety. Fix in Phase 3 (make it consistent; cheap).
3. **Deep link during onboarding** is held until Home appears (`HomeView.onAppear`), i.e. a widget tap before onboarding is finished does nothing visible. Needs a decision in Phase 7.
4. Disk store failure silently falls back to in-memory with a warning (`AppEnvironment.swift:~34`); `fatalError` only if in-memory also fails.
5. `ExerciseCatalog.exercise(_:)` falls back to `all[0]` for an unknown id — a stale widget id would open the wrong exercise silently. Widget code must validate ids.
6. `SessionRecorder.save` swallows errors while the device is locked (`.complete` protection); relevant for Live Activity / intent-driven saves.
7. No schema versioning: fine while models are untouched; the redesign should not change models.

## 10. iOS version analysis

| Wanted feature | Min iOS | Fits 17.0? |
|---|---|---|
| `TabView` + `.tabItem` (5 tabs) | 13 | yes |
| New `Tab(...)` API, `.sidebarAdaptable` | 18 | guard / avoid |
| Tab bar minimize, Liquid Glass (`.glassEffect`, `GlassEffectContainer`) | 26 | `if #available(iOS 26, *)` only, purely decorative |
| `MeshGradient` | 18 | optional, guarded |
| `sensoryFeedback`, `scrollTransition`, `@Observable`, SwiftData | 17 | yes |
| Home Screen widgets (static) | 14 | yes |
| Configurable widget via `AppIntentConfiguration` | 17 | yes |
| Interactive widget buttons (`Button(intent:)`) | 17 | yes |
| Lock Screen `accessoryCircular/Rectangular/Inline` | 16 | yes |
| App Intents + `openAppWhenRun` / `OpenIntent` | 16 | yes |
| Live Activities (ActivityKit) | 16.1; buttons via intents 17 | yes |
| Control Center controls | 18 | out of scope |

**Recommendation: keep the minimum at iOS 17.0.** Everything essential (tabs, widgets, lock-screen accessories, configurable widgets, App Intents, Live Activities) works on 17. iOS 26 materials are cosmetic and go behind availability checks with a 17-compatible fallback. Revisit 17.4 only if SwiftData bugs appear (existing open decision in HANDOFF).

## 11. Constraints that shape the plan

- **No Mac.** Every build and test is a push to GitHub Actions (~20-40 min per round). "Manual visual inspection using the simulator" in Phase 9 is only possible via CI screenshots (a UI test that attaches screenshots to the `.xcresult`) or on Maks's device. Downloading Actions artifacts from this container is blocked, so screenshots must be checked another way (e.g. Maks downloads them, or they are committed/posted). **Not verified** which route works.
- **Widget extension + App Group need signing.** CI builds unsigned (fine for compile). Running widgets on a real phone needs the `.ipa` re-signed with an App Group and a second bundle id (`com.maksbankai.steady.widgets`). Whether Maks's sideloading tool / free Apple ID supports App Groups and an extra app id is **not verified** — must be checked before Phase 7, otherwise widgets will compile but not work on his phone.
- Accessibility identifiers used by 20 UI tests must survive the redesign.
- Safety logic (`EmergencyFlow`) is covered by 31 tests; the redesign must not touch the reducer.

## 12. Conflicts with the plan (need a call in Phase 1)

1. **Five tabs vs existing sections.** Plan tabs: Home, Toolkit, Journal, Insights, Settings. Not placed: **Exercise library** and **Safety (plan, contacts, crisis lines)**. Proposal: Library inside Toolkit (segmented "Mine / All exercises") and reachable from Home; Safety as a permanent Home card + Settings row, and the red "I'm in danger" button on Home and in every tab's top bar (never behind a tab).
2. **Palette contrast** (section 5): plan accent `#6D9990` fails AA for text; keep it as a surface colour and use `#416F68` (accentStrong) for text/buttons.
3. Plan says "Polish default, English supported" — already true; no change.
4. "Recent activity preview" on Home vs privacy: show only neutral counts or nothing when app lock is on.

## 13. Proposed implementation order (each step = one PR + green CI)

0. Audit (this document). ✅
1. Design spec + navigation architecture doc; decide the conflicts in §12.
2. Tokens (colour sets incl. dark, typography, spacing, radius, shadow, motion) + components + `#Preview` gallery. **Also fix finding 2.**
3. TabView shell keeping all existing routes and identifiers; single owner for Emergency/Crisis covers at root level (removes 6 duplicated cover sites).
4. Home.
5. Screen groups: Library/Detail/Player → Toolkit/PlanEditor → Journal/Triggers → Stats → Safety/Plan/Contacts → Settings → Onboarding/Lock.
6. Emergency Mode visuals only (reducer untouched; 31 + 15 tests must stay green).
7. Widget architecture: **fix finding 1 first**, App Group, shared snapshot, extension target in `project.yml`, deep-link router (`steady://emergency`, `steady://exercise/<id>`, `steady://toolkit`).
8. Widgets: Quick Calm, My Toolkit (configurable), Lock Screen accessories; Live Activity optional.
9. QA matrix with CI screenshot tests at default size and AX5, light/dark, pl/en.
10. Final report.

## 14. Not verified

- Actual rendering of any screen (no simulator here).
- AX5 / VoiceOver behaviour.
- Whether `SafetyView → CrisisScreen` actually crashes.
- Whether sensory mode reduces animations.
- Sideloading support for App Groups / extension bundle ids.
- Why the `main` CI run of `9398b60` was cancelled (same commit was green on its feature branch).
