# Steady — Repository audit (refreshed for Steady 3)

Refreshed: 2026-12-20, branch `claude/steady-3-discovery` at `8883412`. The first audit (Phase 0, 2026-12-19, `main` at `9398b60`) is superseded; this file keeps what is still true and corrects what changed during redesign phases 0–7.5.

Method: static reading of the source. No Mac in the audit environment, nothing was compiled or run. Every claim cites a file; anything not checked is marked **not verified**. Companion docs: `docs/redesign/plan-steady-3.md` (section 16 lists this audit's scope), `docs/redesign/02a-reference-analysis.md`, `docs/redesign/PROGRESS.md`, `docs/redesign/HANDOFF.md`, `docs/redesign/archive/01-design-specification-steady2.md` (the Steady 2 spec, archived).

## 1. Repository at a glance

| Item | Value | Source |
|---|---|---|
| Project generator | XcodeGen; `Steady.xcodeproj` is generated in CI, not committed | `project.yml` |
| Targets | `Steady` (app), `SteadyWidgets` (WidgetKit extension, new), `SteadyTests` (unit, Swift Testing), `SteadyUITests` (XCTest UI) | `project.yml` |
| Deployment target | **iOS 17.0**, iPhone only (`TARGETED_DEVICE_FAMILY: "1"`), portrait only | `project.yml` |
| Swift | `SWIFT_VERSION 5.0`, `SWIFT_STRICT_CONCURRENCY minimal` | `project.yml` |
| Bundle ids | `com.maksbankai.steady`, `.widgets`, `.tests`, `.uitests` | `project.yml` |
| App Group | `group.com.maksbankai.steady` on app and widget (new) | `project.yml`, `Steady/Steady.entitlements`, `SteadyWidgets/SteadyWidgets.entitlements` |
| URL scheme | `steady://` (`CFBundleURLTypes`) | `project.yml` |
| Source size | ~11.5k lines of Swift in ~60 files (`find`/`cat`/`wc`) | repo |
| Previews | 4 `#Preview` blocks, all in the component gallery (Light, Dark, AX5, long Polish strings) | `Steady/DesignSystem/Components/Gallery/ComponentGallery.swift` |
| Fonts | System only (SF, `.rounded` design for display and numbers). No bundled font files | `Steady/DesignSystem/Tokens/Typography.swift`, `find *.ttf *.otf` empty |
| Assets | `Steady/Resources/Assets.xcassets` (AppIcon, AccentColor). Colours are in code, not colour sets | `Steady/Resources/` |
| Signing / CI | No team. CI on `macos-26`, Xcode 26.6: unit + UI tests, simulator `.app`, unsigned device `.ipa` (ad-hoc signed with entitlements so SideStore sees the App Group), rolling `latest` release | `.github/workflows/ios.yml` |
| Last CI-verified state | Phase 6 (`e48b445`): 127 unit + 22 UI green (`PROGRESS.md`). Phases 7, 7.5 and the later commits: **not verified** here (PROGRESS table still says "pending") |

## 2. Architecture

- **Entry:** `SteadyApp` builds one `AppEnvironment` (`@Observable` service container: model container, `AppRouter`, `AppLock`, haptics, speech, crisis directory, launch config) and injects it with `.environment(env)` and `.modelContainer(env.container)` (`Steady/App/SteadyApp.swift`, `AppEnvironment.swift`).
- **RootView** (`SteadyApp.swift`): `ZStack` of Onboarding **or** `MainTabView`, then the `LockedView` overlay while the app lock is on, then `PrivacyCover` when the scene is not active (skipped in UI tests). It is the **only** place that presents Emergency and Crisis (`.fullScreenCover(item: env.router.cover)`), and the only `onOpenURL` handler.
- **Layers:** `Steady/Core/Engine` (pure logic, no SwiftUI: `EmergencyFlow`, `RecommendationEngine`, `ExerciseCatalog`, `BreathingPattern`), `Core/Persistence` (SwiftData + `SessionRecorder`), `Core/Safety` (`CrisisDirectory`, `CrisisResolver`), `Core/Feedback` (haptics, speech), `Core/Localization` (`L10n`), `DesignSystem` (tokens + components), `Features/*` (views; one view model, `EmergencyViewModel`), `Shared/` (compiled into app **and** widget), `SteadyWidgets/`.
- **Emergency flow** is a pure reducer `EmergencyFlow.send(_:) -> [EmergencyEffect]` (`Core/Engine/EmergencyFlow.swift`). `EmergencyViewModel` applies effects; `SessionRecorder` writes to SwiftData. Restyling views does not require touching the reducer.
- **Design system (new since the first audit):**
  - `Shared/Colors.swift`: `ThemeHex` light/dark (+ Increase Contrast overrides), `Palette`, `Color.steady.*`. Palette is **"Słoneczny poranek"**: `backgroundPrimary #FFFBF0`, `surfacePrimary #FFFFFF`, `textPrimary #2B2416`, `accentPrimary #FFD866` (surface only), `accentFill #FFC93C` with `onAccentFill #2B2416`, `accentStrong #8A5A00` (text, icons, tints), `accentWarm` clay, `danger #B3261E` used only for danger (Maks chose option 4 on 2026-12-20). Dark values exist for every token even though Steady 3 is light-first.
  - `Shared/Spacing.swift`; `DesignSystem/Tokens/{Typography,Shapes,Shadows,Animation}.swift` (`TextRole` Dynamic Type styles, no fixed sizes; motion helper honours Reduce Motion and sensory mode).
  - `DesignSystem/Components/{Buttons,Cards,Feedback,Indicators,Inputs,Navigation,Gallery}` (about 134 lines per file group; exact component list not enumerated here).
  - `SteadyTests/DesignTokenContrastTests.swift` pins WCAG AA for the text/fill pairs in `Palette` (3 tests; a new palette needs these updated).
- **Typography reality:** all roles use system text styles (`.largeTitle`, `.headline` …) with `design: .rounded` only for `display` and `number`. Anything custom (Fontshare etc.) would be new work and does not scale with Dynamic Type unless wrapped (e.g. `Font.custom(_:size:relativeTo:)`). Polish diacritics must be checked per font. **Not verified** for any candidate font.

## 3. Navigation (current)

- **Five tabs** in `Steady/App/Navigation/MainTabView.swift`: Home, Toolkit, Journal, Insights, Settings. Classic `TabView(selection:)` + `.tabItem` (no iOS 18 `Tab` API). Selected tab persists via `@SceneStorage("steady.selectedTab")`.
- **State:** `AppRouter` (`AppRouter.swift`): `selectedTab`, `homePath: [HomeRoute]` (`.safety`), `toolkitPath: [ToolkitRoute]` (`.exercise(ExerciseID)`), `toolkitSegment` (`.mine` / `.library`), `cover: RootCover?` (`.emergency(vm)` / `.crisis(showPersonal:)`), `pendingLink`.
- Exercise library is **inside** the Toolkit tab (segmented "Mine / All exercises", identifier `toolkit.segment`); Safety is a pushed screen from a Home card (`home.safety`), also reachable by deep link.
- **Always-visible danger access:** `persistentDangerAccess()` puts a danger capsule (`nav.inDanger`) in the navigation bar of Toolkit, Journal, Insights, Settings; Home has its own (`home.inDanger`, `DangerToolbarItem`). A UI test checks it is reachable from every tab (`NavigationUITests.test16`).
- **Home** (`Features/Home/HomeView.swift`, ~212 lines): hero "emergency" card (`home.emergency`), Safety card (`home.safety`), a suggestion card (`home.suggestion`), exercises entry (`home.exercises`), a nudge (`home.nudge`). Phase 7.5 simplified it and made the SOS a small pill.
- **Screens (Features/):** Home; Emergency (`EmergencyFlowView`, `StageViews` with the stage views); Exercises (library, detail, player, runner); Toolkit; Journal (list, editor, triggers); Stats; Safety (`SafetyView`, plan editor, trusted contacts) and `CrisisViews` (crisis content, screen, country picker); Settings; Onboarding; plus `LockedView` and `PrivacyCover` in `SteadyApp.swift`.
- **Deep links** (`DeepLink` in `AppRouter.swift`): `steady://emergency`, `steady://crisis`, `steady://safety`, `steady://exercise/<ExerciseID>`, `steady://home|toolkit|journal|insights|settings`. Unknown hosts or unknown exercise ids are **rejected** (init returns nil). `action(restricted:)`: Emergency and Crisis open immediately even when locked or in onboarding but **without personal data**; all other links wait (`pendingLink`) until unlocked and onboarding is done. Tested in `SteadyTests/DeepLinkTests.swift` (5).
- **Covers:** only RootView presents Emergency/Crisis, so covers cannot stack. Sheets (plan editor, journal editor, country picker, safety-plan editor) are still presented by their own screens.

## 4. Data and persistence

- **SwiftData, 9 `@Model` types**, all fields defaulted or optional (`Core/Persistence/Models/SessionModels.swift`, `UserModels.swift`): `EmergencySession` (cascade `StageResult`), `StageResult`, `ExerciseFeedback`, `UserProfile` (singleton, includes `onboardingCompleted`, `sensoryMode`, `storeHistory`, haptics and voice settings), `ToolkitItem` (favourites and if-then plans share one model via `kindRaw` = `favourite` | `ifThenPlan`), `JournalEntry`, `TriggerItem`, `CrisisPlan` (singleton), `TrustedContact`. List in `PersistenceController.modelTypes`.
- **Store:** `Application Support/Store/Steady.store`, `cloudKitDatabase: .none`; folder and every file (incl. `-wal`/`-shm`) at `FileProtectionType.complete`, excluded from backup, protection re-applied each time the scene becomes active (`PersistenceController.swift`, `AppEnvironment.sceneBecameActive`).
- **No `VersionedSchema` / migration plan.** Only SwiftData lightweight migration. Any model change in Steady 3 needs a migration decision first.
- **UserDefaults** holds only `appLanguage` (`LanguageStore`, `L10n.swift`) and `appLockEnabled` (`AppLock.swift`). All other settings live in `UserProfile`. `PrivacyInfo.xcprivacy` declares UserDefaults API use, no tracking, no collected data.
- "History storage" off (`UserProfile.storeHistory`): `SessionRecorder` skips stage results and ratings. "Delete all data" erases rows (keeps a reset profile), clears the UserDefaults domain, keeps the chosen language, turns the lock off, refreshes widgets (`AppEnvironment.deleteAllData`).
- **Exercise ids:** 26 stable string-raw `ExerciseID` cases, stored raw. `ExerciseCatalog.exercise(_:)` falls back to `all[0]` for an unknown id (`ExerciseCatalog.swift:23`); the deep link parser guards against this by validating ids first.
- **Store failure** falls back to an in-memory store with a warning (`AppEnvironment`); **not re-checked** in this refresh.

## 5. Widgets (new since the first audit)

- **Extension** `SteadyWidgets/SteadyWidgets.swift` (142 lines), two static widgets: `QuickCalm` (`.systemSmall`, tap opens `steady://emergency`) and `MyToolkit` (`.systemMedium`: calm button, up to 3 favourite exercises via `steady://exercise/<id>`, "open toolkit" via `steady://toolkit`). **No** Lock Screen accessory families, no configurable widgets, no interactive intents, no Live Activity yet.
- **Data path:** the app writes `widget-snapshot.json` into the App Group container (`Steady/App/WidgetSnapshotWriter.swift`, `Shared/WidgetSnapshot.swift`) with `.completeFileProtectionUntilFirstUserAuthentication`. Written on launch/refresh, on background and after delete-all (`AppEnvironment.refreshWidgets`), skipped in UI and unit tests. The extension never opens the SwiftData store.
- **Snapshot privacy:** the snapshot contains only `version`, `languageCode`, five UI strings (already localised in the in-app language), and up to 3 shortcuts `{exercise id, exercise title, SF Symbol name}`. No journal text, triggers, intensity, plans, contacts, or session history (`WidgetSnapshot` doc comment; `SteadyTests/WidgetSnapshotTests.swift`, 5 tests).
- **App Group resolution under sideloading** (`WidgetShared.resolvedAppGroup`, `Shared/WidgetSnapshot.swift`): tries the shipped group, then groups renamed by AltStore/SideStore (`ALTAppGroups` in Info.plist), then groups from `embedded.mobileprovision`. This was the fix for "widgets visible but favourite exercises do not appear" (commit `09ad65b`). **Whether it works on Maks's phone is not verified here** (needs a device).
- **Known gap:** favourites are pushed to the widget only when `refreshWidgets()` runs (launch, backgrounding, delete-all). Toggling a favourite in-app does not call it directly (grep shows four call sites, all in `AppEnvironment`); the widget therefore updates after the app goes to background. Intended or not: **not verified**.
- Icons in the widget use SF Symbols named in the snapshot. Any non-SF icon set (Solar, 3D icons) would need to be added to the widget target's assets as well.

## 6. Localization

- `Steady/Resources/Localizable.xcstrings`: **739 keys**, source `en`, every key has `en` and `pl` (counted with a script). All UI text goes through `L10n.tr` / `L10n.f` (`Core/Localization/L10n.swift`). In-app language switch (Polish default regardless of device language), re-renders live through `.environment(\.locale, …)` in `RootView`. `CFBundleLocalizations: [pl, en]`, `developmentLanguage: pl`.
- `crisis_resources.json` carries its own Polish labels (`labelPl`, `namePl`, `notePl`) outside the catalog.
- Widgets get their strings from the snapshot (language chosen in-app), not from the catalog; the widget target does not compile the string catalog.
- Polish words are long: the gallery has a "Long Polish strings" preview. Any new copy needs both languages; keys are the contract for UI tests (see section 9).

## 7. Accessibility and sensory settings

- `accessibilityReduceMotion` is read in `DesignSystem/Tokens/Animation.swift` (motion helper, also checks sensory mode) and `ExercisePlayerView.swift`. Elsewhere SwiftUI animations are not individually gated. **Not verified** across every screen.
- Sensory mode (`UserProfile.sensoryMode`) disables breathing haptics and voice (`AppEnvironment.applyFeedbackSettings`) and is injected as `\.sensoryMode`.
- Dynamic Type: text roles use system styles only. AX5 and VoiceOver on a simulator: **not verified**.
- Increase Contrast overrides exist for `textSecondary` and `border` (`Colors.swift`).

## 8. Tests and CI

- **Unit (Swift Testing)** in `SteadyTests/`: EmergencyFlow 31, RecommendationEngine 21, CrisisResolver 15, Localization 14, Persistence 9, DeepLink 5, WidgetSnapshot 5, DesignTokenContrast 3 (counted `@Test` = 103; PROGRESS reports 127 because some tests are parameterised).
- **UI (XCTest)** in `SteadyUITests/`: EmergencyScenario 15, Localization 2, Navigation 2, OnboardingNoDiagnosis 3 = 22. They launch with `-uiTesting -appLanguage en` and drive screens by accessibility identifiers (helpers in `Support/UITestHelpers.swift`).
- **Debug launch arguments** (`Steady/App/LaunchConfig.swift`): `-uiTesting -resetData -showOnboarding -skipOnboarding -profile -duration -breathing -region -seed -timeScale -autoAdvance`. UI tests run with animations disabled and `timeScale 20`. `TestSeeder.swift` seeds data.
- **CI** (`.github/workflows/ios.yml`): `test` (xcodegen, offline guard `Scripts/check-no-network.sh`, simulator picked by `Scripts/pick-simulator.sh`, unit then UI tests, xcresult upload), `simulator-app`, `device-ipa`, `publish-latest-ipa`. Concurrency cancels in-progress runs per ref, so a newer push cancels an older run (the earlier "cancelled main run" mystery is probably this; **not verified**).
- No screenshot tests yet; no Mac for visual checks.

## 9. What Steady 3 must preserve

1. **Data models and store.** The 9 `@Model` types and their field names (`Core/Persistence/Models/*`), store path `Application Support/Store/Steady.store`, `cloudKitDatabase: .none`, `.complete` file protection and backup exclusion, "delete all data" semantics, `storeHistory` behaviour. No migration plan exists, so adding or renaming a stored property is a real risk; if the redesign needs new data, plan a `VersionedSchema` first. `UserDefaults` keys `appLanguage` and `appLockEnabled` must keep working.
2. **Exercise ids** (26 `ExerciseID` raw values): used in `ToolkitItem`, `ExerciseFeedback`, widget snapshot and `steady://exercise/<id>`.
3. **Deep links** and their security semantics: the `DeepLink` set above, rejection of unknown input, Emergency/Crisis immediately available but **without personal data** when locked or in onboarding, other links deferred. The widget builds these URLs in `WidgetLinks` (`SteadyWidgets.swift`); the URL scheme in `project.yml` stays.
4. **Emergency Mode flow:** the `EmergencyFlow` reducer and its effects are untouched by visual work (31 tests). The one-owner rule (RootView presents the covers) and the danger access on every tab. Identifiers that the 22 UI tests use (non-exhaustive, extracted from `SteadyUITests`): `home.emergency`, `home.inDanger`, `home.exercises`, `home.safety`, `nav.inDanger`, `stage.pause|resume|skip|exit|inDanger`, `exit.confirm`, `danger.yes|no|notSure|question`, `intensity.8`, `intensity.continue`, `understand.label.angry|hurt`, `understand.reframe.0`, `provoked.yes`, `distance.stepAway`, `regulate.exercise|dizzy|notBreathing|madeWorse|expectation|breatheNormallyNotice`, `refocus.exercise`, `interrupt.next`, `keepGoing.yes|no`, `choose.okForNow|plan.0|safetyPlanCard|textSupport|timeOut|timeOutCaveat`, `alternative.option.0|stop`, `feedback.helped|neutral|worse|urge.yes`, `exercise.done`, `done.home|inDanger|saveNote|noteSaved`, `journal.note|save`, `crisis.emergency.call|line.call.0|findAHelpline|back|close`, `safety.inDanger`, `lock.emergency|inDanger|unlock`, `onboarding.continue|skip|emergency|consent.none|consent.save|profile.preferNotToSay`, `settings.language.en`, `toolkit.segment`, `stats.stoppedEarly|urge.yes`. Also the known gotcha: a container's identifier is copied to its children unless `.accessibilityElement(children: .contain)` is used. Tab order is relied on by `UITestHelpers.openTab(_:)` (index-based): **not re-verified** which order it expects, but it matches the current five tabs.
5. **Crisis directory:** `Resources/crisis_resources.json` (schema/data versions, 19 countries, fallback `112`, per-entry `verified|directory|unverified|paused` status), `CrisisResolver` (region override, then locale), and the rules that Crisis shows emergency number first and never hides behind navigation. `CrisisResolverTests` (15) and UI tests assert numbers per region (999, 911, 112).
6. **App lock:** `AppLock` (Face ID/passcode, 60 s grace, default off), `LockedView` keeps Emergency and Crisis one tap away, `PrivacyCover` hides content in the app switcher, `NSFaceIDUsageDescription`.
7. **Localization keys:** all 739 `en`+`pl` keys; renamed or removed keys break UI tests (they match English labels with `-appLanguage en`) and `LocalizationTests`. New copy must be added in both languages. Warm "ty" tone for Polish is a product decision (Maks, 2026-12-20); existing strings were reviewed in `docs/l10n-review-pl.md`.
8. **Widget snapshot privacy:** only ids, titles, symbol names and UI strings in the App Group, `completeUntilFirstUserAuthentication`; never journal, triggers, intensity, plans, contacts or history. The extension must not read the SwiftData store. Keep `WidgetShared.resolvedAppGroup` (sideload group renaming) and the `codesign --entitlements` step in CI.
9. **Offline:** no network code (`Scripts/check-no-network.sh` guards CI); no analytics, no tracking (`PrivacyInfo.xcprivacy`). New assets (sound, 3D art, icons, fonts) must be bundled, and their licences recorded.
10. **Contrast rule:** `accentPrimary` is never text; `accentStrong` for text/icons; `danger` red only for danger. `DesignTokenContrastTests` enforces pairs.

## 10. Constraints and risks for the redesign

- **No Mac, CI-only builds** (~20–40 min per round). Screenshots can only come from CI attachments or Maks's device. A blind-compiled SwiftUI shader or `MeshGradient` costs a full CI cycle per mistake.
- **HTML mockups must match SwiftUI** (Maks, 2026-12-20): the token files (`Shared/Colors.swift`, `Spacing.swift`, `Typography.swift`, `Shapes.swift`) are the source of truth for the mockups.
- **Sideloading:** the app is installed with a free-account re-signing tool; App Groups depend on that tool. Widgets and any new extension (e.g. Live Activity, Control widget) share this risk.
- **No migration plan** (section 4), so data-model ideas ("mood check-in", "quick check-in") must be reviewed against SwiftData first.
- **Dark mode:** tokens exist but every Steady 3 screen is light-first (Maks, 2026-12-20: "only light for now"). Dark values are untested against new colours.
- **Fonts:** none bundled; Fontshare candidates must cover Polish diacritics, be wired through Dynamic Type, and be added to both targets if used in widgets. Not verified.
- **Previews:** only the gallery has `#Preview`; screens cannot be previewed in Xcode without wiring `AppEnvironment` and a model container.

## 11. Notes for raising the minimum iOS to 26

Maks stated the target is iOS 26+ (2026-12-20). Findings from reading the repo:

**Config changes (small):**
- `project.yml`: `options.deploymentTarget.iOS: "17.0"` → `"26.0"`. It is the only deployment-target setting (no per-target override, no `IPHONEOS_DEPLOYMENT_TARGET`).
- `README.md` line "The minimum deployment target is iOS 17.0" and `docs/05-technical-architecture.md` (lines naming "iOS 17+", the `#available(iOS 18, *)` snippet around line 1072), `docs/HANDOFF.md` ("iOS 17 has no simulator on the runners"), `docs/03-PRD.md` NFR-50 and `docs/04-UX-spec.md` header: text updates only.
- `.github/workflows/ios.yml`: **no change required.** CI already uses `macos-26`, Xcode 26.6 and a simulator picked as the newest runtime not newer than the SDK (`Scripts/pick-simulator.sh`), i.e. tests already run on iOS 26.x, never on 17 (the architecture doc says so, line ~36). The compile-time check against 17.0 disappears, which is fine.
- `device-ipa` job: unchanged (`-sdk iphoneos`, unsigned, ad-hoc `codesign`). The sideloading tool must support installing an iOS 26 minimum; this is only a problem if Maks's phone runs older iOS (**not verified**; he said 26+).
- Widget target inherits the same deployment target; no separate setting.

**Dead `#available` checks:** none. A grep over `Steady`, `Shared`, `SteadyWidgets` and `Scripts` finds **no** `#available`, `@available` or `#unavailable` in any Swift file. The `#available(iOS 18, *)` in `docs/05-technical-architecture.md` is an unused code snippet in the doc, not code. Nothing to delete.

**APIs the app currently avoids because of 17.0 and can now adopt:**
- Liquid Glass (`.glassEffect`, `GlassEffectContainer`, glass button styles), minimized/bottom-accessory tab bar behaviours: iOS 26. With a native `TabView` rebuilt with Xcode 26 the bar already renders as Liquid Glass at runtime on iOS 26; custom `.background` on bars may fight it. Visual check needed.
- New `Tab(...)` API and `TabView` customisation (iOS 18), `MeshGradient` (18), `ScrollView` visual effects, zoom navigation transition (18), `@Entry` macro, Control Center controls (18), `SwiftData` improvements (`#Index`, history, 18), `Observations` (26). None is required, none exists in the repo today.
- Widgets: `AppIntentConfiguration`/interactive widgets work from 17 already; iOS 26 adds `WidgetKit` Liquid Glass styling (`widgetAccentedRenderingMode`, `containerBackground` handling). The current widgets use `containerBackground` colour fills; **not verified** how they render in iOS 26 clear/tinted modes.
- Custom shaders (`ShaderLibrary`, `.colorEffect`, `.layerEffect`) need iOS 17 and compile blind: provide a static Reduce Motion fallback.

**Risks specific to iOS 26-only:**
- `UIView.setAnimationsEnabled(false)` and other UI-test setup in `SteadyApp.swift` stay as they are; no API conflicts found.
- The existing `Label`+`.tabItem` tab bar and `.tint(Color.steady.accentStrong)` will pick up the new system appearance; the persistent danger capsule in navigation bars (`DangerToolbarItem`) may be rendered inside a glass bar button background. Both are **not verified** (no simulator).
- Swift 5 mode and `SWIFT_STRICT_CONCURRENCY minimal` can stay; raising the OS floor does not require Swift 6.
- Simulator-only differences: CI already runs on iOS 26 simulators, so "works in CI" already means "works on 26".

## 12. Findings from the first audit: status

| # | Finding | Status |
|---|---|---|
| 1 | Deep link bypassed app lock and showed personal data | **Fixed.** `DeepLink.action(restricted:)`; `LockedView` and links use `includePersonal: false`; tests in `DeepLinkTests` |
| 2 | Crisis from Safety without environment | **Fixed by design.** Crisis is presented only by RootView with `.environment(env)` and `.modelContainer` |
| 3 | Deep link during onboarding does nothing | **Changed.** Emergency/Crisis open (without personal data); other links wait and apply after onboarding (`pendingLink`) |
| 4 | Store failure falls back to in-memory silently | Unchanged (not re-checked) |
| 5 | `ExerciseCatalog.exercise(_:)` falls back to `all[0]` | Unchanged in the catalog; mitigated because `DeepLink` validates ids, and widget ids come from the app |
| 6 | `SessionRecorder.save` swallows errors while locked | Unchanged (not re-checked) |
| 7 | No schema versioning | Unchanged (section 4) |
| – | Five tabs vs sections not placed | **Resolved:** Library inside Toolkit, Safety as a Home card |
| – | Palette `#6D9990` fails AA | **Resolved:** replaced by "Słoneczny poranek"; contrast tests added |
| – | Style split (`Form`/`List` vs custom) | Reduced by Phase 5 (all screens on the design system); whether any screen still uses plain `Form`/`List` styling is **not verified** in this refresh |

## 13. Not verified

- Rendering of any screen, AX5, VoiceOver, Liquid Glass behaviour (no simulator here).
- CI result of Phase 7, 7.5 and later commits (PROGRESS table is stale at "pending").
- Whether widgets show favourites on Maks's device after the `resolvedAppGroup` fix.
- Whether toggling a favourite refreshes the widget without leaving the app.
- Whether sensory mode reduces every animation or only the ones using the motion helper.
- Exact component inventory of `DesignSystem/Components` and whether any screen still uses stock `Form`/`List`.
- Candidate fonts (Polish glyph coverage, licences) and the icon licence for Solar (CC BY, per the Steady 3 discussion, not checked).
