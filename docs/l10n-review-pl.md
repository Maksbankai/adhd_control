# Polish copy: clinical review list

Polish (`pl`) is the app's default language; English (`en`) is the source language of `Steady/Resources/Localizable.xcstrings` and an option in Settings ("Język / Language").

This file lists the **safety-critical** strings for review by a Polish-speaking clinician. Every row is marked **[CR]** (clinical review required before release). The same rows carry a `[CR]` comment in the String Catalog. 141 catalogue strings plus the crisis-data fields are listed.

How the Polish was written (please check it holds):
- Informal "ty" form, short sentences, plain words, no DBT or other therapy names (STOP, "opposite action", DBT, PMR, TIPP and "uważność" are not used in exercise copy; a unit test checks this).
- Validating and non-judgemental. Never "irracjonalne", "dramatyzujesz", "przesadzasz", "histeria", "po prostu", "powinieneś/powinnaś", or "uspokój się" as an order (a unit test checks the whole Polish catalogue for these). The Home button is first person ("MUSZĘ SIĘ USPOKOIĆ"), not an order.
- Gender-neutral where Polish allows it: no 2nd-person past tense ("Udało ci się przez to przejść", not "Przeszedłeś/aś"). Remaining gendered forms are listed in "Known compromises" below.
- "Emergency Mode" is "tryb wyciszenia" (calming mode) to avoid confusion with emergency services; "I'm in danger" is "Jestem w niebezpieczeństwie".
- Crisis copy is short and direct; it never claims the app monitors anyone or sends help.

Questions for the reviewer:
1. Is "Jestem w niebezpieczeństwie" the right label for the danger button, or would "Grozi mi niebezpieczeństwo" / "Potrzebuję pomocy teraz" be clearer?
2. "BPD (borderline)" as the self-description chip: acceptable, or prefer "zaburzenie osobowości z pogranicza"?
3. "Wyzwalacz" for "trigger": natural enough, or prefer "Co mnie uruchamia" / "Spust"?
4. Polish crisis lines: 116 123 (adults), 116 111 (children and young people) and 800 70 2222 (crisis support centre) are shown from the bundled data with status "directory". Please confirm the Polish descriptions and whether 800 70 2222 should be described as "Centrum Wsparcia dla Osób Dorosłych w Kryzysie Psychicznym".

Known compromises:
- `plan.q.coping` uses "samodzielnie" to avoid "sam/sama".
- Placeholders such as "Imię" and user-typed if-then plans ("Jeśli %1$@, to %2$@.") rely on the user writing in first person.
- Exercise names were adapted, not literally translated (e.g. "Sort it" → "Wymieniaj").

## Crisis screen and "I'm in danger"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `choose.safetyPlan` [CR] | Your safety plan and people you trust | Twój plan bezpieczeństwa i zaufane osoby | |
| `choose.safetyPlan.subtitle` [CR] | Still feeling it strongly? That's okay. Support is here. | Nadal czujesz to mocno? To w porządku. Wsparcie jest tutaj. | |
| `country.notListed` [CR] | Not listed? 112 works in many countries, and findahelpline.com lists lines worldwide. | Nie ma twojego kraju? 112 działa w wielu krajach, a findahelpline.com ma telefony wsparcia z całego świata. | |
| `crisis.backToSteps` [CR] | Back to calming steps | Wróć do kroków wyciszenia | |
| `crisis.call` [CR] | Call %@ | Zadzwoń: %@ | |
| `crisis.callsFromPhone` [CR] | Calls go straight from your phone. This app does not contact anyone or send help. | Połączenia idą prosto z twojego telefonu. Ta aplikacja z nikim się nie kontaktuje i nie wzywa pomocy. | |
| `crisis.checkNumber` [CR] | Check this is your local emergency number. | Sprawdź, czy to twój lokalny numer alarmowy. | |
| `crisis.directoryOnly` [CR] | Listed by findahelpline.com. Not yet confirmed on an official page. | Według findahelpline.com. Jeszcze niepotwierdzone na oficjalnej stronie. | |
| `crisis.distance` [CR] | If the danger is to someone else, put distance between you and the other person if you can do so safely. | Jeśli zagrożona jest inna osoba, odsuń się od niej, jeśli możesz to zrobić bezpiecznie. | |
| `crisis.findHelpline` [CR] | Find a helpline: findahelpline.com (needs internet) | Znajdź telefon wsparcia: findahelpline.com (wymaga internetu) | |
| `crisis.immediateDanger` [CR] | If you or someone else is in immediate danger | Jeśli tobie lub komuś innemu grozi bezpośrednie niebezpieczeństwo | |
| `crisis.noPlan` [CR] | No plan yet. You can write one in Safety when you feel calmer. | Nie ma jeszcze planu. Możesz go napisać w zakładce Bezpieczeństwo, gdy poczujesz się spokojniej. | |
| `crisis.region.general` [CR] | Showing general numbers. | Pokazujemy ogólne numery. | |
| `crisis.region.none` [CR] | No saved numbers for %@. Showing general numbers. | Brak zapisanych numerów dla kraju: %@. Pokazujemy ogólne numery. | |
| `crisis.region.numbersFor` [CR] | Numbers for %1$@. Checked %2$@. | Numery dla kraju: %1$@. Sprawdzone %2$@. | |
| `crisis.talkNow` [CR] | Talk to someone now | Porozmawiaj z kimś teraz | |
| `crisis.text` [CR] | Text %@ | SMS: %@ | |
| `crisis.title` [CR] | Get help now | Pomoc teraz | |
| `crisis.yourPlan` [CR] | Your safety plan | Twój plan bezpieczeństwa | |
| `danger.button` [CR] | I'm in danger | Jestem w niebezpieczeństwie | |
| `danger.button.hint` [CR] | Shows emergency numbers and your safety plan | Pokazuje numery alarmowe i twój plan bezpieczeństwa | |
| `home.dest.safety` [CR] | Safety | Bezpieczeństwo | |
| `home.nudge.text` [CR] | It might help to talk this through with a professional. Review your safety plan? | Może warto porozmawiać o tym ze specjalistą. Chcesz przejrzeć swój plan bezpieczeństwa? | |
| `onboarding.safety.text` [CR] | "I'm in danger" is on every calming screen. It shows your local emergency number (%@) and crisis lines. Calls go from your phone; Steady never contacts anyone. | „Jestem w niebezpieczeństwie” jest na każdym ekranie wyciszenia. Pokazuje lokalny numer alarmowy (%@) i telefony wsparcia w kryzysie. Połączenia wykonujesz ze swojego telefonu; Steady nigdy z nikim się nie kontaktuje. | |
| `onboarding.safety.title` [CR] | Help is one tap away | Pomoc jest o jedno stuknięcie stąd | |
| `plan.editor.caveat` [CR] | Plans are for calming yourself, not for pressuring anyone. | Plany służą do uspokajania siebie, a nie do wywierania presji na kogokolwiek. | |
| `plan.intro` [CR] | This is your plan. It stays on this device. Fill in only what helps. | To twój plan. Zostaje na tym urządzeniu. Wpisz tylko to, co pomaga. | |
| `plan.p.coping` [CR] | For example: walk, music, cold water on hands | Na przykład: spacer, muzyka, zimna woda na dłonie | |
| `plan.p.distractions` [CR] | Places and people | Miejsca i osoby | |
| `plan.p.namesNumbers` [CR] | Names and numbers | Imiona i numery | |
| `plan.p.saferSpace` [CR] | Steps you choose | Kroki, które wybierasz | |
| `plan.p.warningSigns` [CR] | Thoughts, feelings, situations | Myśli, uczucia, sytuacje | |
| `plan.q.coping` [CR] | What can you do on your own to cope? | Co możesz zrobić samodzielnie, żeby sobie poradzić? | |
| `plan.q.distractions` [CR] | Where can you go, or who can distract you? | Dokąd możesz pójść albo kto może odwrócić twoją uwagę? | |
| `plan.q.people` [CR] | Who can you ask for help? | Kogo możesz poprosić o pomoc? | |
| `plan.q.professionals` [CR] | Professionals or services you can call | Specjaliści lub służby, do których możesz zadzwonić | |
| `plan.q.reasons` [CR] | Reasons to keep going | Powody, żeby iść dalej | |
| `plan.q.saferSpace` [CR] | How could you make your space safer? | Jak możesz sprawić, żeby twoje otoczenie było bezpieczniejsze? | |
| `plan.q.warningSigns` [CR] | What are your warning signs? | Jakie są twoje sygnały ostrzegawcze? | |
| `plan.row.coping` [CR] | Things I can do on my own | Co mogę zrobić samodzielnie | |
| `plan.row.distractions` [CR] | Places and people that distract me | Miejsca i osoby, które odwracają moją uwagę | |
| `plan.row.people` [CR] | People I can ask for help | Osoby, które mogę poprosić o pomoc | |
| `plan.row.professionals` [CR] | Professionals and services | Specjaliści i służby | |
| `plan.row.saferSpace` [CR] | Making my space safer | Bezpieczniejsze otoczenie | |
| `plan.row.warningSigns` [CR] | Warning signs | Sygnały ostrzegawcze | |
| `safety.about` [CR] | About this app | O aplikacji | |
| `safety.myPlan` [CR] | My safety plan | Mój plan bezpieczeństwa | |

## Danger check

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `danger.intro` [CR] | Pause. You opened this. That's a first step. | Chwila przerwy. Otwarcie tego to już pierwszy krok. | |
| `danger.no` [CR] | No | Nie | |
| `danger.notSure` [CR] | Not sure | Nie wiem | |
| `danger.question` [CR] | Are you or anyone else in danger right now? | Czy tobie lub komuś innemu grozi teraz niebezpieczeństwo? | |
| `danger.yes` [CR] | Yes | Tak | |

## Disclaimers and "not a diagnosis"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `detail.beforeStart` [CR] | Before you start | Zanim zaczniesz | |
| `detail.healthySamples` [CR] | Studied mostly in people without ADHD or BPD. | Badane głównie u osób bez ADHD i bez BPD. | |
| `detail.noInMomentTrials` [CR] | No technique here has been tested as an in-the-moment tool in ADHD or BPD. | Żadnej z tych technik nie badano jako pomocy w trudnej chwili przy ADHD ani BPD. | |
| `detail.oftenSuits` [CR] | Often suits: %@ | Często pasuje: %@ | |
| `disclaimer.text` [CR] | Steady is a practice aid to use alongside care, not treatment. It is not a medical device, not a diagnosis and not an emergency service. It does not monitor you and cannot send help. If you are in danger, call your local emergency number. For ongoing support, talk to a doctor or therapist. | Steady to pomoc do ćwiczeń, z której korzystasz obok opieki specjalistów, a nie leczenie. To nie jest wyrób medyczny, nie stawia diagnozy i nie jest służbą ratunkową. Nie monitoruje cię i nie może wezwać pomocy. Jeśli grozi ci niebezpieczeństwo, zadzwoń na lokalny numer alarmowy. Po stałe wsparcie zwróć się do lekarza albo terapeuty. | |
| `fit.adhd` [CR] | ADHD-friendly | Przyjazne przy ADHD | |
| `fit.bpd` [CR] | BPD-friendly | Przyjazne przy BPD | |
| `onboarding.about.text` [CR] | Does any of this describe you? This only changes how the app is set up. It isn't a diagnosis, and you never have to answer. | Czy coś z tego cię opisuje? To zmienia tylko ustawienia aplikacji. To nie jest diagnoza i nigdy nie musisz odpowiadać. | |
| `onboarding.about.title` [CR] | Make it yours (optional) | Dopasuj do siebie (opcjonalnie) | |
| `profile.adhd` [CR] | ADHD | ADHD | |
| `profile.both` [CR] | Both | Jedno i drugie | |
| `profile.bpd` [CR] | BPD | BPD (borderline) | |
| `profile.none` [CR] | None | Nic z tego | |
| `profile.preferNotToSay` [CR] | Prefer not to say | Wolę nie mówić | |
| `settings.describesMe` [CR] | Describes me | Opisuje mnie | |
| `settings.profileNote` [CR] | Optional. This only changes how the app is set up for you. It isn't a diagnosis. | Opcjonalnie. To zmienia tylko ustawienia aplikacji. To nie jest diagnoza. | |
| `stats.footer` [CR] | These numbers come only from what you entered. They are not an assessment. | Te liczby pochodzą tylko z tego, co wpisujesz. To nie jest ocena. | |

## Abuse caveat, breaks and "get some distance"

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `choose.breakCaveat` [CR] | A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away. | Przerwa służy do ochłonięcia, a nie do kontrolowania kogokolwiek. Jeśli ktoś cię kontroluje lub straszy, wsparcie jest o jedno stuknięcie stąd. | |
| `choose.opposite` [CR] | Do the opposite of the urge, if it's safe and kind to you | Zrób odwrotnie niż impuls, jeśli to bezpieczne i życzliwe dla ciebie | |
| `distance.stepAway` [CR] | I'm stepping away | Odchodzę na chwilę | |
| `distance.text` [CR] | If you can, leave the room or step away for a few minutes. Take your phone. Breathe out slowly as you go. | Jeśli możesz, wyjdź z pokoju albo odejdź na kilka minut. Weź telefon. Idąc, powoli wydychaj powietrze. | |
| `distance.title` [CR] | Get some distance | Złap dystans | |
| `exercise.oppositeAction.step.0` [CR] | What does the urge want you to do? | Co impuls każe ci zrobić? | |
| `exercise.oppositeAction.step.1` [CR] | Is the opposite safe and kind to you? If not, choose a break or reach out. | Czy przeciwieństwo jest bezpieczne i życzliwe dla ciebie? Jeśli nie, wybierz przerwę albo odezwij się do kogoś. | |
| `exercise.oppositeAction.step.2` [CR] | Try a small piece for a few minutes. Speak slowly. Take a walk. Talk to someone you trust. | Spróbuj małego kroku przez kilka minut. Mów wolno. Idź na spacer. Porozmawiaj z kimś, komu ufasz. | |
| `exercise.oppositeAction.step.3` [CR] | You can stop any time. You're in charge. | Możesz przerwać w każdej chwili. To ty decydujesz. | |
| `exercise.oppositeAction.warning.0` [CR] | Only if it is safe and kind to you. Never to reconcile with someone who hurts you. | Tylko jeśli to bezpieczne i życzliwe dla ciebie. Nigdy po to, żeby godzić się z kimś, kto cię krzywdzi. | |
| `exercise.reachOut.step.0` [CR] | Who could you contact? Add trusted people in Safety. | Do kogo możesz się odezwać? Zaufane osoby dodasz w Bezpieczeństwie. | |
| `exercise.reachOut.step.1` [CR] | Text idea: "I'm having a hard time. Can you check in with me?" | Pomysł na SMS: „Mam trudny moment. Możesz się do mnie odezwać?” | |
| `exercise.reachOut.step.2` [CR] | Messages will open. You press Send. | Otworzą się Wiadomości. To ty naciskasz Wyślij. | |
| `exercise.reachOut.step.3` [CR] | In danger? Use "I'm in danger" any time. | W niebezpieczeństwie? W każdej chwili użyj „Jestem w niebezpieczeństwie”. | |
| `exercise.reachOut.warning.0` [CR] | You send any message yourself. In danger? Use "I'm in danger". | Każdą wiadomość wysyłasz ty. W niebezpieczeństwie? Użyj „Jestem w niebezpieczeństwie”. | |
| `exercise.takeBreak.step.0` [CR] | It's okay to pause. You can say: "I need a break. I'll be back in 20 minutes." | Możesz zrobić przerwę. Możesz powiedzieć: „Potrzebuję przerwy. Wrócę za 20 minut.” | |
| `exercise.takeBreak.step.1` [CR] | Pick a time: 10 minutes, 20 minutes, or an hour. | Wybierz czas: 10 minut, 20 minut albo godzina. | |
| `exercise.takeBreak.step.2` [CR] | Go somewhere safe. Do something calming. | Idź w bezpieczne miejsce. Zrób coś, co cię uspokaja. | |
| `exercise.takeBreak.step.3` [CR] | A break is to calm down. Not to punish or ignore anyone. | Przerwa jest po to, żeby ochłonąć. Nie po to, żeby kogoś karać albo ignorować. | |
| `exercise.takeBreak.step.4` [CR] | If someone makes you feel unsafe, you don't have to return. Support options are one tap away. | Jeśli przy kimś nie czujesz się bezpiecznie, nie musisz wracać. Wsparcie jest o jedno stuknięcie stąd. | |
| `exercise.takeBreak.warning.0` [CR] | A break is to calm down, not to control anyone. If someone controls or frightens you, support options are one tap away. | Przerwa służy do ochłonięcia, a nie do kontrolowania kogokolwiek. Jeśli ktoś cię kontroluje lub straszy, wsparcie jest o jedno stuknięcie stąd. | |
| `toolkit.breakScript` [CR] | Break script | Co powiedzieć, gdy robisz przerwę | |

## Health and physical-symptom warnings

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `cold.alert.message` [CR] | Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. Not sure? Skip it or ask your doctor. | Pomiń to, jeśli masz zaburzenia rytmu serca, chorobę serca lub płuc, problemy z ciśnieniem, napady drgawek albo jesteś w ciąży. Masz wątpliwości? Pomiń to albo zapytaj lekarza. | |
| `cold.alert.skip` [CR] | Skip this | Pomiń | |
| `cold.alert.title` [CR] | Cold can affect your heart | Zimno może wpływać na serce | |
| `exercise.breathSigh.step.0` [CR] | Breathe in through your nose. | Weź wdech nosem. | |
| `exercise.breathSigh.step.1` [CR] | Take one more small sip of air in. | Dobierz jeszcze mały łyk powietrza. | |
| `exercise.breathSigh.step.2` [CR] | Now sigh out slowly through your mouth. | Teraz powoli westchnij ustami. | |
| `exercise.breathSigh.step.3` [CR] | Again at your own pace. | Jeszcze raz, w swoim tempie. | |
| `exercise.breathSigh.step.4` [CR] | Dizzy or tingly? Breathe normally and stop. | Kręci się w głowie albo czujesz mrowienie? Oddychaj normalnie i przerwij. | |
| `exercise.breathSigh.step.5` [CR] | Well done. Let's check in. | Dobra robota. Sprawdźmy, jak jest. | |
| `exercise.breathSigh.warning.0` [CR] | Stop if you feel dizzy, tingly or have chest pain. Breathe normally. | Przerwij, jeśli kręci ci się w głowie, czujesz mrowienie albo ból w klatce piersiowej. Oddychaj normalnie. | |
| `exercise.breathSlowExhale.step.0` [CR] | Let's slow things down. Sit or stand comfortably. | Zwolnijmy trochę. Usiądź albo stań wygodnie. | |
| `exercise.breathSlowExhale.step.1` [CR] | Breathe in through your nose. Follow the circle. | Weź wdech nosem. Patrz na koło. | |
| `exercise.breathSlowExhale.step.2` [CR] | Now breathe out slowly. Make it longer. | Teraz powoli wydychaj. Niech wydech będzie dłuższy. | |
| `exercise.breathSlowExhale.step.3` [CR] | Count each breath out: one, two, three. At five, start again. | Licz każdy wydech: raz, dwa, trzy. Przy pięciu zacznij od nowa. | |
| `exercise.breathSlowExhale.step.4` [CR] | You're doing fine. Your own pace is okay. | Dobrze ci idzie. Twoje tempo jest w porządku. | |
| `exercise.breathSlowExhale.step.5` [CR] | Dizzy or tingly? Breathe normally. Or switch. | Kręci się w głowie albo czujesz mrowienie? Oddychaj normalnie. Albo zmień ćwiczenie. | |
| `exercise.breathSlowExhale.step.6` [CR] | Well done. Let's check how you feel. | Dobra robota. Sprawdźmy, jak się czujesz. | |
| `exercise.breathSlowExhale.warning.0` [CR] | Stop if you feel dizzy, tingly or have chest pain. Breathe normally. | Przerwij, jeśli kręci ci się w głowie, czujesz mrowienie albo ból w klatce piersiowej. Oddychaj normalnie. | |
| `exercise.breathSlowExhale.warning.1` [CR] | Focusing on the breath can feel uncomfortable with panic or trauma. You can switch any time. | Skupienie na oddechu może być nieprzyjemne przy panice lub traumie. W każdej chwili możesz zmienić ćwiczenie. | |
| `exercise.breathSlowExhale.warning.2` [CR] | This is not a treatment. | To nie jest leczenie. | |
| `exercise.coldCheeks.note` [CR] | Preliminary. Not tested for anger, ADHD or BPD. Needs a health check first. Never suggested automatically. | Wstępne dowody. Nie badano przy złości, ADHD ani BPD. Najpierw wymaga sprawdzenia zdrowia. Nigdy nie jest proponowane automatycznie. | |
| `exercise.coldCheeks.step.0` [CR] | Get a cold pack or a cold, wet cloth. Not ice on skin. | Weź zimny okład albo zimną, mokrą ściereczkę. Nie lód na skórę. | |
| `exercise.coldCheeks.step.1` [CR] | Hold it on your cheeks and under your eyes. | Przyłóż go do policzków i pod oczy. | |
| `exercise.coldCheeks.step.2` [CR] | Keep breathing normally. Don't hold your breath. | Oddychaj normalnie. Nie wstrzymuj oddechu. | |
| `exercise.coldCheeks.step.3` [CR] | Hold for about 30 seconds. Stop if you feel unwell. | Trzymaj około 30 sekund. Przerwij, jeśli źle się poczujesz. | |
| `exercise.coldCheeks.step.4` [CR] | Remove it. Notice your heartbeat. Let's check in. | Odłóż okład. Zauważ bicie serca. Sprawdźmy, jak jest. | |
| `exercise.coldCheeks.warning.0` [CR] | Cold can affect your heart. | Zimno może wpływać na serce. | |
| `exercise.coldCheeks.warning.1` [CR] | Skip this if you have a heart rhythm condition, heart or lung disease, blood pressure problems, seizures, or are pregnant. | Pomiń to, jeśli masz zaburzenia rytmu serca, chorobę serca lub płuc, problemy z ciśnieniem, napady drgawek albo jesteś w ciąży. | |
| `exercise.coldCheeks.warning.2` [CR] | No submersion, no breath-holding, no ice straight on skin. | Bez zanurzania twarzy, bez wstrzymywania oddechu, bez lodu bezpośrednio na skórze. | |
| `exercise.coldCheeks.warning.3` [CR] | Not sure? Skip it or ask your doctor. | Masz wątpliwości? Pomiń to albo zapytaj lekarza. | |
| `exercise.playLater.step.0` [CR] | This is for a calm moment, not the peak. | To na spokojną chwilę, nie na szczyt emocji. | |
| `exercise.playLater.step.1` [CR] | Pick something playful or social: a ball game, a class, dancing, a walk with a friend. | Wybierz coś dla zabawy lub z innymi: grę w piłkę, zajęcia, taniec, spacer z przyjacielem. | |
| `exercise.playLater.step.2` [CR] | Keep it fun. It's not about burning off anger. | Niech to będzie przyjemne. Nie chodzi o wyładowanie złości. | |
| `exercise.playLater.step.3` [CR] | Stop if you feel more wound up. That's useful to know. | Przerwij, jeśli czujesz coraz większe nakręcenie. Dobrze to wiedzieć. | |
| `exercise.playLater.warning.0` [CR] | Not for the heat of the moment. Use it when you feel 3 or lower. | Nie na chwilę, gdy emocje są najsilniejsze. Korzystaj, gdy czujesz 3 lub mniej. | |
| `exercise.playLater.warning.1` [CR] | Skip solo running when you're angry: in studies it tended to raise anger. | Gdy czujesz złość, pomiń samotne bieganie: w badaniach raczej ją zwiększało. | |
| `exercise.playLater.warning.2` [CR] | Check with your doctor if you have a heart condition or an injury. | Skonsultuj się z lekarzem, jeśli masz chorobę serca albo uraz. | |
| `regulate.breatheNormally` [CR] | Breathe normally. You're okay to stop. | Oddychaj normalnie. Możesz przerwać. | |
| `regulate.dizzy` [CR] | I feel dizzy, tingly or have chest pain | Kręci mi się w głowie, czuję mrowienie albo ból w klatce | |
| `regulate.expectation` [CR] | In the heat of the moment, calming can feel weaker. That's normal. Keep going, or get some distance. | Gdy emocje są najsilniejsze, wyciszenie może działać słabiej. To normalne. Kontynuuj albo złap dystans. | |
| `settings.coldCheckAgain` [CR] | Show the cold-exposure health check again | Pokaż ponownie ostrzeżenie zdrowotne o zimnie | |

## Validation lines (Understand stage)

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `understand.allowed` [CR] | %@ is allowed here. | %@ – to uczucie może tu być. | |
| `understand.allowedAny` [CR] | Whatever you feel is allowed here. | Cokolwiek czujesz, może tu być. | |
| `understand.hardToCarry` [CR] | Feelings like this are hard to carry. You're getting through it. | Takie uczucia są ciężkie. Przechodzisz przez to. | |

## Other safety-related copy

| Key | English source | Polish | Reviewer notes |
|---|---|---|---|
| `exercise.oneMinuteAnchor.note` [CR] | Preliminary: brief attention practice, mostly lab studies in people without ADHD. A practice, not a treatment. | Wstępne dowody: krótki trening uwagi, głównie badania laboratoryjne u osób bez ADHD. To ćwiczenie, a nie leczenie. | |
| `exercise.tenseRelease.note` [CR] | Moderate for relaxation as a group: in an anger meta-analysis, relaxation activities lowered anger. This exact routine has no separate estimate. Not tested in ADHD or BPD; studied sessions were 5 minutes or longer. | Umiarkowane dowody dla relaksacji jako grupy metod: w metaanalizie badań nad złością ćwiczenia relaksacyjne zmniejszały złość. Ta konkretna wersja nie ma osobnego wyniku. Nie badano jej u osób z ADHD ani BPD; badane sesje trwały 5 minut lub dłużej. | |
| `settings.country` [CR] | Country for emergency numbers | Kraj dla numerów alarmowych | |
| `settings.privacy.note` [CR] | Everything stays on this iPhone. No accounts, no tracking, no network. Emergency Mode and crisis numbers work while locked. | Wszystko zostaje na tym iPhonie. Bez kont, bez śledzenia, bez internetu. Tryb wyciszenia i numery pomocowe działają także przy blokadzie. | |
| `settings.sensoryMode` [CR] | Sensory overload or dissociation mode | Tryb przy przeciążeniu zmysłów lub dysocjacji | |
| `settings.sensoryMode.note` [CR] | Suggests outside anchors first, avoids body-focused steps, and turns off breathing pulses. | Najpierw proponuje skupienie na otoczeniu, unika kroków skupionych na ciele i wyłącza wibracje oddechu. | |

## Crisis data (`Steady/Resources/crisis_resources.json`)

Numbers and proper names are data and are not translated. Only the descriptive fields below have a Polish version (`labelPl`, `namePl`, `notePl`). No numbers were added; Polish lines are still "directory" status (findahelpline.com only) and need an official source.

| Field | English | Polish | Reviewer notes |
|---|---|---|---|
| fallback.note [CR] | 112 works across the EU and in many other countries. If it does not connect, call your local emergency number. findahelpline.com lists support lines in many countries (needs internet). | 112 działa w całej UE i w wielu innych krajach. Jeśli nie można się połączyć, zadzwoń na lokalny numer alarmowy. Na findahelpline.com znajdziesz telefony wsparcia w wielu krajach (wymaga internetu). | |
| emergency label [CR] | Emergency | Numer alarmowy | |
| line note [CR] | English and French | Po angielsku i po francusku | |
| emergency label [CR] | NHS 111, mental health option | NHS 111, opcja zdrowia psychicznego | |
| line note [CR] | Free to call | Bezpłatne połączenie | |
| line note [CR] | For people under 19 | Dla osób poniżej 19 lat | |
| line name (IE, 50808) [CR] | Text line | Linia SMS | |
| line note [CR] | Text HELLO to 50808 | Wyślij SMS o treści HELLO na 50808 | |
| line note [CR] | For children and young people | Dla dzieci i młodzieży | |
| emergency label [CR] | SAMU | SAMU (pogotowie) | |
| line name (FR, 3114) [CR] | 3114 Suicide prevention | 3114 Zapobieganie samobójstwom | |
| line note [CR] | Free, health professionals | Bezpłatnie, specjaliści ochrony zdrowia | |
| line note [CR] | Free | Bezpłatnie | |
| line name (RU, +7 495 989-50-50) [CR] | EMERCOM psychological help | Pomoc psychologiczna EMERCOM | |
| line name (RU, 8-800-2000-122) [CR] | Children and teens helpline | Telefon zaufania dla dzieci i nastolatków | |
| line note [CR] | Children and teens only | Tylko dla dzieci i nastolatków | |
| line note [CR] | Temporarily not accepting calls or chats | Chwilowo nie przyjmuje połączeń ani czatów | |
| line name (PL, 116 123) [CR] | Helpline for adults | Telefon zaufania dla dorosłych | |
| line name (PL, 116 111) [CR] | Helpline for children and young people | Telefon zaufania dla dzieci i młodzieży | |
| line name (PL, 800 70 2222) [CR] | Crisis support | Wsparcie w kryzysie psychicznym | |
| emergency label [CR] | Medical emergency | Pogotowie ratunkowe | |
| line name (KZ, 111) [CR] | Counselling for women and children | Poradnictwo dla kobiet i dzieci | |
| line name (BY, 133) [CR] | Helpline | Telefon zaufania | |
| line name (BY, +375 17 311-00-99) [CR] | Minsk helpline | Telefon zaufania w Mińsku | |
| line note [CR] | Limited hours | W ograniczonych godzinach | |
| emergency label [CR] | Emergency (SAMU) | Pogotowie (SAMU) | |
| emergency label [CR] | Police | Policja | |
