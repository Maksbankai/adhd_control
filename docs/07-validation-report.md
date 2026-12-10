# Deliverable 7: Validation Report - Steady

Date: 2026-12-10. Branch: `feat/research-update`, commit `1a6c5ad`. Evidence: GitHub Actions run 48486352259 (conclusion: success), jobs "Simulator .app (unsigned)" and "Unit + UI tests".

**Scope statement.** This report validates the *software*: it builds, behaves as specified in automated tests, and handles the ten required scenarios. It says nothing about whether the app *helps people*. No clinical efficacy has been shown (section 4).

## 1. Implemented features vs PRD

Status: done = implemented and covered by a passing automated test or inspected in code; partial = implemented with gaps; not done = not built. Evidence is a test name or file. "Code only" means implemented but no automated test asserts it. FR statuses are taken from ROADMAP.md, HANDOFF.md and the test sources; PRD sections not listed here were not individually audited.

| FR | Status | Evidence |
|---|---|---|
| FR-1, FR-2 Home: one dominant button, "I'm in danger" | done | UI `test08c_inDangerFromHome`, `test01_suddenAnger` (start from Home). Size (40% of height) and VoiceOver order not asserted |
| FR-3 Home chips, no streaks | partial | Code only; absence of streaks not tested |
| FR-4 Navigation (Home, Exercises, Toolkit, Journal, Insights, Settings) | done | `Steady/Features/*`; UI `test06_offlineFullFlow` reaches Journal |
| FR-10 Entry points | partial | Home button only. Widget, Control Center, Action Button, Siri/Shortcuts not done (ROADMAP Next 1-3) |
| FR-11 Interrupt + danger check | done | Unit `dangerNoGoesToIntensity`, `leavingCrisisReturnsToIntensity`; UI `test08_imminentDanger` |
| FR-12 Intensity + emotion tag | done | UI `test01`, `test02`; unit `skippedRatingIsTreatedAsHigh` |
| FR-13 Duration choice | partial | Quick/Standard/Deep exist (`quickVariantSkipsInterruptAndRefocus`, `quickVariantRespectsTimeBudget`); auto-Quick at intensity 7+ not built |
| FR-14 Regulate, alternatives | done | UI `test01`, `test04`, `test05`; unit `defaultsWithEmptyHistoryPreferSlowOutBreath` |
| FR-15 Re-rate routing | done | Unit `mediumAfterRefocusGoesToLabelOnly`; UI `test01`, `test06` |
| FR-16 Refocus loop cap, safety plan after loops | done | Unit `defaultProfileLoopsTwiceBeforeSafetyPlan`, `comorbidProfileSuggestsSafetyPlanAfterOneLoop`; UI `test09_adhdPlusBpd` |
| FR-17 Understand (label first) | done | UI `test06` (`understand.label.angry`); unit `prosConsNotAllowedWhileHigh` |
| FR-18 Choose | done | UI `test06` (`choose.okForNow`); unit `prosConsNotAllowedWhileHigh` |
| FR-19 Pause / skip / switch / exit / danger on every stage | done | Unit `pauseIgnoresStageEvents`, `skipAdvancesEveryStage`, `exitFromAnyStageFinishesAsExited`, `crisisReachableFromEveryStage`, `crisisReachableWhilePaused`; UI `test05_stopExercise` |
| FR-20 Breathing comfort, dizziness exit | done | Unit `physicalSymptomShowsBreatheNormally`, `declinedBreathingNeverReturnsABreathExercise`, `noHoldsByDefault`; UI `test04_breathingUncomfortable` |
| FR-21 Progress indicator | partial | Code only |
| FR-22 Feedback | done | Unit `feedbackFeedsTheEngine`; UI `test06`, `test07c` |
| FR-23 Made it worse: alternative at once | done | Unit `feedbackMadeWorseOffersAlternativeImmediately`, `madeWorseOffersDifferentExerciseAndRecordsRating`; UI `test07`, `test07b`, `test07c` |
| FR-24 Resume after interruption | not done | ROADMAP Next 4 |
| FR-30 Persistent danger control | done | Unit `crisisReachableFromEveryStage`; UI `test08c`, `test11_emergencyReachableDuringOnboarding` |
| FR-31 Crisis screen | done | UI `test08`, `test08b_imminentDanger_unknownCountry`; unit `dialURLStripsFormatting`, `smsBodyIsEncoded` |
| FR-32 No monitoring/rescue claims | partial | Copy reviewed in code; no automated copy test |
| FR-33, FR-34 Safety plan, trusted contact | done | Unit `journalAndContactsRoundTrip`; no automated test that taps `tel:`/`sms:` |
| FR-35 Country numbers, bundled config | partial | Unit `usShows911And988`, `gbShows999AndSamaritans`, `ukraineHidesPausedLifelineAndFallsBackToDirectory`, `bundledDataIsValid`. Data status: 27 verified, 13 unverified, 17 directory-only, 1 paused. 180-day age check not built |
| FR-36 Repeated danger nudge | done | Unit `safetyNudgeAfterRepeatedDanger` [CR] |
| FR-37 Disclaimer | done | Code only; wording updated in research update |
| FR-38 No keyword risk detection | done | By design; no such code |
| FR-40-FR-42 Library, records, stand-alone player | done | Unit `everyExerciseIDHasACatalogueEntry`; UI `test05_stopExercise`. 26 exercises |
| FR-43 Warnings / health gate | done | Unit `coldNeedsHealthCaution` |
| FR-44 Optional offline audio | partial | Voice via on-device speech (`SpeechGuide.swift`); bundled audio assets not built; not testable on simulator |
| FR-45 Personal ranking | done | Unit `helpfulRatingsRaiseScore`, `oneWorseRatingDownRanks`, `identicalInputGivesIdenticalOutput` |
| FR-46 Made-it-worse suppression | done | Unit `twoWorseRatingsIn30DaysRemoveFromPrimaryButKeepAsAlternative`, `sessionExclusionIsRespected`; UI `test07b` |
| FR-47 Gating of cold/exercise and cognitive steps | done | Unit `coldAndExerciseAreNeverAutoPicked`, `highIntensityExcludesHighLoad`, `joggingAndVentingAreNeverRecommended` |
| FR-48 "Provide nothing" outcome | partial | Not separately tested |
| FR-49 Skill-use tracking; reminders | partial | Tracking: unit `recorderMapsEffectsToRows`. Reminders not built (ROADMAP Next 9) |
| FR-50, FR-51 Toolkit, favourites | done | Unit `favouritesToggle`, `favouritesAreBoosted` |
| FR-52 Plan templates | partial | Code only |
| FR-60-FR-63 Journal, Trigger Tracker | done | Unit `journalAndContactsRoundTrip`; UI `test06` (note saved and shown) |
| FR-70-FR-72 Stats without judgement | done | Unit `statsSummaryCountsWithoutJudgement` |
| FR-80 Profile is not a diagnosis | done | UI `test10_noDiagnosis`, `test10b`; unit `dissociationPrefersGroundingAndAvoidsInwardFocus` |
| FR-81, FR-82 Settings | partial | Haptics/voice/sensory/country/app lock exist (code); text size follows system; reminders and language not built |
| FR-83 Data controls | partial | Unit `deleteAllDataEmptiesTheStore`, `recorderWritesNothingWithoutConsent`. Deletion removes records only, not store files or crypto-erase (NFR-31 gap); export not built |
| FR-90, FR-91 Onboarding, consent | done | UI `test10`, `test10b`, `test11` |
| FR-95 String Catalog / localisation | not done | ROADMAP Next 5 (UK, RU, PL) |
| NFR-30 No network, no SDKs | done | No networking code in `Steady/` (grep for `URLSession`/`NWPathMonitor` found none); PrivacyInfo.xcprivacy present |
| NFR-32 File protection | partial | `FileProtectionType.complete` set and store excluded from backup (`PersistenceController.swift`); not verified at runtime; no app-level encryption (ROADMAP Next 8) |
| NFR-35 App lock, privacy cover | partial | Implemented (code); not covered by a test |
| Research update items (equal priors, no arousal-raising activity, keep-going, provoked, urge outcome) | done | Unit `calmingTechniquesStartWithEqualPriors`, `quickHasNoBuiltInPreferenceForShorterItems`, `autoPickableRegulateItemsGuideAttention`, `userFacingCopyIsPlainAndMakesNoMindfulnessClaims`, `quickThenKeepGoingContinuesIntoLongerRegulate`, `provokedAndHighSurfacesDistanceOption`, `urgeOutcomeIsStoredOnFeedback`; UI `test12`, `test13` [CR] |

## 2. Test results

### 2.1 Environment (from the job log)

- Runner image `macos-26-arm64` (release 20261130.0538), "macOS 26.7.2" per xcresult; Xcode 26.6; iPhone Simulator SDK 26.5.
- Simulator: iPhone 17, iOS 26.5, arm64. Single device, single OS version, English, light/default settings.
- Unit tests: Swift Testing. UI tests: XCTest, parallel testing off, `-retry-tests-on-failure -test-iterations 2`; the log shows no retried failure. UI tests run with `-uiTesting` (timers do not auto-advance; each step is finished by a tap).
- Result bundles: `UnitTests.xcresult`, `UITests.xcresult`.

### 2.2 Counts

| Suite | Total | Passed | Failed | Skipped |
|---|---|---|---|---|
| Unit (Swift Testing) | 76 test functions (82 with parameterised cases) | 76 (82) | 0 | 0 |
| UI (XCTest) | 18 | 18 | 0 | 0 |

Unit source counts by file: CrisisResolverTests 15, EmergencyFlowTests 31, PersistenceTests 9, RecommendationEngineTests 21. UI job test time: 687.8 s (about 11.5 min).

### 2.3 Unit test cases (all passed)

- Crisis resolver and data: `usShows911And988`, `gbShows999AndSamaritans`, `ukraineHidesPausedLifelineAndFallsBackToDirectory`, `overrideBeatsDeviceRegion`, `directoryOnlyLinesAreMarked`, `builtInFallbackWorksWithoutJSON`, `bundledDataIsValid`, `dialURLStripsFormatting`, `smsBodyIsEncoded`.
- Breathing and policies: `phaseBoundaries`, `noHoldsByDefault`, `pacerClockPauses`, `autoAdvanceOffForAssistiveTech`, `safetyNudgeAfterRepeatedDanger`.
- Emergency flow: `leavingCrisisReturnsToIntensity`, `dangerNoGoesToIntensity`, `mediumAfterRefocusGoesToLabelOnly`, `quickVariantSkipsInterruptAndRefocus`, `quickThenKeepGoingContinuesIntoLongerRegulate`, `quickKeepGoingNotNowGoesToChoose`, `keepGoingIsIgnoredOutsideTheOffer`, `provokedAndHighSurfacesDistanceOption`, `provokedQuickHighShowsDistanceOnRegulate`, `distanceOptionNotShownOnRefocusOrLaterStages`, `urgeOutcomeIsStoredOnFeedback`, `skippedRatingIsTreatedAsHigh`, `skipAdvancesEveryStage`, `exitFromAnyStageFinishesAsExited`, `madeWorseOffersDifferentExerciseAndRecordsRating`, `secondMadeWorseSuggestsSafetyPlan`, `feedbackMadeWorseOffersAlternativeImmediately`, `alternativeStopForNowFinishes`, `declinedBreathingNeverReturnsABreathExercise`, `physicalSymptomShowsBreatheNormally`, `comorbidProfileSuggestsSafetyPlanAfterOneLoop`, `defaultProfileLoopsTwiceBeforeSafetyPlan`, `pauseIgnoresStageEvents`, `crisisReachableWhilePaused`, `backKeepsLearnedExclusions`, `prosConsNotAllowedWhileHigh`, `crisisReachableFromEveryStage`, `fuzzInvariantsHold`.
- Persistence: `sessionRoundTripAndCascadeDelete`, `profileIsASingleton`, `recorderMapsEffectsToRows`, `recorderWritesNothingWithoutConsent`, `feedbackFeedsTheEngine`, `favouritesToggle`, `journalAndContactsRoundTrip`, `deleteAllDataEmptiesTheStore`, `statsSummaryCountsWithoutJudgement`.
- Recommendation engine: `everyExerciseIDHasACatalogueEntry`, `defaultsWithEmptyHistoryPreferSlowOutBreath`, `oneWorseRatingDownRanks`, `twoWorseRatingsIn30DaysRemoveFromPrimaryButKeepAsAlternative`, `breathingUncomfortableExcludesBreathing`, `dissociationPrefersGroundingAndAvoidsInwardFocus`, `favouritesAreBoosted`, `coldAndExerciseAreNeverAutoPicked`, `coldNeedsHealthCaution`, `highIntensityExcludesHighLoad`, `sessionExclusionIsRespected`, `helpfulRatingsRaiseScore`, `identicalInputGivesIdenticalOutput`, `quickVariantRespectsTimeBudget`, `historySummarizerWindows`, `calmingTechniquesStartWithEqualPriors`, `quickHasNoBuiltInPreferenceForShorterItems`, `autoPickableRegulateItemsGuideAttention`, `joggingAndVentingAreNeverRecommended`, `userFacingCopyIsPlainAndMakesNoMindfulnessClaims`, `engineRecommenderUsesSessionState`.

### 2.4 UI test cases (all passed; duration in seconds)

`EmergencyScenarioTests` (15 tests, 610.9 s): test01_suddenAnger (74.6), test02_adhdShortFlow (41.1), test03_bpdInterpersonal (50.6), test04_breathingUncomfortable (29.7), test05_stopExercise (39.1), test06_offlineFullFlow (69.6), test07_madeWorse (49.8), test07b_madeWorse_seeded (21.3), test07c_feedbackMadeWorseOffersAlternative (39.9), test08_imminentDanger (20.3), test08b_imminentDanger_unknownCountry (14.6), test08c_inDangerFromHome (12.0), test09_adhdPlusBpd (36.4), test12_provokedHighOffersDistance (62.2), test13_quickKeepGoing (49.5).

`OnboardingNoDiagnosisTests` (3 tests, 76.9 s): test10_noDiagnosis (51.3), test10b_onboardingCanBeSkippedWithoutProfile (14.1), test11_emergencyReachableDuringOnboarding (11.5).

### 2.5 Mapping to the 10 required scenarios

| # | Scenario | UI test | Supporting unit tests | Result |
|---|---|---|---|---|
| 1 | Sudden anger | test01_suddenAnger | `mediumAfterRefocusGoesToLabelOnly`, `highIntensityExcludesHighLoad` | pass |
| 2 | ADHD, can't concentrate | test02_adhdShortFlow | `quickVariantSkipsInterruptAndRefocus`, `quickVariantRespectsTimeBudget` | pass |
| 3 | BPD interpersonal | test03_bpdInterpersonal | `comorbidProfileSuggestsSafetyPlanAfterOneLoop` | pass |
| 4 | Breathing uncomfortable | test04_breathingUncomfortable | `breathingUncomfortableExcludesBreathing`, `physicalSymptomShowsBreatheNormally`, `declinedBreathingNeverReturnsABreathExercise` | pass |
| 5 | Wants to stop | test05_stopExercise | `exitFromAnyStageFinishesAsExited`, `alternativeStopForNowFinishes` | pass |
| 6 | Offline | test06_offlineFullFlow | `builtInFallbackWorksWithoutJSON` | pass (see limits) |
| 7 | Made worse | test07, test07b, test07c | `madeWorseOffersDifferentExerciseAndRecordsRating`, `secondMadeWorseSuggestsSafetyPlan` | pass |
| 8 | Imminent danger | test08, test08b, test08c | `crisisReachableFromEveryStage`, `crisisReachableWhilePaused` | pass |
| 9 | ADHD + BPD | test09_adhdPlusBpd | `comorbidProfileSuggestsSafetyPlanAfterOneLoop`, `defaultProfileLoopsTwiceBeforeSafetyPlan` | pass |
| 10 | No diagnosis | test10, test10b, test11 | `dissociationPrefersGroundingAndAvoidsInwardFocus` | pass |

Extra tests beyond the ten (research update): test12 (provoked, "Get some distance"), test13 (Quick then "Keep going").

### 2.6 Mapping to areas

| Area | Covered by | Not covered |
|---|---|---|
| Navigation | UI test01-test13 (all drive the real UI); test11 (danger control during onboarding) | Every screen and tab is not visited; no deep-link (`steady://emergency`) test |
| Accessibility | `autoAdvanceOffForAssistiveTech` (unit); UI tests use accessibility identifiers and values | No `performAccessibilityAudit`; no VoiceOver, Dynamic Type XXL, contrast, Reduce Motion or tap-target test |
| State persistence | Unit `sessionRoundTripAndCascadeDelete`, `profileIsASingleton`, `journalAndContactsRoundTrip`, `feedbackFeedsTheEngine`; UI test06 (journal note saved and shown), test07 (down-ranking next time) | No test across a real app kill/relaunch of an interrupted session (FR-24 not built); no schema migration test |
| Offline | Unit `builtInFallbackWorksWithoutJSON`; UI test06 full flow; no network code in the source | The simulator was not put in airplane mode and no test blocks the network; "offline" rests on the absence of networking code |
| Audio / haptics | `pacerClockPauses`, `phaseBoundaries` (timing logic only) | Haptic output and speech not testable on the simulator; no audio assets; silent-switch behaviour untested |
| Data security | `recorderWritesNothingWithoutConsent`, `deleteAllDataEmptiesTheStore`, `smsBodyIsEncoded` | File protection only enforceable on a locked real device; backup exclusion, privacy cover, app lock not tested; deletion does not remove store files |
| Error handling | `builtInFallbackWorksWithoutJSON`, `bundledDataIsValid`, `keepGoingIsIgnoredOutsideTheOffer`, `pauseIgnoresStageEvents`, `fuzzInvariantsHold` (state-machine invariants) | No disk-full, store-corruption or SwiftData-failure test |
| Crisis escalation | Unit: all `Crisis resolver` tests, `crisisReachableFromEveryStage`, `safetyNudgeAfterRepeatedDanger`, `secondMadeWorseSuggestsSafetyPlan`; UI test08/08b/08c, test09, test11 (asserts the emergency number `999` and crisis line `116 123` for region GB) | Phone/SMS hand-off is not exercised (simulator cannot place calls); number accuracy is not verified by tests (see section 3) |

### 2.7 Not tested automatically (honest list)

- Haptics and speech output (simulator cannot produce haptics; voice quality and silent-switch behaviour are untested).
- File protection (`NSFileProtectionComplete`) enforcement, which applies only on a locked real device.
- iOS 17: no iOS 17 simulator on the runners; the app was tested only on iOS 26.5. The deployment target's lower versions are unverified.
- VoiceOver manual audit, Dynamic Type at XXL/accessibility sizes, Reduce Motion, Increase Contrast, small-screen devices, iPad, dark mode, landscape.
- Real use under distress, real phone calls/SMS, interruption by calls or app switching.
- Performance, battery, memory, long sessions.
- Localisation (not built), crisis-number correctness, and the content of exercise copy (reviewed by authors only; clinical review pending).
- The "Simulator .app (unsigned)" job built successfully; no signed build or TestFlight/App Store validation exists.

## 3. Known limitations and unresolved issues

**Not built** (ROADMAP "Next", "Not done from the addendum", HANDOFF):
- Widget, Shortcuts/App Intents, Action Button, quick action; resume after interruption (FR-24); auto-Quick at intensity 7+ (FR-13); String Catalog and RU/PL/UK localisation (FR-95); reminders; export; app-level journal encryption and crypto-erase (so "Delete all data" removes records but not store files); `VersionedSchema` migration plan; accessibility audit test; 180-day crisis-data age check.
- From the research addendum: B4 second half (no repeat after two failed re-ratings), B5, B6, C3, A5 "Practice" module, D4 onboarding line on psychotherapy, D7 refreshers, analysis view for provoked vs not.

**Items awaiting clinical review [CR]:** intensity cut-offs 7 / 4-6 / <=3; crisis wording; cold-exposure gate; break/time-out script in abuse contexts; Quick-dose length; minors policy (currently 18+); keep-going threshold and wording; provoked-question wording; "Get some distance" copy and its abuse-context caveat; expectation line; play-later item; Deep-mode prompts.

**Crisis numbers.** The bundled directory (`crisis_resources.json`) has 58 status entries: 27 verified, 13 unverified, 17 directory-only, 1 paused (counted from the status field). Unverified lines are hidden in the app, with fallback to 112 and findahelpline.com, but each needs an official source. Italy and Kazakhstan have no dedicated line; Ukraine 7333 is paused; RU/PL/KZ/BY/JP are directory-only. The UI tests assert the GB numbers only (unit tests also check US); they do not prove that any number is current. Do not ship the unverified entries without a source check.

**Evidence caveat that changes the product.** The primary text of Kjærvik & Bushman 2024 shows the effect of arousal-decreasing activities shrank to a non-significant g = -0.22 in provoked samples (research addendum, 2026-12-10). The app therefore makes no efficacy promise for calming exercises in provoked anger, uses equal priors for calming techniques, and offers "Get some distance" as an option; these choices are untested for effect and flagged [CR]. Per-activity breathing, PMR and time-out estimates were not available (Kjærvik supplement still to be retrieved); several papers listed in HANDOFF are also unretrieved.

**Other:** Swift 5 language mode; min iOS may need to rise to 17.4 if SwiftData bugs appear; app name and bundle id are placeholders; the UI suite is slow (11.5 min) and relies on `-uiTesting` timer behaviour, so real timer pacing is not covered.

## 4. Clinical evidence limitations

- **Software validation is not clinical validation.** A green CI run shows that the app does what the specification says. It does not show that the specification is therapeutically right, or that anyone feels better, avoids harmful behaviour or is safer.
- Steady has not been evaluated with any user, ADHD, BPD or otherwise. There are no usability data, no outcome data and no safety-event data.
- The techniques are drawn from published literature (research report, addendum), but the evidence is mixed: much of it is from non-clinical samples, short-term outcomes, other formats (therapist-led DBT, in-person) or preliminary studies, and the provoked-sample result above is non-significant. Combining these into an in-the-moment app flow is an untested design decision.
- Rule-based recommendation priors are equal by design because the evidence does not support ranking techniques; personalisation from ratings is untested for benefit.
- Self-rated intensity change after an exercise is a weak outcome (regression to the mean, passage of time, demand effects).
- The app is a practice aid and states it is not treatment, not diagnostic and not an emergency service. It must not be described as treating, preventing or reducing symptoms of ADHD or BPD.

## 5. What future clinical evaluation requires

1. **Expert clinical review** of every [CR] item and of the crisis flow wording, by clinicians experienced in DBT/BPD and ADHD (and, for the abuse-context caveats, a domestic-abuse specialist).
2. **Safety review** of the crisis flow: hazard analysis, worst-case walk-throughs (suicidal ideation, dissociation, panic from breathing, abuse contexts), verification of every crisis number against an official source, an incident/feedback route for pilot users, and a stopping rule.
3. **Usability studies** with people with ADHD and BPD: think-aloud sessions under mild induced and recalled distress, SUS or similar, task success for "start calming" and "reach crisis help", plus accessibility testing with assistive-technology users.
4. **Pilot feasibility study** (small, open or single-arm, with consent and ethics approval): recruitment, use during real episodes, adherence, acceptability, adverse events, measures chosen for the main trial.
5. **Adequately powered RCT** with pre-registered primary and secondary outcomes (for example validated emotion-regulation and impulsive-behaviour measures, behavioural urge outcome, safety events), an active or treatment-as-usual comparator, and sample size from pilot variance. Ratings inside the app should not be the primary outcome.
6. **Regulatory check** before any claims: FDA general wellness / clinical decision support / SaMD position; EU MDR classification (intended purpose and claims drive this); GDPR Art. 9 and app-store health-data rules; keep claims within "wellness / practice aid" unless a device pathway is chosen deliberately.

## 6. Recommended next development steps (prioritised)

1. Verify or remove every unverified crisis line; add the 180-day `verifiedOn` CI warning and ship a fixed directory copy per release (safety first).
2. Commission clinical review of [CR] items and apply the changes; close the addendum "not done" items that review unblocks (B4, D4).
3. Run on a real iOS 17 and a current device: haptics, voice, file protection on lock, backup exclusion, calls/SMS hand-off, app lock and privacy cover.
4. Add `performAccessibilityAudit` UI test; do a manual VoiceOver and Dynamic Type XXL pass; fix findings.
5. Real offline test (airplane mode on device) and a kill/relaunch persistence test; implement session resume (FR-24).
6. "Delete all data" to remove store files and add app-level encryption with crypto-erase (NFR-31/32); add `VersionedSchema` and a migration test before any public schema change.
7. Entry points: widget, App Intents / Action Button, quick action (fastest route in a crisis); auto-Quick at 7+ (FR-13).
8. String Catalog and first localisations (UK, RU, PL) with pseudo-localisation test.
9. Usability testing with ADHD/BPD users, then tune engine priors; then pilot study design.
10. Export for therapist, optional reminders, "Practice" module (A5).
