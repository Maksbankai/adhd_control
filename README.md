# Steady Lab

> Steady with the pearl and mini activities. It installs next to the older app: its own name, bundle id `com.maksbankai.steady.lab`, `steadylab://` links and its own data. Plan: [docs/experimental/PLAN-MINI.md](docs/experimental/PLAN-MINI.md), design rules: [docs/redesign/05-design-specification.md](docs/redesign/05-design-specification.md), progress: [docs/experimental/PROGRESS.md](docs/experimental/PROGRESS.md).

Steady is an offline iOS app for moments of strong emotion, built for adults with ADHD and/or BPD traits. One large button on the first screen ("I need to calm down") starts a short guided sequence:

danger check → intensity → STOP → Regulate → Refocus → Understand → Choose → feedback

If an exercise makes things worse, Steady offers a different one straight away. The app also has an exercise library, a personal toolkit, a journal, triggers, stats, a safety plan and crisis lines for each country.

> **Disclaimer.** Steady is a self-help tool. It is not a medical device and it does not diagnose or treat any condition. It is not a replacement for professional care. If you are in danger, call your local emergency number. The SOS button in the app shows the emergency number and crisis lines for your country.

## Download the latest build

**[⬇ Steady.ipa (experimental)](https://github.com/Maksbankai/adhd_control/releases/download/experimental/Steady.ipa)** · [screenshots](https://github.com/Maksbankai/adhd_control/releases/download/experimental/screenshots.zip) · [release notes](https://github.com/Maksbankai/adhd_control/releases/tag/experimental)

CI replaces this file after every push to the experimental branch whose unit and UI tests pass, so the link always points at the newest tested build (the release notes say which branch and commit). The `.ipa` is unsigned: install it with SideStore (or iloader + SideStore), which re-signs it with your Apple ID.

## Privacy

- No network code, accounts, analytics or tracking. CI checks this with `Scripts/check-no-network.sh`.
- Data is stored on the device with SwiftData under complete file protection and is excluded from backups.
- History storage can be turned off. "Delete all data" in Settings erases everything.
- An optional Face ID / passcode lock is available.

## Requirements

- Xcode 26 (CI uses Xcode 26.6 on `macos-26`). The minimum deployment target is iOS 26.0. Fonts (Pally, Nunito) are not in the repo: run `bash Scripts/fetch-fonts.sh` before `xcodegen generate` (CI does it).
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`.

## Build and test locally

```sh
xcodegen generate          # creates Steady.xcodeproj (not committed)
open Steady.xcodeproj
```

From the command line:

```sh
xcodebuild test -project Steady.xcodeproj -scheme Steady \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Run on your iPhone

1. Run `xcodegen generate` and open the project.
2. Select the **Steady** target, then **Signing & Capabilities**. Choose your Team. Automatic signing is already set. You can also set `DEVELOPMENT_TEAM` in `project.yml` before you generate the project.
3. If the bundle id `com.maksbankai.steady.lab` is taken under your team, change it.
4. Plug in the device, choose it as the run destination and press Run.

## CI

`.github/workflows/ios.yml` runs on every push and on manual dispatch. It:

1. **Before the link:** builds the app, checks that the code has no network APIs, and runs the unit tests, the SOS path and the touch tests (iOS 27). Then the unsigned `.ipa` is published. If GitHub has no fast Mac within 15 minutes, these tests ask for one again and start on Intel Macs at the same time (`[try intel]` in the commit message tests that way).
2. **After it:** the other screens, and the mini activities that changed since the last commit with a green `activities` status. A change in shared code, or `[all games]` in the commit message, tests all of them.
3. **After SOS, on `claude/experimental-*`:** photographs every screen in Polish (normal and very large text) into `screenshots.zip` on the release.

Only `main` (release `latest`) and `claude/experimental-*` (release `experimental`) publish. `Scripts/select-game-tests.py` chooses the activities; a new activity without a test, or with a view not named `<Id>View.swift`, fails the run.

## Launch arguments (testing)

| Argument | Effect |
|---|---|
| `-uiTesting` | In-memory store, animations off, onboarding skipped, no auto-advance |
| `-showOnboarding` | Show onboarding even under `-uiTesting` |
| `-resetData` | Start from empty data |
| `-profile adhd\|bpd\|both\|none\|preferNotToSay` | Preset the profile |
| `-duration quick\|standard\|deep` | Default session length |
| `-breathing avoid\|neutral\|likes` | Preset breathing comfort (`avoid` turns breathing off) |
| `-region XX` | Override the crisis-line country |
| `-seed ifThenPlan,trustedContact,worseBreathing,journal` | Seed test data |

## Project structure

```
Steady/
  App/            entry point, environment, launch config, app lock
  Core/Engine/    pure logic: emergency state machine, recommendation engine, exercise catalog
  Core/Safety/    crisis directory model and country resolver
  Core/Persistence/ SwiftData models, store setup, session recorder
  Core/Feedback/  haptics, voice guidance and synthesized sounds
  DesignSystem/   tokens, the pearl and shared components
  Features/       Home, Mini, Emergency, Exercises, Toolkit, Journal, Stats, Safety, Settings, Onboarding
  Resources/      crisis_resources.json, assets, PrivacyInfo.xcprivacy
SteadyTests/      unit tests (Swift Testing)
SteadyUITests/    UI scenarios (XCTest)
Scripts/          CI helpers
docs/             research, PRD, UX spec, architecture, roadmap
```

The crisis numbers in `Steady/Resources/crisis_resources.json` were last checked on 2026-12-09. They need to be checked again before each release. See `docs/ROADMAP.md`.

## Credits

- Icons: Solar Icon Set by 480 Design, CC BY 4.0 (via `@iconify-json/solar`).
- Fonts: Pally (Indian Type Foundry, ITF Free Font License, fetched from Fontshare at build time) and Nunito (SIL OFL 1.1).
