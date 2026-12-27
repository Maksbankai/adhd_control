# Progress

Rebuild of Steady on `claude/experimental-opus-redesign`. Brief: [PROMPT.md](PROMPT.md). Design: [DESIGN.md](DESIGN.md).

| Stage | State |
|---|---|
| Concepts and prototypes | done, "Nitka" (thread) chosen |
| Foundation: tokens, thread, components, own bundle id | code written |
| Now + crisis path | code written |
| Tools, Journal, Settings, Onboarding, crisis numbers | code written |
| Motion, haptics, sound | first pass in code, needs review on screenshots and a phone |
| CI, screenshots, large text, dark mode | first build pending |

## Removed or merged, and why

- **Widget and App Group**: SideStore with a free Apple ID allows few App IDs, and the widget would use a second one.
- **Five tabs → three** (Now, Tools, Journal). Stats became "Patterns" inside Journal, the library and safety plan live in Tools, Settings opens from Now.
- **Separate exit question**: pausing already asks "resume or leave".
- **Second rating at the end** when the person rated a moment ago.
- **"Thanks" page** after a library exercise: the answer closes it.
- **Swipe to delete** in lists: deleting is a visible button in the editor or menu.
- **The pearl**: "Let go of a thought" stayed, now with the thread, in Tools.

## Kept from the old code

Crisis flow state machine, recommendation engine, exercise catalogue, crisis directory, SwiftData models, recorder, app lock, localisation. Clinical text and thresholds did not change; items marked [CR] still need a clinician.

## Просмотр скриншотов (22 декабря)
Просмотрены 61 экран в светлой теме и с крупным шрифтом, тёмная тема выборочно. Исправлено:
- нитка на шкале обрывалась и закрывала цифры; маленькие узлы слипались в кляксу;
- длинные слова рвались посередине при крупном шрифте; на паузе нитка перечёркивала текст;
- прокрутка просвечивала под часами и вокруг нижней панели; текст просвечивал сквозь неактивную кнопку;
- дни недели, «1,2 min», переключатели, красный в тёмной теме (контраст был 2,98 вместо 3).

Повторная проверка на `80487bd`: все тесты зелёные, `Steady.ipa` и `screenshots.zip` лежат в релизе `experimental`. Тёмная тема просмотрена полностью.
Не проверено на настоящем телефоне: вибрация, звук, плавность 60 кадров, Face ID, звонки и SMS, VoiceOver на слух.
Дальше: Макс выбирает концепцию (13 прототипов).

## 30 мини-активностей (22.12)

35 концепций отложены: Maks сказал, что вышло количество вместо качества. Вместо них 30 активностей от механизма: `MINI-ACTIVITIES.md` и `prototypes/mini.html`.
Прогнаны до конца все 30, плюс случайные нажатия по всем кнопкам. Два независимых ревью (безопасность и польский) учтены: разные экраны помощи под разные ситуации, выходы для насилия и самоповреждения, пороги по протоколу, убраны обещания эффекта.
Дальше: Maks отмечает, какие брать, потом перенос в SwiftUI.

## 2026-12-23 Перла вернулась
- План мини-игр одобрен: [PLAN-MINI.md](PLAN-MINI.md).
- Прототип: игра 4 реагирует на касания (комната лежала под фоном), в игре 5 подручные вещи, «To nie ocena» выделено,
  новый мягкий финал.
- В ветку возвращено приложение с перлой из `claude/steady-3-discovery` под именем Steady Lab. «Нитка» остаётся в истории (`ae7689e`).

## 2026-12-23: этап 1, код
- `Steady/Core/Mini`: каталог, выбор перлы (`MiniPicker`), ритм (`RhythmEngine`), сроки (`WaitChoice`). Чистая логика с тестами.
- `Steady/Core/Reminders`: план уведомлений (склейка, тихие часы, потолок 20) и системная часть. В уведомлении только «Coś na ciebie czeka» или название игры.
- `MiniState`, `ReturnItem` в базе; «Удалить всё» и тест на каждую модель.
- `Steady/Features/Mini`: `MiniFlow` (ход: ситуация, игра, «как сейчас?», финал), `MiniHost` (общая рамка), игры 1, 7, 22, раздел Mini в Zestaw.
- Оценка «lżej / tak samo / gorzej» нигде не хранится.
- Здесь нет компилятора Swift: синтаксис проверяется tree-sitter, сборка и тесты идут в CI.

## 2026-12-23: этап 1 собран
- `ecdec71`: все тесты зелёные, `Steady.ipa` в релизе `experimental` новый (Steady Lab с перлой, играми 1, 7, 22).
- Скриншоты просмотрены, обычный и крупный шрифт. Исправлено: орбита распирала поля главного экрана, подсказка избранного закрывала заголовок,
  срез хлеба, таймер вылезал из круга, слова рвались в списках, «Muszę się uspokoić» теперь выше списка при крупном шрифте.
- CI: не хватает Mac на Apple silicon, поэтому `.ipa` и общие тесты идут на `macos-26-intel` (дольше, но без очереди).
- Не проверено без телефона: вибрация, звук, уведомления на экране блокировки, плавность.
- Стоп: ждём пробу Maks на телефоне, потом этапы 2–6 без остановок.

## 2026-12-24: этапы 2–6, код
- Этап 2: игры 2, 3, 4, 5, 9, 18, 28. Этап 3: игры 10–15 и линии помощи при домашнем насилии (номера сверены на сайтах операторов).
  Этап 4: игры 8, 16, 17, 19, 20, 21. Этап 5: игры 23–26, 29, 30. Итого 28 игр.
- Этап 6: виджеты Perła (маленький и экран блокировки), Mini (три избранные), Czeka (только время). В снимке для виджетов нет ни слова
  пользователя и нет названия того, что ждёт; на это есть тест. Запуск с `-widgetGallery` показывает все виджеты для скриншотов.
- Оптимизация: перла и орбита стоят, когда экран закрыт или открыта другая вкладка; 20 кадров вместо 30, в энергосбережении 10.
- Проверка без Mac: Swift 6.1 из архива Ubuntu и заглушки SwiftUI/SwiftData. Так проверяются типы во всём приложении и запускаются
  тесты логики. Это не замена CI: вид, жесты и настоящие API проверяет только Mac.

## 2026-12-25: проба этапа 2 на телефоне и общая проверка
- Maks: в «Ścisz świat» не гасли телефон и свечка, в «Wolniejszy rytm» не работали кнопки звука и вибрации.
- Комната: зоны касания лежали в `overlay` без своего `ZStack`. Он ставит вещи разного размера по центру друг друга, поэтому
  маленькие отвечали на 70 точек ниже, на кнопке «Wystarczy». Теперь тест сверяет место каждой зоны с рисунком.
- Звук и вибрация: на симуляторе кнопка меняла картинку и до правки, поэтому причина на телефоне не доказана. Сделано надёжно:
  один объект `FeedbackSwitches` на кнопку и на идущий барабан; тест считает, что реально играет.
- Скриншоты всех 28 игр просмотрены, обычный и крупный шрифт. Исправлено: слова на кнопках теряли последнюю букву, «завтра»
  в семь утра значило «сегодня», часы на ночном экране, пустой круг в сохранённой минуте.
- CI: `xcode-27` это быстрый Mac с iOS 27; у «iPhone Duo» нет панели внизу, для тестов он не годится. На Intel каждая игра
  идёт 2–4 минуты, поэтому тесты разбиты на части.

### 2026-12-25, released
- `Steady.ipa` in release `experimental` is 3438929: all 28 activities and the widgets. Unit, crisis path, all activity tests and iOS 27 are green.
- Open: a UI query times out about once in a hundred tests, in different places (also outside the activities). 27 runs with a sampler caught no hang. Cause unknown.
- The release job moves a tag with the job's own token. GitHub refuses that when the branch head has another `ios.yml` than the finished run. So do not change the workflow while a run is about to publish.

## 2026-12-25, вечер: правки после пробы всех игр
- Последняя перла лежит ровно на месте перлы на Start и того же размера, при закрытии она не двигается. Место Start хранит
  `AppRouter.homePearl`, качание и блик идут по часам, поэтому две перлы качаются одинаково. Тест сверяет их рамки.
- После «Tak samo» больше нет списка: по очереди две вещи, мешок, маленькое дело без телефона. После «Gorzej» всегда две вещи.
- Тексты: ни «mówiła głowa», ни «zgadywane», ни совета идти к врачу внутри игр. Тест ловит эти слова в обоих языках.
- Maks взял 7 новых игр из HTML-беты (32–38), отказался от 31 Moneta и от игрушек без смысла.
- Код семи игр: логика в `Core/Mini` (`Spotlight`, `DaySheet`, `CriticismSieve`, `DoorChain`, `BeadString`), экраны в `Features/Mini/Games`,
  общий холст `MiniBoard`. Единственное, что хранится, это нить (`KeptThread`), и только по кнопке; «Usuń wszystko» чистит и её.
- `WordGuard` больше не принимает «pociąg», «zabierasz» и «hang out» за слова о смерти: в новых играх люди пишут обычные просьбы.
- Тесты: `MiniConceptTests` (логика, тексты) и `MiniConceptUITests` (каждая игра руками, боковые выходы, закрытие на середине).

### 2026-12-26, релиз
- `Steady.ipa` в релизе `experimental` собран из 7ea32d8: 35 игр, виджеты, последняя перла на месте перлы Start, новые экраны после
  «Tak samo». Все задачи CI зелёные. Два теста (`test52`, `testTheLastPearlLiesWhereTheOneOnStartDoes`) прошли со второй попытки.
- Скриншоты новых экранов просмотрены глазами: польский и английский, обычный и самый крупный шрифт.
- Набор текста в тестах теперь ждёт курсора в поле: на медленном Mac касание терялось, пока лист ещё выезжал.
- Не проверено без телефона: вибрация стука в «Zapukaj», плавность перлы и жестов.

## 2026-12-26: CI in two levels
- The link waits for the build, the unit tests, SOS and touches. The other screens and the changed activities follow. `Scripts/select-game-tests.py`
  chooses them against the last commit whose `activities` status is green; shared code or `[all games]` means all of them.
- A push without a green `activities` status leaves its activities for the next push. Nobody else reports it, so look at the status after each run.
- Measured, from push to the end of the first level: 26, 31, 33, 46 and 56 minutes, mostly waiting for a Mac; 74 minutes when GitHub had no fast Mac at all.
- A Mac that never came has `needs.<job>.result == 'abandoned'`, although the page says "cancelled". `[try intel]` tests the spare way.
- Intel Macs sometimes vanish or start with a dead simulator. The simulator is restarted once; a vanished Mac needs "Re-run failed jobs",
  which keeps the green ones and uses the same build (the built tests are kept for one day).
