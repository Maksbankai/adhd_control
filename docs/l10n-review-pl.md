# Polish copy: clinical review list

Polish (`pl`) is the app's default language; English (`en`) is the source language of `Steady/Resources/Localizable.xcstrings` and an option in Settings ("Język / Language").

This file lists the **safety-critical** strings for review by a Polish-speaking clinician. Every row is marked **[CR]** (clinical review required before release). The same rows carry a `[CR]` comment in the String Catalog. 142 catalogue strings (141 original plus the new `crisis.callPerson`) and the crisis-data fields are listed.

## Language review status (2026-12-10)

**This review was done by an AI model (Claude), acting as a Polish editor with attention to clinical tone. It is not a substitute for a native-speaking clinician. A review by a Polish-speaking clinician (psychologist or psychiatrist familiar with ADHD and BPD) is still recommended before public release, and the [CR] rows below are still open for that review.**

What was checked, for all 708 catalogue strings (not only [CR]): grammar and case endings, natural modern Polish (calques removed), informal "ty" throughout, short sentences, validating and non-judgemental tone, plain words (no therapy jargon), gender-neutral forms, plural forms, diacritics, placeholder parity, and one term per concept.

The rules from the first draft still hold: no "irracjonalne", "dramatyzujesz", "przesadzasz", "histeria", "po prostu", "powinieneś/powinnaś", or "uspokój się" as an order (a unit test checks the whole Polish catalogue), no DBT/therapy names in exercise copy (unit test), no 2nd-person past tense ("Udało ci się przez to przejść"), and crisis copy never claims the app monitors anyone or sends help.

Result: 140 Polish values changed (51 [CR], 89 other) and one key added (`crisis.callPerson`). In the tables below, the "Polish" column shows the current text and "Reviewer notes" says **OK** or **Changed: old → new — Reason**. Non-[CR] changes are not listed row by row; see the git history of `Localizable.xcstrings`.

Terminology now used everywhere:

| Concept | Polish term | Notes |
|---|---|---|
| Emergency Mode (the flow behind the Home button) | kroki wyciszenia / ekran wyciszenia | "tryb wyciszenia" dropped: on an iPhone "wyciszenie" also means silent mode, so "Włącza tryb wyciszenia" could be heard by VoiceOver users as "turns on silent mode". |
| Home button | MUSZĘ SIĘ USPOKOIĆ / Muszę się uspokoić | First person, not an order. Kept. |
| Danger button | Potrzebuję pilnej pomocy | See decision 1. |
| Intensity 0-10 | natężenie ("Jak mocno to teraz czujesz?") | "napięcie" is used only for bodily/emotional tension, never for the scale. |
| Urge | impuls ("co podpowiada impuls") | Not "pokusa" (moralising) or "popęd". |
| Break | przerwa / ochłonąć | |
| Peak | szczyt emocji ("przetrwać szczyt emocji") | Replaces "most" (bridge) metaphor, which is not natural in Polish. |
| Trigger | wyzwalacz | See decision 3. |
| Emergency number / helplines / both | numer alarmowy / telefony wsparcia / numery pomocowe | |
| "one tap away" | jednym stuknięciem / pod ręką | "o jedno stuknięcie stąd" was a calque. |
| Calling a number | Zadzwoń pod 112 / Wyślij SMS na 50808 | As Polish emergency services phrase it. Calling a person by name: "Zadzwoń do: %@" (new key). |
| Check-in after an exercise | Sprawdźmy, jak się czujesz. | Was "Sprawdźmy, jak jest." |

## Decisions on the open questions

1. **Danger button: "Potrzebuję pilnej pomocy"** (was "Jestem w niebezpieczeństwie"). Reasons: (a) the screen behind it also covers danger *to someone else* (`danger.question`, `crisis.distance`), which "Jestem w niebezpieczeństwie" / "Grozi mi niebezpieczeństwo" exclude; (b) people in crisis often do not see themselves as "in danger", so a help-seeking first-person label lowers the threshold to tap; (c) "pilnej" keeps it distinct from ordinary support and signals urgency, which "Potrzebuję pomocy teraz" does less clearly; (d) it is shorter (24 characters) for a button that sits on every calming screen. It is the user's statement, so it does not claim the app sends help; the hint still says it shows emergency numbers and the safety plan. Every string that quotes the button was updated.
2. **"BPD (borderline)" kept as the self-description chip.** "Borderline" is the word most Polish patients and clinicians use day to day and fits a chip; "zaburzenie osobowości z pogranicza" is accurate but long and clinical, and ICD-10's "osobowość chwiejna emocjonalnie" is unfamiliar to many. Elsewhere (library filter chips, exercise detail) the short "BPD" is used next to "ADHD": "Często pasuje przy ADHD, BPD". "BPD" and "ADHD" still never appear in step text, widgets or notifications.
3. **"Wyzwalacz" kept for "trigger".** It is the established Polish term in psychoeducation and self-help ("wyzwalacze emocji") and fits short list labels ("Moje wyzwalacze", "Dodaj wyzwalacz"). "Co mnie uruchamia" cannot be pluralised or used as a list title, and "spust" means a gun trigger. Open prompts avoid the noun ("W kilku słowach: co to wywołało?").
4. **Polish crisis lines: descriptions kept, no change to `crisis_resources.json`.** "Telefon zaufania dla dorosłych" (116 123) and "Telefon zaufania dla dzieci i młodzieży" (116 111) are correct plain descriptions. For 800 70 2222 the descriptive "Wsparcie w kryzysie psychicznym" is kept rather than the proper name "Centrum Wsparcia dla Osób Dorosłych w Kryzysie Psychicznym": it is shorter on a button card, it is what the line offers, and the proper name (and who runs it) should be confirmed from an official source together with the number, which is being verified separately. If the official name is confirmed, it can go in `namePl`. The fallback note says "zadzwoń na lokalny numer alarmowy"; "na" is correct Polish, so it was left as is (the catalogue uses "pod").

Also decided:
- **Emergency Mode** is no longer called "tryb wyciszenia" in the UI (see terminology). The Home button stays "MUSZĘ SIĘ USPOKOIĆ".
- **`exercise.playLater.note` and `exercise.pressPalms.note`** showed the literal marker "[CR]" to users; it was removed from the Polish. The English values (in `ExerciseCatalog.swift`, which a unit test keeps in sync) still contain "[CR]" and should be fixed in the English source.

Known compromises:
- `plan.q.coping` uses "samodzielnie" to avoid "sam/sama".
- Placeholders such as "Imię" and user-typed if-then plans ("Jeśli %1$@, to %2$@.") rely on the user writing in first person.
- Exercise names were adapted, not literally translated (e.g. "Sort it" → "Gra w kategorie").
- `understand.allowed` ("%@ może tu być.") relies on the feeling words being nouns in the nominative (they are: Złość, Wstyd, Zranienie…).

## Crisis screen and "I'm in danger"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `choose.safetyPlan` [CR] | Your safety plan and people you trust | Twój plan bezpieczeństwa i zaufane osoby | OK |
| `choose.safetyPlan.subtitle` [CR] | Still feeling it strongly? That's okay. Support is here. | Nadal czujesz to mocno? To w porządku. Masz tu wsparcie. | Changed: Nadal czujesz to mocno? To w porządku. Wsparcie jest tutaj. → Nadal czujesz to mocno? To w porządku. Masz tu wsparcie. — Reason: "Wsparcie jest tutaj" is a calque; "Masz tu wsparcie" is natural. |
| `country.notListed` [CR] | Not listed? 112 works in many countries, and findahelpline.com lists lines worldwide. | Nie ma twojego kraju? 112 działa w wielu krajach, a na findahelpline.com znajdziesz telefony wsparcia z całego świata. | Changed: Nie ma twojego kraju? 112 działa w wielu krajach, a findahelpline.com ma telefony wsparcia z całego świata. → Nie ma twojego kraju? 112 działa w wielu krajach, a na findahelpline.com znajdziesz telefony wsparcia z całego świata. — Reason: A website does not "have" phones; "na findahelpline.com znajdziesz" is natural. |
| `crisis.backToSteps` [CR] | Back to calming steps | Wróć do kroków wyciszenia | OK |
| `crisis.call` [CR] | Call %@ | Zadzwoń pod %@ | Changed: Zadzwoń: %@ → Zadzwoń pod %@ — Reason: Polish emergency services say "Zadzwoń pod 112", not "Zadzwoń: 112". The same key was also used as the accessibility label for calling a trusted person by name ("Zadzwoń pod Ania" would be wrong), so that use now has its own key `crisis.callPerson` ("Zadzwoń do: %@") and CrisisViews.swift uses it. |
| `crisis.callPerson` [CR] | Call %@ (accessibility label, %@ is a trusted person's name) | Zadzwoń do: %@ | Added: new key. `crisis.call` is now "Zadzwoń pod %@" for numbers, which does not work with a name. |
| `crisis.callsFromPhone` [CR] | Calls go straight from your phone. This app does not contact anyone or send help. | Dzwonisz bezpośrednio ze swojego telefonu. Ta aplikacja z nikim się nie kontaktuje i nie wzywa pomocy. | Changed: Połączenia idą prosto z twojego telefonu. Ta aplikacja z nikim się nie kontaktuje i nie wzywa pomocy. → Dzwonisz bezpośrednio ze swojego telefonu. Ta aplikacja z nikim się nie kontaktuje i nie wzywa pomocy. — Reason: "Połączenia idą prosto" is colloquial and vague; "Dzwonisz bezpośrednio ze swojego telefonu" is clear and active. |
| `crisis.checkNumber` [CR] | Check this is your local emergency number. | Sprawdź, czy to twój lokalny numer alarmowy. | OK |
| `crisis.directoryOnly` [CR] | Listed by findahelpline.com. Not yet confirmed on an official page. | Źródło: findahelpline.com. Jeszcze niepotwierdzone na oficjalnej stronie. | Changed: Według findahelpline.com. Jeszcze niepotwierdzone na oficjalnej stronie. → Źródło: findahelpline.com. Jeszcze niepotwierdzone na oficjalnej stronie. — Reason: "Według findahelpline.com" reads like a quote; "Źródło:" states the source plainly. |
| `crisis.distance` [CR] | If the danger is to someone else, put distance between you and the other person if you can do so safely. | Jeśli zagrożenie dotyczy innej osoby, odsuń się od niej, o ile możesz zrobić to bezpiecznie. | Changed: Jeśli zagrożona jest inna osoba, odsuń się od niej, jeśli możesz to zrobić bezpiecznie. → Jeśli zagrożenie dotyczy innej osoby, odsuń się od niej, o ile możesz zrobić to bezpiecznie. — Reason: Removed the double "jeśli … jeśli"; "zagrożenie dotyczy innej osoby" is clearer about who is at risk. |
| `crisis.findHelpline` [CR] | Find a helpline: findahelpline.com (needs internet) | Znajdź telefon wsparcia: findahelpline.com (wymaga internetu) | OK |
| `crisis.immediateDanger` [CR] | If you or someone else is in immediate danger | Jeśli tobie lub komuś innemu grozi bezpośrednie niebezpieczeństwo | OK |
| `crisis.noPlan` [CR] | No plan yet. You can write one in Safety when you feel calmer. | Nie ma jeszcze planu. Możesz go napisać w zakładce Bezpieczeństwo, gdy poczujesz się spokojniej. | OK |
| `crisis.region.general` [CR] | Showing general numbers. | Pokazujemy ogólne numery. | OK |
| `crisis.region.none` [CR] | No saved numbers for %@. Showing general numbers. | Brak zapisanych numerów dla kraju: %@. Pokazujemy ogólne numery. | OK |
| `crisis.region.numbersFor` [CR] | Numbers for %1$@. Checked %2$@. | Numery dla kraju: %1$@. Sprawdzone %2$@. | OK |
| `crisis.talkNow` [CR] | Talk to someone now | Porozmawiaj z kimś teraz | OK |
| `crisis.text` [CR] | Text %@ | Wyślij SMS na %@ | Changed: SMS: %@ → Wyślij SMS na %@ — Reason: Natural phrasing for texting a number ("Wyślij SMS na 50808"), matching crisis.call. |
| `crisis.title` [CR] | Get help now | Pomoc teraz | OK |
| `crisis.yourPlan` [CR] | Your safety plan | Twój plan bezpieczeństwa | OK |
| `danger.button` [CR] | I'm in danger | Potrzebuję pilnej pomocy | Changed: Jestem w niebezpieczeństwie → Potrzebuję pilnej pomocy — Reason: Open question 1: decided. See "Decisions". |
| `danger.button.hint` [CR] | Shows emergency numbers and your safety plan | Pokazuje numery alarmowe i twój plan bezpieczeństwa | OK |
| `home.dest.safety` [CR] | Safety | Bezpieczeństwo | OK |
| `home.nudge.text` [CR] | It might help to talk this through with a professional. Review your safety plan? | Może warto porozmawiać o tym ze specjalistą. Chcesz przejrzeć swój plan bezpieczeństwa? | OK |
| `onboarding.safety.text` [CR] | "I'm in danger" is on every calming screen. It shows your local emergency number (%@) and crisis lines. Calls go from your phone; Steady never contacts anyone. | Przycisk „Potrzebuję pilnej pomocy” jest na każdym ekranie wyciszenia. Pokazuje lokalny numer alarmowy (%@) i telefony wsparcia w kryzysie. Dzwonisz ze swojego telefonu. Steady nigdy z nikim się nie kontaktuje. | Changed: „Jestem w niebezpieczeństwie” jest na każdym ekranie wyciszenia. Pokazuje lokalny numer alarmowy (%@) i telefony wsparcia w kryzysie. Połączenia wykonujesz ze swojego telefonu; Steady nigdy z nikim się nie kontaktuje. → Przycisk „Potrzebuję pilnej pomocy” jest na każdym ekranie wyciszenia. Pokazuje lokalny numer alarmowy (%@) i telefony wsparcia w kryzysie. Dzwonisz ze swojego telefonu. Steady nigdy z nikim się nie kontaktuje. — Reason: Follows the new danger-button label (open question 1). Split the semicolon into two short sentences. |
| `onboarding.safety.title` [CR] | Help is one tap away | Pomoc jest zawsze pod ręką | Changed: Pomoc jest o jedno stuknięcie stąd → Pomoc jest zawsze pod ręką — Reason: "o jedno stuknięcie stąd" is a calque; "zawsze pod ręką" is the natural Polish phrase. |
| `plan.editor.caveat` [CR] | Plans are for calming yourself, not for pressuring anyone. | Plany mają pomagać ci się uspokoić, a nie wywierać presję na innych. | Changed: Plany służą do uspokajania siebie, a nie do wywierania presji na kogokolwiek. → Plany mają pomagać ci się uspokoić, a nie wywierać presję na innych. — Reason: "do uspokajania siebie" is unnatural; simpler sentence. |
| `plan.intro` [CR] | This is your plan. It stays on this device. Fill in only what helps. | To twój plan. Zostaje na tym urządzeniu. Wpisz tylko to, co pomaga. | OK |
| `plan.p.coping` [CR] | For example: walk, music, cold water on hands | Na przykład: spacer, muzyka, zimna woda na dłonie | OK |
| `plan.p.distractions` [CR] | Places and people | Miejsca i osoby | OK |
| `plan.p.namesNumbers` [CR] | Names and numbers | Imiona i numery | OK |
| `plan.p.saferSpace` [CR] | Steps you choose | Kroki, które wybierasz | OK |
| `plan.p.warningSigns` [CR] | Thoughts, feelings, situations | Myśli, uczucia, sytuacje | OK |
| `plan.q.coping` [CR] | What can you do on your own to cope? | Co możesz zrobić samodzielnie, żeby sobie poradzić? | OK |
| `plan.q.distractions` [CR] | Where can you go, or who can distract you? | Dokąd możesz pójść albo kto może odwrócić twoją uwagę? | OK |
| `plan.q.people` [CR] | Who can you ask for help? | Kogo możesz poprosić o pomoc? | OK |
| `plan.q.professionals` [CR] | Professionals or services you can call | Specjaliści lub służby, do których możesz zadzwonić | OK |
| `plan.q.reasons` [CR] | Reasons to keep going | Powody, żeby się nie poddawać | Changed: Powody, żeby iść dalej → Powody, żeby się nie poddawać — Reason: "Powody, żeby iść dalej" is a calque and vague. "Powody, żeby się nie poddawać" is natural and keeps the gentle, non-explicit tone of the source. |
| `plan.q.saferSpace` [CR] | How could you make your space safer? | Jak możesz sprawić, żeby twoje otoczenie było bezpieczniejsze? | OK |
| `plan.q.warningSigns` [CR] | What are your warning signs? | Jakie są twoje sygnały ostrzegawcze? | OK |
| `plan.row.coping` [CR] | Things I can do on my own | Co mogę zrobić samodzielnie | OK |
| `plan.row.distractions` [CR] | Places and people that distract me | Miejsca i osoby, które odwracają moją uwagę | OK |
| `plan.row.people` [CR] | People I can ask for help | Osoby, które mogę poprosić o pomoc | OK |
| `plan.row.professionals` [CR] | Professionals and services | Specjaliści i służby | OK |
| `plan.row.saferSpace` [CR] | Making my space safer | Bezpieczniejsze otoczenie | OK |
| `plan.row.warningSigns` [CR] | Warning signs | Sygnały ostrzegawcze | OK |
| `safety.about` [CR] | About this app | O aplikacji | OK |
| `safety.myPlan` [CR] | My safety plan | Mój plan bezpieczeństwa | OK |

## Danger check

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `danger.intro` [CR] | Pause. You opened this. That's a first step. | Chwila oddechu. Otwarcie tego ekranu to już pierwszy krok. | Changed: Chwila przerwy. Otwarcie tego to już pierwszy krok. → Chwila oddechu. Otwarcie tego ekranu to już pierwszy krok. — Reason: "Chwila przerwy" means "a break" (clashes with the Break exercise); "Chwila oddechu" means "take a moment". "Otwarcie tego" was vague: "tego ekranu". |
| `danger.no` [CR] | No | Nie | OK |
| `danger.notSure` [CR] | Not sure | Nie wiem | OK |
| `danger.question` [CR] | Are you or anyone else in danger right now? | Czy tobie lub komuś innemu grozi teraz niebezpieczeństwo? | OK |
| `danger.yes` [CR] | Yes | Tak | OK |

## Disclaimers and "not a diagnosis"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `detail.beforeStart` [CR] | Before you start | Zanim zaczniesz | OK |
| `detail.healthySamples` [CR] | Studied mostly in people without ADHD or BPD. | Badane głównie u osób bez ADHD i bez BPD. | OK |
| `detail.noInMomentTrials` [CR] | No technique here has been tested as an in-the-moment tool in ADHD or BPD. | Żadnej z tych technik nie badano jako pomocy w trudnej chwili przy ADHD ani BPD. | OK |
| `detail.oftenSuits` [CR] | Often suits: %@ | Często pasuje przy %@ | Changed: Często pasuje: %@ → Często pasuje przy %@ — Reason: Reads naturally with the shorter fit chips: "Często pasuje przy ADHD, BPD". |
| `disclaimer.text` [CR] | Steady is a practice aid to use alongside care, not treatment. It is not a medical device, not a diagnosis and not an emergency service. It does not monitor you and cannot send help. If you are in danger, call your local emergency number. For ongoing support, talk to a doctor or therapist. | Steady pomaga ćwiczyć obok opieki specjalistów – to wsparcie, a nie leczenie. To nie jest wyrób medyczny, nie stawia diagnozy i nie jest służbą ratunkową. Nie monitoruje cię i nie może wezwać pomocy. Jeśli grozi ci niebezpieczeństwo, zadzwoń pod lokalny numer alarmowy. Po stałe wsparcie zwróć się do lekarza albo terapeuty. | Changed: Steady to pomoc do ćwiczeń, z której korzystasz obok opieki specjalistów, a nie leczenie. To nie jest wyrób medyczny, nie stawia diagnozy i nie jest służbą ratunkową. Nie monitoruje cię i nie może wezwać pomocy. Jeśli grozi ci niebezpieczeństwo, zadzwoń na lokalny numer alarmowy. Po stałe wsparcie zwróć się do lekarza albo terapeuty. → Steady pomaga ćwiczyć obok opieki specjalistów – to wsparcie, a nie leczenie. To nie jest wyrób medyczny, nie stawia diagnozy i nie jest służbą ratunkową. Nie monitoruje cię i nie może wezwać pomocy. Jeśli grozi ci niebezpieczeństwo, zadzwoń pod lokalny numer alarmowy. Po stałe wsparcie zwróć się do lekarza albo terapeuty. — Reason: First sentence was convoluted ("pomoc do ćwiczeń, z której korzystasz obok opieki specjalistów, a nie leczenie"). "zadzwoń pod" to match emergency-service phrasing. Still contains "nie leczenie" and "numer alarmowy" (unit test). |
| `fit.adhd` [CR] | ADHD-friendly | ADHD | Changed: Przyjazne przy ADHD → ADHD — Reason: "Przyjazne przy ADHD" is not idiomatic and produced "Często pasuje: Przyjazne przy ADHD". The filter header is now "Często pasuje przy" and the chip is just "ADHD". |
| `fit.bpd` [CR] | BPD-friendly | BPD | Changed: Przyjazne przy BPD → BPD — Reason: As fit.adhd. |
| `onboarding.about.text` [CR] | Does any of this describe you? This only changes how the app is set up. It isn't a diagnosis, and you never have to answer. | Czy coś z tego do ciebie pasuje? To wpływa tylko na ustawienia aplikacji. To nie jest diagnoza i nigdy nie musisz odpowiadać. | Changed: Czy coś z tego cię opisuje? To zmienia tylko ustawienia aplikacji. To nie jest diagnoza i nigdy nie musisz odpowiadać. → Czy coś z tego do ciebie pasuje? To wpływa tylko na ustawienia aplikacji. To nie jest diagnoza i nigdy nie musisz odpowiadać. — Reason: "Czy coś z tego cię opisuje?" is stiff; "do ciebie pasuje" is natural. "wpływa tylko na ustawienia" is more accurate than "zmienia tylko ustawienia". |
| `onboarding.about.title` [CR] | Make it yours (optional) | Dopasuj do siebie (opcjonalnie) | OK |
| `profile.adhd` [CR] | ADHD | ADHD | OK |
| `profile.both` [CR] | Both | Jedno i drugie | OK |
| `profile.bpd` [CR] | BPD | BPD (borderline) | OK |
| `profile.none` [CR] | None | Nic z tego | OK |
| `profile.preferNotToSay` [CR] | Prefer not to say | Wolę nie odpowiadać | Changed: Wolę nie mówić → Wolę nie odpowiadać — Reason: "Wolę nie odpowiadać" is the standard Polish form-option wording. |
| `settings.describesMe` [CR] | Describes me | Co do mnie pasuje | Changed: Opisuje mnie → Co do mnie pasuje — Reason: Picker label; "Co do mnie pasuje" matches onboarding. |
| `settings.profileNote` [CR] | Optional. This only changes how the app is set up for you. It isn't a diagnosis. | Opcjonalnie. To wpływa tylko na ustawienia aplikacji. To nie jest diagnoza. | Changed: Opcjonalnie. To zmienia tylko ustawienia aplikacji. To nie jest diagnoza. → Opcjonalnie. To wpływa tylko na ustawienia aplikacji. To nie jest diagnoza. — Reason: As onboarding.about.text. |
| `stats.footer` [CR] | These numbers come only from what you entered. They are not an assessment. | Te liczby pochodzą tylko z tego, co wpisujesz. Nie są oceną ciebie ani twojego stanu. | Changed: Te liczby pochodzą tylko z tego, co wpisujesz. To nie jest ocena. → Te liczby pochodzą tylko z tego, co wpisujesz. Nie są oceną ciebie ani twojego stanu. — Reason: "ocena" also means the user's 0-10 rating in this app, so "To nie jest ocena" was ambiguous. Now says the numbers do not judge the person or their state. |

## Abuse caveat, breaks and "get some distance"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `choose.breakCaveat` [CR] | A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away. | Przerwa służy do tego, żeby ochłonąć, a nie żeby kogoś kontrolować. Jeśli ktoś cię kontroluje lub straszy, wsparcie znajdziesz jednym stuknięciem. | Changed: Przerwa służy do ochłonięcia, a nie do kontrolowania kogokolwiek. Jeśli ktoś cię kontroluje lub straszy, wsparcie jest o jedno stuknięcie stąd. → Przerwa służy do tego, żeby ochłonąć, a nie żeby kogoś kontrolować. Jeśli ktoś cię kontroluje lub straszy, wsparcie znajdziesz jednym stuknięciem. — Reason: Calque of "one tap away" ("o jedno stuknięcie stąd" is not idiomatic); "znajdziesz jednym stuknięciem" is natural. Also simpler structure ("żeby ochłonąć, a nie żeby kogoś kontrolować"). |
| `choose.opposite` [CR] | Do the opposite of the urge, if it's safe and kind to you | Zrób odwrotnie, niż podpowiada impuls – jeśli to bezpieczne i dobre dla ciebie | Changed: Zrób odwrotnie niż impuls, jeśli to bezpieczne i życzliwe dla ciebie → Zrób odwrotnie, niż podpowiada impuls – jeśli to bezpieczne i dobre dla ciebie — Reason: "życzliwe dla ciebie" is a calque of "kind to you" and odd for an action; "dobre dla ciebie" is plain. Comma before "niż" + verb clause. |
| `distance.stepAway` [CR] | I'm stepping away | Wychodzę na chwilę | Changed: Odchodzę na chwilę → Wychodzę na chwilę — Reason: Matches distance.title ("Wychodzę na chwilę"). |
| `distance.text` [CR] | If you can, leave the room or step away for a few minutes. Take your phone. Breathe out slowly as you go. | Jeśli możesz, wyjdź z pokoju albo odsuń się na kilka minut. Weź telefon. Idąc, powoli wydychaj powietrze. | Changed: Jeśli możesz, wyjdź z pokoju albo odejdź na kilka minut. Weź telefon. Idąc, powoli wydychaj powietrze. → Jeśli możesz, wyjdź z pokoju albo odsuń się na kilka minut. Weź telefon. Idąc, powoli wydychaj powietrze. — Reason: "odejdź" can read as "go away"; "odsuń się" is neutral. |
| `distance.title` [CR] | Get some distance | Wyjdź na chwilę | Changed: Złap dystans → Wyjdź na chwilę — Reason: "Złap dystans" is an idiom for gaining mental perspective, not physical distance. "Wyjdź na chwilę" is literal and plain. |
| `exercise.oppositeAction.step.0` [CR] | What does the urge want you to do? | Co impuls każe ci zrobić? | OK |
| `exercise.oppositeAction.step.1` [CR] | Is the opposite safe and kind to you? If not, choose a break or reach out. | Czy zrobienie odwrotnie jest bezpieczne i dobre dla ciebie? Jeśli nie, wybierz przerwę albo odezwij się do kogoś. | Changed: Czy przeciwieństwo jest bezpieczne i życzliwe dla ciebie? Jeśli nie, wybierz przerwę albo odezwij się do kogoś. → Czy zrobienie odwrotnie jest bezpieczne i dobre dla ciebie? Jeśli nie, wybierz przerwę albo odezwij się do kogoś. — Reason: "życzliwe dla ciebie" is a calque of "kind to you" and odd for an action; "dobre dla ciebie" is plain. Comma before "niż" + verb clause. "przeciwieństwo" was abstract; "zrobienie odwrotnie" is concrete. |
| `exercise.oppositeAction.step.2` [CR] | Try a small piece for a few minutes. Speak slowly. Take a walk. Talk to someone you trust. | Zacznij od czegoś małego, na kilka minut. Mów wolno. Idź na spacer. Porozmawiaj z kimś, komu ufasz. | Changed: Spróbuj małego kroku przez kilka minut. Mów wolno. Idź na spacer. Porozmawiaj z kimś, komu ufasz. → Zacznij od czegoś małego, na kilka minut. Mów wolno. Idź na spacer. Porozmawiaj z kimś, komu ufasz. — Reason: "Spróbuj małego kroku" is a calque of "try a small piece". |
| `exercise.oppositeAction.step.3` [CR] | You can stop any time. You're in charge. | Możesz przerwać w każdej chwili. To ty decydujesz. | OK |
| `exercise.oppositeAction.warning.0` [CR] | Only if it is safe and kind to you. Never to reconcile with someone who hurts you. | Tylko jeśli to bezpieczne i dobre dla ciebie. Nigdy po to, żeby godzić się z kimś, kto cię krzywdzi. | Changed: Tylko jeśli to bezpieczne i życzliwe dla ciebie. Nigdy po to, żeby godzić się z kimś, kto cię krzywdzi. → Tylko jeśli to bezpieczne i dobre dla ciebie. Nigdy po to, żeby godzić się z kimś, kto cię krzywdzi. — Reason: "życzliwe dla ciebie" is a calque of "kind to you" and odd for an action; "dobre dla ciebie" is plain. Comma before "niż" + verb clause. |
| `exercise.reachOut.step.0` [CR] | Who could you contact? Add trusted people in Safety. | Do kogo możesz się odezwać? Zaufane osoby dodasz w zakładce Bezpieczeństwo. | Changed: Do kogo możesz się odezwać? Zaufane osoby dodasz w Bezpieczeństwie. → Do kogo możesz się odezwać? Zaufane osoby dodasz w zakładce Bezpieczeństwo. — Reason: "w Bezpieczeństwie" is odd; tab is named as elsewhere ("w zakładce Bezpieczeństwo"). |
| `exercise.reachOut.step.1` [CR] | Text idea: "I'm having a hard time. Can you check in with me?" | Pomysł na SMS: „Mam trudny moment. Możesz się do mnie odezwać?” | OK |
| `exercise.reachOut.step.2` [CR] | Messages will open. You press Send. | Otworzą się Wiadomości. To ty naciskasz Wyślij. | OK |
| `exercise.reachOut.step.3` [CR] | In danger? Use "I'm in danger" any time. | Grozi ci niebezpieczeństwo? W każdej chwili użyj przycisku „Potrzebuję pilnej pomocy”. | Changed: W niebezpieczeństwie? W każdej chwili użyj „Jestem w niebezpieczeństwie”. → Grozi ci niebezpieczeństwo? W każdej chwili użyj przycisku „Potrzebuję pilnej pomocy”. — Reason: Follows the new danger-button label (open question 1). "W niebezpieczeństwie?" is a fragment; "Grozi ci niebezpieczeństwo?" is natural. |
| `exercise.reachOut.warning.0` [CR] | You send any message yourself. In danger? Use "I'm in danger". | Każdą wiadomość wysyłasz ty. Grozi ci niebezpieczeństwo? Użyj przycisku „Potrzebuję pilnej pomocy”. | Changed: Każdą wiadomość wysyłasz ty. W niebezpieczeństwie? Użyj „Jestem w niebezpieczeństwie”. → Każdą wiadomość wysyłasz ty. Grozi ci niebezpieczeństwo? Użyj przycisku „Potrzebuję pilnej pomocy”. — Reason: Follows the new danger-button label (open question 1). |
| `exercise.takeBreak.step.0` [CR] | It's okay to pause. You can say: "I need a break. I'll be back in 20 minutes." | Przerwa jest w porządku. Możesz powiedzieć: „Potrzebuję przerwy. Wrócę za 20 minut.” | Changed: Możesz zrobić przerwę. Możesz powiedzieć: „Potrzebuję przerwy. Wrócę za 20 minut.” → Przerwa jest w porządku. Możesz powiedzieć: „Potrzebuję przerwy. Wrócę za 20 minut.” — Reason: Removed the repeated "Możesz … Możesz"; "Przerwa jest w porządku" validates, as the English does. |
| `exercise.takeBreak.step.1` [CR] | Pick a time: 10 minutes, 20 minutes, or an hour. | Wybierz czas: 10 minut, 20 minut albo godzinę. | Changed: Wybierz czas: 10 minut, 20 minut albo godzina. → Wybierz czas: 10 minut, 20 minut albo godzinę. — Reason: Case: "wybierz … godzinę" (accusative), not "godzina". |
| `exercise.takeBreak.step.2` [CR] | Go somewhere safe. Do something calming. | Idź w bezpieczne miejsce. Zrób coś, co cię uspokaja. | OK |
| `exercise.takeBreak.step.3` [CR] | A break is to calm down. Not to punish or ignore anyone. | Przerwa jest po to, żeby ochłonąć. Nie po to, żeby kogoś karać albo ignorować. | OK |
| `exercise.takeBreak.step.4` [CR] | If someone makes you feel unsafe, you don't have to return. Support options are one tap away. | Jeśli przy kimś nie czujesz się bezpiecznie, nie musisz wracać. Wsparcie znajdziesz jednym stuknięciem. | Changed: Jeśli przy kimś nie czujesz się bezpiecznie, nie musisz wracać. Wsparcie jest o jedno stuknięcie stąd. → Jeśli przy kimś nie czujesz się bezpiecznie, nie musisz wracać. Wsparcie znajdziesz jednym stuknięciem. — Reason: Calque of "one tap away" ("o jedno stuknięcie stąd" is not idiomatic); "znajdziesz jednym stuknięciem" is natural. |
| `exercise.takeBreak.warning.0` [CR] | A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away. | Przerwa służy do tego, żeby ochłonąć, a nie żeby kogoś kontrolować. Jeśli ktoś cię kontroluje lub straszy, wsparcie znajdziesz jednym stuknięciem. | Changed: Przerwa służy do ochłonięcia, a nie do kontrolowania kogokolwiek. Jeśli ktoś cię kontroluje lub straszy, wsparcie jest o jedno stuknięcie stąd. → Przerwa służy do tego, żeby ochłonąć, a nie żeby kogoś kontrolować. Jeśli ktoś cię kontroluje lub straszy, wsparcie znajdziesz jednym stuknięciem. — Reason: Calque of "one tap away" ("o jedno stuknięcie stąd" is not idiomatic); "znajdziesz jednym stuknięciem" is natural. Same text as choose.breakCaveat. |
| `toolkit.breakScript` [CR] | Break script | Co powiedzieć, gdy robisz przerwę | OK |

## Health and physical-symptom warnings

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `cold.alert.message` [CR] | Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. Not sure? Skip it or ask your doctor. | Pomiń to, jeśli masz zaburzenia rytmu serca, chorobę serca lub płuc, problemy z ciśnieniem, napady drgawek albo jesteś w ciąży. Masz wątpliwości? Pomiń to albo zapytaj lekarza. | OK |
| `cold.alert.skip` [CR] | Skip this | Pomiń | OK |
| `cold.alert.title` [CR] | Cold can affect your heart | Zimno może wpływać na serce | OK |
| `exercise.breathSigh.step.0` [CR] | Breathe in through your nose. | Weź wdech nosem. | OK |
| `exercise.breathSigh.step.1` [CR] | Take one more small sip of air in. | Dobierz jeszcze mały łyk powietrza. | OK |
| `exercise.breathSigh.step.2` [CR] | Now sigh out slowly through your mouth. | Teraz powoli westchnij ustami. | OK |
| `exercise.breathSigh.step.3` [CR] | Again at your own pace. | Jeszcze raz, w swoim tempie. | OK |
| `exercise.breathSigh.step.4` [CR] | Dizzy or tingly? Breathe normally and stop. | Kręci się w głowie albo czujesz mrowienie? Oddychaj normalnie i przerwij. | OK |
| `exercise.breathSigh.step.5` [CR] | Well done. Let's check in. | Dobra robota. Sprawdźmy, jak się czujesz. | Changed: Dobra robota. Sprawdźmy, jak jest. → Dobra robota. Sprawdźmy, jak się czujesz. — Reason: "Sprawdźmy, jak jest" is vague; "jak się czujesz" matches the English and the spec ("Let's check how you feel"). |
| `exercise.breathSigh.warning.0` [CR] | Stop if you feel dizzy, tingly or have chest pain. Breathe normally. | Przerwij, jeśli kręci ci się w głowie, czujesz mrowienie albo ból w klatce piersiowej. Oddychaj normalnie. | OK |
| `exercise.breathSlowExhale.step.0` [CR] | Let's slow things down. Sit or stand comfortably. | Zwolnijmy trochę. Usiądź albo stań wygodnie. | OK |
| `exercise.breathSlowExhale.step.1` [CR] | Breathe in through your nose. Follow the circle. | Weź wdech nosem. Patrz na koło. | OK |
| `exercise.breathSlowExhale.step.2` [CR] | Now breathe out slowly. Make it longer. | Teraz powoli wydychaj. Niech wydech będzie dłuższy. | OK |
| `exercise.breathSlowExhale.step.3` [CR] | Count each breath out: one, two, three. At five, start again. | Licz wydechy: jeden, dwa, trzy… Po piątym zacznij od nowa. | Changed: Licz każdy wydech: raz, dwa, trzy. Przy pięciu zacznij od nowa. → Licz wydechy: jeden, dwa, trzy… Po piątym zacznij od nowa. — Reason: "Przy pięciu" is unnatural; "Po piątym" is how Polish counts. "jeden, dwa, trzy" for counting. |
| `exercise.breathSlowExhale.step.4` [CR] | You're doing fine. Your own pace is okay. | Dobrze ci idzie. Twoje tempo jest w porządku. | OK |
| `exercise.breathSlowExhale.step.5` [CR] | Dizzy or tingly? Breathe normally. Or switch. | Kręci się w głowie albo czujesz mrowienie? Oddychaj normalnie. Albo zmień ćwiczenie. | OK |
| `exercise.breathSlowExhale.step.6` [CR] | Well done. Let's check how you feel. | Dobra robota. Sprawdźmy, jak się czujesz. | OK |
| `exercise.breathSlowExhale.warning.0` [CR] | Stop if you feel dizzy, tingly or have chest pain. Breathe normally. | Przerwij, jeśli kręci ci się w głowie, czujesz mrowienie albo ból w klatce piersiowej. Oddychaj normalnie. | OK |
| `exercise.breathSlowExhale.warning.1` [CR] | Focusing on the breath can feel uncomfortable with panic or trauma. You can switch any time. | Skupienie na oddechu może być nieprzyjemne przy panice lub traumie. W każdej chwili możesz zmienić ćwiczenie. | OK |
| `exercise.breathSlowExhale.warning.2` [CR] | This is not a treatment. | To nie jest leczenie. | OK |
| `exercise.coldCheeks.note` [CR] | Preliminary. Not tested for anger, ADHD or BPD. Needs a health check first. Never suggested automatically. | Wstępne dowody. Nie badano przy złości, ADHD ani BPD. Najpierw trzeba przeczytać ostrzeżenie zdrowotne. Aplikacja nigdy nie proponuje tego ćwiczenia sama. | Changed: Wstępne dowody. Nie badano przy złości, ADHD ani BPD. Najpierw wymaga sprawdzenia zdrowia. Nigdy nie jest proponowane automatycznie. → Wstępne dowody. Nie badano przy złości, ADHD ani BPD. Najpierw trzeba przeczytać ostrzeżenie zdrowotne. Aplikacja nigdy nie proponuje tego ćwiczenia sama. — Reason: "wymaga sprawdzenia zdrowia" is unclear (sounds like a medical exam); it means the in-app health warning. "Nigdy nie jest proponowane automatycznie" was passive and agreed with nothing. |
| `exercise.coldCheeks.step.0` [CR] | Get a cold pack or a cold, wet cloth. Not ice on skin. | Weź zimny okład albo zimną, mokrą ściereczkę. Nie przykładaj lodu prosto do skóry. | Changed: Weź zimny okład albo zimną, mokrą ściereczkę. Nie lód na skórę. → Weź zimny okład albo zimną, mokrą ściereczkę. Nie przykładaj lodu prosto do skóry. — Reason: "Nie lód na skórę" is a fragment; a full instruction is clearer for a safety point. |
| `exercise.coldCheeks.step.1` [CR] | Hold it on your cheeks and under your eyes. | Przyłóż okład do policzków i pod oczy. | Changed: Przyłóż go do policzków i pod oczy. → Przyłóż okład do policzków i pod oczy. — Reason: "go" did not agree with "ściereczkę" (feminine). Named the object. |
| `exercise.coldCheeks.step.2` [CR] | Keep breathing normally. Don't hold your breath. | Oddychaj normalnie. Nie wstrzymuj oddechu. | OK |
| `exercise.coldCheeks.step.3` [CR] | Hold for about 30 seconds. Stop if you feel unwell. | Trzymaj około 30 sekund. Przerwij, jeśli źle się poczujesz. | OK |
| `exercise.coldCheeks.step.4` [CR] | Remove it. Notice your heartbeat. Let's check in. | Odłóż okład. Zauważ bicie serca. Sprawdźmy, jak się czujesz. | Changed: Odłóż okład. Zauważ bicie serca. Sprawdźmy, jak jest. → Odłóż okład. Zauważ bicie serca. Sprawdźmy, jak się czujesz. — Reason: "Sprawdźmy, jak jest" is vague; "jak się czujesz" matches the English and the spec ("Let's check how you feel"). |
| `exercise.coldCheeks.warning.0` [CR] | Cold can affect your heart. | Zimno może wpływać na serce. | OK |
| `exercise.coldCheeks.warning.1` [CR] | Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. | Pomiń to, jeśli masz zaburzenia rytmu serca, chorobę serca lub płuc, problemy z ciśnieniem, napady drgawek albo jesteś w ciąży. | OK |
| `exercise.coldCheeks.warning.2` [CR] | No submersion, no breath-holding, no ice straight on skin. | Bez zanurzania twarzy, bez wstrzymywania oddechu, bez lodu bezpośrednio na skórze. | OK |
| `exercise.coldCheeks.warning.3` [CR] | Not sure? Skip it or ask your doctor. | Masz wątpliwości? Pomiń to albo zapytaj lekarza. | OK |
| `exercise.playLater.step.0` [CR] | This is for a calm moment, not the peak. | To na spokojną chwilę, nie na szczyt emocji. | OK |
| `exercise.playLater.step.1` [CR] | Pick something playful or social: a ball game, a class, dancing, a walk with a friend. | Wybierz coś dla zabawy lub z innymi: grę w piłkę, zajęcia, taniec, spacer z kimś bliskim. | Changed: Wybierz coś dla zabawy lub z innymi: grę w piłkę, zajęcia, taniec, spacer z przyjacielem. → Wybierz coś dla zabawy lub z innymi: grę w piłkę, zajęcia, taniec, spacer z kimś bliskim. — Reason: "z przyjacielem" is masculine; "z kimś bliskim" is gender-neutral. |
| `exercise.playLater.step.2` [CR] | Keep it fun. It's not about burning off anger. | Niech to będzie przyjemne. Nie chodzi o wyładowanie złości. | OK |
| `exercise.playLater.step.3` [CR] | Stop if you feel more wound up. That's useful to know. | Przerwij, jeśli napięcie rośnie. To też ważna informacja. | Changed: Przerwij, jeśli czujesz coraz większe nakręcenie. Dobrze to wiedzieć. → Przerwij, jeśli napięcie rośnie. To też ważna informacja. — Reason: "czujesz coraz większe nakręcenie" is awkward; uses the app's term "napięcie". |
| `exercise.playLater.warning.0` [CR] | Not for the heat of the moment. Use it when you feel 3 or lower. | Nie na chwilę, gdy emocje są najsilniejsze. Korzystaj, gdy natężenie jest na poziomie 3 lub niżej. | Changed: Nie na chwilę, gdy emocje są najsilniejsze. Korzystaj, gdy czujesz 3 lub mniej. → Nie na chwilę, gdy emocje są najsilniejsze. Korzystaj, gdy natężenie jest na poziomie 3 lub niżej. — Reason: "gdy czujesz 3" is not Polish; the 0-10 scale is "natężenie" everywhere. |
| `exercise.playLater.warning.1` [CR] | Skip solo running when you're angry: in studies it tended to raise anger. | Gdy czujesz złość, pomiń samotne bieganie: w badaniach raczej ją zwiększało. | OK |
| `exercise.playLater.warning.2` [CR] | Check with your doctor if you have a heart condition or an injury. | Skonsultuj się z lekarzem, jeśli masz chorobę serca albo uraz. | OK |
| `regulate.breatheNormally` [CR] | Breathe normally. You're okay to stop. | Oddychaj normalnie. Możesz przerwać. | OK |
| `regulate.dizzy` [CR] | I feel dizzy, tingly or have chest pain | Kręci mi się w głowie, czuję mrowienie albo ból w klatce piersiowej | Changed: Kręci mi się w głowie, czuję mrowienie albo ból w klatce → Kręci mi się w głowie, czuję mrowienie albo ból w klatce piersiowej — Reason: "ból w klatce" is colloquial and inconsistent with the warnings ("ból w klatce piersiowej"). |
| `regulate.expectation` [CR] | In the heat of the moment, calming can feel weaker. That's normal. Keep going, or get some distance. | Gdy emocje są najsilniejsze, wyciszenie może działać słabiej. To normalne. Kontynuuj albo wyjdź na chwilę. | Changed: Gdy emocje są najsilniejsze, wyciszenie może działać słabiej. To normalne. Kontynuuj albo złap dystans. → Gdy emocje są najsilniejsze, wyciszenie może działać słabiej. To normalne. Kontynuuj albo wyjdź na chwilę. — Reason: "złap dystans" replaced as in distance.title. |
| `settings.coldCheckAgain` [CR] | Show the cold-exposure health check again | Pokaż ponownie ostrzeżenie zdrowotne o zimnie | OK |

## Validation lines (Understand stage)

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `understand.allowed` [CR] | %@ is allowed here. | %@ może tu być. | Changed: %@ – to uczucie może tu być. → %@ może tu być. — Reason: "%@ – to uczucie może tu być" was clunky; "Złość może tu być." works for every feeling word (the "not sure" case uses understand.allowedAny). |
| `understand.allowedAny` [CR] | Whatever you feel is allowed here. | Cokolwiek czujesz, może tu być. | OK |
| `understand.hardToCarry` [CR] | Feelings like this are hard to carry. You're getting through it. | Takie uczucia trudno unieść. Przechodzisz przez to. | Changed: Takie uczucia są ciężkie. Przechodzisz przez to. → Takie uczucia trudno unieść. Przechodzisz przez to. — Reason: "Takie uczucia są ciężkie" lost "to carry"; "trudno unieść" keeps the validating image. |

## Other safety-related copy

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `exercise.oneMinuteAnchor.note` [CR] | Preliminary: brief attention practice, mostly lab studies in people without ADHD. A practice, not a treatment. | Wstępne dowody: krótki trening uwagi, głównie badania laboratoryjne u osób bez ADHD. To ćwiczenie, a nie leczenie. | OK |
| `exercise.tenseRelease.note` [CR] | Moderate for relaxation as a group: in an anger meta-analysis, relaxation activities lowered anger. This exact routine has no separate estimate. Not tested in ADHD or BPD; studied sessions were 5 minutes or longer. | Umiarkowane dowody dla relaksacji jako grupy metod: w metaanalizie badań nad złością ćwiczenia relaksacyjne zmniejszały złość. Ta konkretna wersja nie ma osobnego wyniku. Nie badano jej u osób z ADHD ani BPD; badane sesje trwały 5 minut lub dłużej. | OK |
| `settings.country` [CR] | Country for emergency numbers | Kraj dla numerów alarmowych | OK |
| `settings.privacy.note` [CR] | Everything stays on this iPhone. No accounts, no tracking, no network. Emergency Mode and crisis numbers work while locked. | Wszystko zostaje na tym iPhonie. Bez kont, bez śledzenia, bez internetu. Kroki wyciszenia i numery pomocowe działają także na zablokowanym telefonie. | Changed: Wszystko zostaje na tym iPhonie. Bez kont, bez śledzenia, bez internetu. Tryb wyciszenia i numery pomocowe działają także przy blokadzie. → Wszystko zostaje na tym iPhonie. Bez kont, bez śledzenia, bez internetu. Kroki wyciszenia i numery pomocowe działają także na zablokowanym telefonie. — Reason: "Tryb wyciszenia" can be heard as the iPhone silent mode ("wyciszenie"). Emergency Mode is now called "kroki wyciszenia" (as in Settings and the crisis screen). "przy blokadzie" was unclear. |
| `settings.sensoryMode` [CR] | Sensory overload or dissociation mode | Tryb przy przeciążeniu zmysłów lub dysocjacji | OK |
| `settings.sensoryMode.note` [CR] | Suggests outside anchors first, avoids body-focused steps, and turns off breathing pulses. | Najpierw proponuje skupienie na otoczeniu, unika kroków skupionych na ciele i wyłącza wibracje oddechu. | OK |

## Crisis data (`Steady/Resources/crisis_resources.json`)

Numbers and proper names are data and are not translated. Only the descriptive fields below have a Polish version (`labelPl`, `namePl`, `notePl`). Polish lines were verified against gov.pl on 2026-12-10 (see rows below); Italian Telefono Amico and Telefono Azzurro were added.

| Field | English | Polish | Reviewer notes |
|---|---|---|---|
| fallback.note [CR] | 112 works across the EU and in many other countries. If it does not connect, call your local emergency number. findahelpline.com lists support lines in many countries (needs internet). | 112 działa w całej UE i w wielu innych krajach. Jeśli nie można się połączyć, zadzwoń na lokalny numer alarmowy. Na findahelpline.com znajdziesz telefony wsparcia w wielu krajach (wymaga internetu). | OK (not changed; numbers are verified separately) |
| emergency label [CR] | Emergency | Numer alarmowy | OK (not changed; numbers are verified separately) |
| line note [CR] | English and French | Po angielsku i po francusku | OK (not changed; numbers are verified separately) |
| emergency label [CR] | NHS 111, mental health option | NHS 111, opcja zdrowia psychicznego | OK (not changed; numbers are verified separately) |
| line note [CR] | Free to call | Bezpłatne połączenie | OK (not changed; numbers are verified separately) |
| line note [CR] | For people under 19 | Dla osób poniżej 19 lat | OK (not changed; numbers are verified separately) |
| line name (IE, 50808) [CR] | Text line | Linia SMS | OK (not changed; numbers are verified separately) |
| line note [CR] | Text HELLO to 50808 | Wyślij SMS o treści HELLO na 50808 | OK (not changed; numbers are verified separately) |
| line note [CR] | For children and young people | Dla dzieci i młodzieży | OK (not changed; numbers are verified separately) |
| emergency label [CR] | SAMU | SAMU (pogotowie) | OK (not changed; numbers are verified separately) |
| line name (FR, 3114) [CR] | 3114 Suicide prevention | 3114 Zapobieganie samobójstwom | OK (not changed; numbers are verified separately) |
| line note [CR] | Free, health professionals | Bezpłatnie, specjaliści ochrony zdrowia | OK (not changed; numbers are verified separately) |
| line note [CR] | Free | Bezpłatnie | OK (not changed; numbers are verified separately) |
| line name (RU, +7 495 989-50-50) [CR] | EMERCOM psychological help | Pomoc psychologiczna EMERCOM | OK (not changed; numbers are verified separately) |
| line name (RU, 8-800-2000-122) [CR] | Children and teens helpline | Telefon zaufania dla dzieci i nastolatków | OK (not changed; numbers are verified separately) |
| line note [CR] | Children and teens only | Tylko dla dzieci i nastolatków | OK (not changed; numbers are verified separately) |
| line note [CR] | Temporarily not accepting calls or chats | Chwilowo nie przyjmuje połączeń ani czatów | OK (not changed; numbers are verified separately) |
| line name (PL, 116 123) [CR] | Helpline for adults | Telefon zaufania dla dorosłych | OK. Now `verified` (gov.pl), 24/7. New note (`notePl`): "Dla osób dorosłych. Dyżury pełni Niebieska Linia IPZ PTP (na zlecenie NASK)." Please check wording. |
| line name (PL, 116 111) [CR] | Helpline for children and young people | Telefon zaufania dla dzieci i młodzieży | OK. Now `verified` (gov.pl), 24/7. New `notePl`: "Bezpłatny i anonimowy. Prowadzi Fundacja Dajemy Dzieciom Siłę." |
| line name (PL, 800 70 2222) [CR] | Support Centre for adults in mental health crisis | Centrum Wsparcia dla osób dorosłych w kryzysie psychicznym | Changed: Wsparcie w kryzysie psychicznym → Centrum Wsparcia dla osób dorosłych w kryzysie psychicznym — Reason: official name from gov.pl (Ministry of Health); the audience (adults only) was missing. Now `verified`, 24/7, free. New `notePl`: "Dla osób dorosłych. Bezpłatnie. Prowadzi Fundacja ITAKA." This resolves open question 4. |
| emergency label (PL, 999) [CR] | Ambulance | Pogotowie ratunkowe | Added: 999 (MoH page: "dzwoń na pogotowie ratunkowe"), `verified`. |
| line notes (KZ 111, JP 0570-064-556, GB Shout, IT lines) [CR] | see `crisis_resources.json` | KZ: "Centrum kontaktowe w sprawach rodziny oraz praw kobiet i dzieci. To nie jest ogólny telefon zaufania w kryzysie suicydalnym."; JP: "Łączy z lokalną prefekturalną linią zdrowia psychicznego. Godziny zależą od regionu. Nie działa z telefonów IP 050. Połączenie jest płatne."; GB: "Wyślij SMS o treści SHOUT na 85258. Bezpłatnie"; IT: "Bezpłatnie", "Dla dzieci i młodzieży do 18 lat oraz dorosłych" | Added 2026-12-10: new or changed Polish notes for verified lines. Please check wording. |
| emergency label [CR] | Medical emergency | Pogotowie ratunkowe | OK (not changed; numbers are verified separately) |
| line name (KZ, 111) [CR] | Counselling for women and children | Poradnictwo dla kobiet i dzieci | OK (not changed; numbers are verified separately) |
| line name (BY, 133) [CR] | Helpline | Telefon zaufania | OK (not changed; numbers are verified separately) |
| line name (BY, +375 17 311-00-99) [CR] | Minsk helpline | Telefon zaufania w Mińsku | OK (not changed; numbers are verified separately) |
| line note [CR] | Limited hours | W ograniczonych godzinach | OK (not changed; numbers are verified separately) |
| emergency label [CR] | Emergency (SAMU) | Pogotowie (SAMU) | OK (not changed; numbers are verified separately) |
| emergency label [CR] | Police | Policja | OK (not changed; numbers are verified separately) |
