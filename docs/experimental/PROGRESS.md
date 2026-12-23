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
