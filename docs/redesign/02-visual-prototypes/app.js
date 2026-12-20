{
const $ = s => document.querySelector(s);
let T, I, concept = 'A', pal = 'miod';
try { concept = localStorage.getItem('st3c') || 'F'; pal = localStorage.getItem('st3p') || 'miod'; } catch (e) {}

const ic = (n, v = 'linear') => `<svg viewBox="0 0 24 24" aria-hidden="true">${I[n + '-' + v] || I[n + '-linear'] || ''}</svg>`;
const sb = `<div class="sb"><span>21:14</span><span>100%</span></div>`;
const top = () => `<div class="bar1"><span class="brand">Steady</span><button class="sos" aria-label="Potrzebuję pilnej pomocy">${ic('danger-circle')}SOS</button></div>`;
const TABS = [['home-2', 'Start'], ['widget-4', 'Zestaw'], ['notebook', 'Dziennik'], ['chart-2', 'Przegląd'], ['settings', 'Ustawienia']];
const tabs = (on = 0) => `<nav class="tabs">${TABS.map((t, i) => `<div class="${i === on ? 'on' : ''}">${ic(t[0], i === on ? 'bold-duotone' : 'linear')}${t[1]}</div>`).join('')}</nav>`;
const pearl = (d, halos = true) => `<div class="pw ambient" style="width:${d * 1.9}px;height:${d * 1.9}px">
  <div class="glow" style="width:${d * 1.7}px;height:${d * 1.7}px"></div>
  ${halos ? `<div class="halo" style="width:${d * 1.45}px;height:${d * 1.45}px"></div><div class="halo" style="width:${d * 1.9}px;height:${d * 1.9}px;opacity:.6"></div>` : ''}
  <div class="pearl" role="button" tabindex="0" aria-label="Przytrzymaj, żeby oddychać razem z perłą" style="width:${d}px;height:${d}px"></div></div>`;
const ring = (d, pct, inner) => { const r = d / 2 - 6, c = 2 * Math.PI * r; return `<div class="ring" style="width:${d}px;height:${d}px"><svg width="${d}" height="${d}"><circle cx="${d / 2}" cy="${d / 2}" r="${r}" fill="none" stroke="rgba(255,255,255,.55)" stroke-width="8"/><circle class="rp" cx="${d / 2}" cy="${d / 2}" r="${r}" fill="none" stroke="var(--ink)" stroke-width="8" stroke-linecap="round" stroke-dasharray="${c}" stroke-dashoffset="${c * (1 - pct)}" style="transition:stroke-dashoffset 1s linear"/></svg>${inner}</div>`; };
const phone = (cls, html) => `<div class="ph ${cls}">${sb}${html}</div>`;

/* ----- shared screens ----- */
const exercise = (title, style) => phone('stage', `<div class="bar1"><button class="iconbtn" aria-label="Zamknij">${ic('close-circle')}</button><button class="sos" aria-label="Potrzebuję pilnej pomocy">${ic('danger-circle')}SOS</button></div>
 <div class="body" style="align-items:center;text-align:center">
  <p class="hi" style="margin-top:18px">${title}</p>
  <div class="grow" style="display:grid;place-items:center">${style === 'C'
    ? `<div><div class="date ex-n" style="font-size:150px">6</div><p class="dsp ex-t">Wydech</p></div>`
    : ring(236, .35, `<div>${pearl(92, false)}<p class="pstate ex-t" style="margin-top:-30px">Wydech</p></div>`)}</div>
  <p class="cap" style="color:var(--ink);font-weight:700">Oddech <span class="ex-c">2</span> z 5 · zostało ok. 1 min</p>
  <div style="display:flex;gap:14px;margin:14px 0 26px"><button class="iconbtn ex-p" aria-label="Pauza">${ic('pause', 'bold')}</button><button class="iconbtn" aria-label="Dźwięk">${ic('volume-loud')}</button></div>
 </div>`);

/* ----- concept A: Organic core ----- */
const A = {
  name: 'A · Живая жемчужина', short: 'A · Жемчужина',
  about: ['Экран — это сцена для одного объекта. Жемчужина дышит и светится, её можно зажать и дышать вместе с ней.', 'Сразу ясно, что делать: вопрос, жемчужина, одна большая кнопка. Всё остальное — две тихие ссылки.', 'Риск: объект должен рендериться красиво и быстро (шейдер на iOS 26), иначе получится «шарик из 2010».'],
  screens: [
    ['Start', () => phone('', top() + `<div class="body"><p class="hi">Dobry wieczór, Maks</p><p class="q">Jak się teraz czujesz?</p>
      <div class="grow" style="display:grid;place-items:center">${pearl(118)}</div>
      <p class="cap" style="margin:-6px 0 12px">Przytrzymaj perłę, żeby razem odetchnąć</p>
      <button class="pill">Muszę się uspokoić ${ic('arrow-right')}</button>
      <div class="links"><button class="link">${ic('shield-check', 'bold-duotone')}Plan<br>bezpieczeństwa</button><button class="link">${ic('smile-circle', 'bold-duotone')}Szybki<br>check-in</button></div>
      </div>` + tabs())],
    ['Зажал жемчужину', () => phone('breathe', top() + `<div class="body" style="text-align:center"><p class="hi">Trzymaj palec na perle</p><p class="q bt">Wdech nosem</p>
      <div class="grow" style="display:grid;place-items:center">${pearl(118)}</div>
      <p class="cap" style="margin-bottom:8px">Puść, kiedy wystarczy. <span class="bc">3</span> oddechy za tobą</p>
      <button class="pill ghost" style="margin-bottom:12px">Wolę bez trzymania</button></div>` + tabs())],
    ['Упражнение', () => exercise('Wolny wydech', 'A')],
    ['Чек-ин', () => phone('', top() + `<div class="body"><p class="hi">Szybki check-in · 10 sekund</p><p class="q">Gdzie teraz jesteś?</p>
      <div class="pad" style="height:250px;margin:16px 0 12px"><div class="dots"></div><span class="ax" style="top:8px;left:50%;transform:translateX(-50%)">Dużo energii</span><span class="ax" style="bottom:8px;left:50%;transform:translateX(-50%)">Mało energii</span><span class="ax" style="left:8px;top:50%;writing-mode:vertical-rl;transform:translateY(-50%) rotate(180deg)">Nieprzyjemnie</span><span class="ax" style="right:8px;top:50%;writing-mode:vertical-rl;transform:translateY(-50%)">Przyjemnie</span>
        <div class="knob" style="left:35%;top:30%" role="slider" aria-label="Twoje samopoczucie" tabindex="0"></div></div>
      <p class="hi ci-w" style="margin:0 0 8px;color:var(--ink);font-weight:700">Napięty, rozdrażniony</p>
      <div class="chips"><button class="chip on">zły</button><button class="chip">zestresowany</button><button class="chip">przytłoczony</button><button class="chip">+ inne</button></div>
      <div class="grow"></div><button class="pill" style="margin-bottom:6px">Zapisz i pokaż, co pomoże</button></div>` + tabs())]
  ]
};

/* ----- concept B: spatial ----- */
const sats = [['wind', 'Oddech', 0], ['smile-circle', 'Check-in', 90], ['shield-check', 'Plan', 180], ['widget-4', 'Zestaw', 270]];
const orbit = (R, hot = -1) => `<div style="position:relative;width:${R * 2 + 90}px;height:${R * 2 + 90}px;display:grid;place-items:center">
  <div class="orbit" style="width:${R * 2}px;height:${R * 2}px"></div>${pearl(104, false)}
  ${sats.map((s, i) => { const a = (s[2] - 90) * Math.PI / 180; return `<button class="sat ${i === hot ? 'hot' : ''}" style="left:${50 + Math.cos(a) * R / (R * 2 + 90) * 100}%;top:${50 + Math.sin(a) * R / (R * 2 + 90) * 100}%"><span>${ic(s[0], 'bold-duotone')}</span>${s[1]}</button>`; }).join('')}</div>`;
const B = {
  name: 'B · Орбита', short: 'B · Орбита',
  about: ['Жемчужина в центре, вокруг неё по орбите четыре действия. Тянешь жемчужину к нужному или просто тапаешь по иконке.', 'Главное действие всё равно отдельной кнопкой. Свайп и перетаскивание всегда продублированы кнопками.', 'Риск: больше движения и «игрушечности». На маленьком экране и с крупным шрифтом орбита теснится.'],
  screens: [
    ['Start', () => phone('', top() + `<div class="body" style="align-items:center;text-align:center"><p class="hi">Dobry wieczór, Maks</p><p class="q">Co robimy?</p>
      <div class="grow" style="display:grid;place-items:center">${orbit(112)}</div>
      <p class="cap" style="margin:-4px 0 10px">Przeciągnij perłę do celu albo dotknij ikony</p>
      <button class="pill" style="margin-bottom:4px">Muszę się uspokoić ${ic('arrow-right')}</button></div>` + tabs())],
    ['Тянешь к «Oddech»', () => phone('', top() + `<div class="body" style="align-items:center;text-align:center"><p class="hi">Puść, żeby zacząć</p><p class="q">Oddech · 2 min</p>
      <div class="grow" style="display:grid;place-items:center">${orbit(112, 0)}</div>
      <p class="cap" style="margin:-4px 0 10px">Wolny wydech pomaga zejść z napięcia</p>
      <button class="pill ghost" style="margin-bottom:4px">Anuluj</button></div>` + tabs())],
    ['Упражнение', () => exercise('Wolny wydech', 'B')],
    ['Чек-ин', () => phone('', top() + `<div class="body" style="align-items:center;text-align:center"><p class="hi">Szybki check-in</p><p class="q">Jak mocno to czujesz?</p>
      <div class="grow" style="display:grid;place-items:center"><div class="pad wheel" style="width:270px;height:270px;border-radius:50%"><div class="dots" style="border-radius:50%"></div>
      <span class="ax" style="top:10px;left:50%;transform:translateX(-50%)">Złość</span><span class="ax" style="right:10px;top:50%">Lęk</span><span class="ax" style="bottom:10px;left:50%;transform:translateX(-50%)">Smutek</span><span class="ax" style="left:10px;top:50%">Spokój</span>
      <div class="knob" style="left:62%;top:28%" role="slider" aria-label="Emocja i siła" tabindex="0"></div></div></div>
      <p class="ci-w" style="font:700 18px Pally;margin:0 0 12px">Złość · 7 z 10</p>
      <button class="pill" style="margin-bottom:6px">Zapisz</button></div>` + tabs())]
  ]
};

/* ----- concept C: editorial ----- */
const C = {
  name: 'C · Журнал', short: 'C · Журнал',
  about: ['Типографика вместо украшений: крупная дата, одна фраза, нумерованный список. Жемчужина маленькая, как печать.', 'Самый спокойный и самый «читаемый». Отлично масштабируется на дневник и статистику.', 'Риск: меньше «вау» и интерактива. Держится на шрифте и отступах, ошибок не прощает.'],
  screens: [
    ['Start', () => phone('', top() + `<div class="body"><div style="display:flex;justify-content:space-between;align-items:flex-end;margin-top:18px"><div><div class="date">20</div><p class="hi" style="margin:4px 0 0">grudnia, niedziela</p></div>${pearl(54, false)}</div>
      <p class="q" style="margin-top:18px">Dobry wieczór.<br>Co teraz?</p>
      <button class="pill" style="margin:18px 0 8px">Muszę się uspokoić ${ic('arrow-right')}</button>
      <ul class="ed" style="padding:0;margin:8px 0 0"><li><b>01</b><span>Szybki check-in</span><small>10 s</small></li><li><b>02</b><span>Wolny wydech</span><small>2 min</small></li><li><b>03</b><span>Mój plan bezpieczeństwa</span><small></small></li></ul></div>` + tabs())],
    ['Тап по жемчужине', () => phone('', top() + `<div class="body" style="text-align:center"><p class="hi" style="margin-top:28px">Oddychaj w rytmie</p>
      <div class="grow" style="display:grid;place-items:center"><div><div class="date ex-n" style="font-size:140px">4</div><p class="dsp bt">Wdech</p></div></div>
      <p class="cap">Dotknij, żeby zatrzymać · <span class="bc">3</span> oddechy</p><div style="height:14px"></div></div>` + tabs())],
    ['Упражнение', () => exercise('Wolny wydech', 'C')],
    ['Чек-ин', () => phone('', top() + `<div class="body"><p class="hi">Szybki check-in</p><p class="q" style="margin-bottom:14px">Teraz czuję…</p>
      <div class="words">${['złość', 'lęk', 'wstyd', 'smutek', 'pustkę', 'napięcie', 'ulgę', 'spokój', 'zmęczenie', 'radość'].map((w, i) => `<button class="${i === 0 || i === 5 ? 'on' : ''}">${w}</button>`).join('')}</div>
      <p class="hi" style="margin:20px 0 6px;color:var(--ink);font-weight:700">Jak mocno?</p>
      <div class="scale">${[...Array(11).keys()].map(n => `<button class="${n === 7 ? 'on' : ''}" aria-label="${n}">${n}</button>`).join('')}</div>
      <div class="grow"></div><button class="pill" style="margin-bottom:6px">Zapisz</button></div>` + tabs())]
  ]
};

/* ----- final direction: B + C typography ----- */
const head = (t, sub = '') => `<div style="margin-top:14px">${sub ? `<p class="hi" style="margin:0 0 2px">${sub}</p>` : ''}<p class="dsp">${t}</p></div>`;
const seg = (a, b) => `<div class="seg2"><span class="on">${a}</span><span>${b}</span></div>`;
const F = {
  name: 'B + C · Финал', short: 'Финал',
  about: ['Твой выбор: орбита на главном, типографика журнала во всех остальных разделах, палитра «Krem i miód».', 'Жемчужину на первом экране можно реально тащить к цели. При крупном шрифте орбита превращается в спокойный список, чтобы ничего не налезало.', 'Дальше: мелкие правки по твоим комментам, потом финальная спецификация и код.'],
  screens: [
    ['Start · тащи жемчужину', () => phone('fin', top() + `<div class="body" style="align-items:center;text-align:center"><p class="hi" style="font-size:17px">Dobry wieczór, Maks</p><p class="q fq" style="font-size:38px">Co robimy?</p>
      <div class="grow" style="display:grid;place-items:center">${orbit(112)}</div>
      <p class="cap fc" style="margin:-4px 0 10px;font-size:15px">Przeciągnij perłę do celu albo dotknij ikony</p>
      <button class="pill" style="margin-bottom:4px">Muszę się uspokoić ${ic('arrow-right')}</button></div>` + tabs())],
    ['Start · крупный шрифт', () => phone('big', top() + `<div class="body"><p class="hi" style="font-size:19px">Dobry wieczór</p><p class="q" style="font-size:40px">Co robimy?</p>
      <div style="display:flex;justify-content:center;margin:10px 0">${pearl(70, false)}</div>
      <button class="pill" style="min-height:64px;font-size:21px">Muszę się uspokoić</button>
      <ul class="ed big" style="padding:0;margin:12px 0 0">${sats.map(s => `<li>${ic(s[0], 'bold-duotone')}<span>${s[1]}</span></li>`).join('')}</ul></div>` + tabs())],
    ['Zestaw', () => phone('', top() + `<div class="body">${head('Zestaw')}${seg('Moje', 'Wszystkie')}
      <ul class="ed" style="padding:0;margin:6px 0 0">${[['Wolny wydech', '2 min', 1], ['5-4-3-2-1', '3 min', 1], ['Zimna woda na dłonie', '1 min', 0], ['Rozluźnij ramiona', '4 min', 0], ['Jeśli piszę wściekłą wiadomość…', 'plan', 0]].map((e, i) => `<li><b>0${i + 1}</b><span>${e[0]}</span><small>${e[1]}</small>${e[2] ? `<i class="star">${ic('stars-minimalistic', 'bold')}</i>` : ''}</li>`).join('')}</ul></div>` + tabs(1))],
    ['Dziennik', () => phone('', top() + `<div class="body">${head('Dziennik', 'Grudzień')}
      <ul class="ed" style="padding:0;margin:10px 0 0">${[['20', 'Złość', '7 → 3', 'Wolny wydech pomógł'], ['18', 'Lęk', '6 → 4', 'Po rozmowie z szefem'], ['15', 'Spokój', '2', 'Spacer wieczorem'], ['12', 'Wstyd', '8 → 5', 'Plan „nie piszę od razu”']].map(e => `<li style="align-items:flex-start"><b class="dn">${e[0]}</b><span><span class="et">${e[1]} <em>${e[2]}</em></span><small style="display:block">${e[3]}</small></span></li>`).join('')}</ul>
      <div class="grow"></div><button class="pill ghost" style="margin-bottom:6px">${ic('add-circle')} Nowy wpis</button></div>` + tabs(2))],
    ['Przegląd', () => phone('', top() + `<div class="body">${head('Przegląd', 'Ostatnie 7 dni')}
      <p class="q" style="font-size:20px;margin:14px 0">Po ćwiczeniu napięcie spadało średnio o <span class="hl">4 punkty</span>.</p>
      <div class="bars">${[['pn', 3], ['wt', 0], ['śr', 6], ['cz', 2], ['pt', 7], ['sb', 0], ['nd', 4]].map(d => `<div><i style="height:${d[1] * 13 + 4}px"></i><small>${d[0]}</small></div>`).join('')}</div>
      <p class="cap" style="text-align:left;margin-top:8px">Najczęściej wieczorem. Najlepiej działał wolny wydech.</p></div>` + tabs(3))],
    ['Ustawienia', () => phone('', top() + `<div class="body">${head('Ustawienia')}
      <ul class="ed set" style="padding:0;margin:8px 0 0">${[['Język', 'Polski'], ['Dźwięki', 'Wł.'], ['Wibracje', 'Wł.'], ['Tryb przeciążenia', 'Wył.'], ['Blokada aplikacji', 'Face ID'], ['Moje dane', ''], ['O aplikacji', '']].map(e => `<li><span>${e[0]}</span><small>${e[1]}</small>${ic('alt-arrow-right')}</li>`).join('')}</ul></div>` + tabs(4))],
    ['Plan bezpieczeństwa', () => phone('', top() + `<div class="body">${head('Mój plan', 'Na naprawdę trudne chwile')}
      <ol class="ed" style="padding:0;margin:8px 0 0">${['Po czym poznaję, że jest źle', 'Co mogę zrobić sam', 'Co mnie odciąga', 'Do kogo piszę', 'Profesjonalna pomoc', 'Bezpieczne miejsce', 'Dla czego warto'].map((e, i) => `<li><b>${i + 1}</b><span style="font-size:16px">${e}</span>${ic('alt-arrow-right')}</li>`).join('')}</ol></div>` + tabs(0))],
    ['Emergency · проверка', () => phone('stage', `<div class="bar1"><button class="iconbtn" aria-label="Zamknij">${ic('close-circle')}</button><span class="cap" style="font-weight:700;color:var(--ink)">Krok 1 z 4</span><span style="width:52px"></span></div>
      <div class="body"><div class="grow" style="display:flex;flex-direction:column;justify-content:center"><p class="dsp" style="font-size:31px;overflow-wrap:anywhere">Czy jesteś teraz w niebezpieczeństwie?</p><p class="hi" style="color:var(--ink)">Odpowiedz szczerze. To zostaje tylko na twoim telefonie.</p></div>
      <button class="pill danger" style="margin-bottom:10px">Tak, potrzebuję pomocy</button><button class="pill ghost" style="margin-bottom:10px">Nie</button><button class="pill ghost" style="margin-bottom:22px;background:transparent;border-color:transparent">Nie wiem</button></div>`)],
    ['Онбординг', () => phone('', `<div class="body" style="text-align:center;align-items:center"><div class="grow" style="display:grid;place-items:center">${pearl(120)}</div>
      <p class="dsp">Cześć. Jestem Steady.</p><p class="hi" style="margin:10px 0 24px">Pomagam zejść z emocji, kiedy jest ich za dużo. Bez kont, bez chmury, tylko ty i telefon.</p>
      <button class="pill" style="margin-bottom:10px">Zaczynamy</button><div class="dots3"><i class="on"></i><i></i><i></i></div></div>`)]
  ]
};
const CON = { F, A, B, C };

/* ----- render ----- */
function applyPal() {
  const p = T.palettes[pal], r = document.documentElement.style;
  for (const k of ['bg', 'bg2', 'surface', 'ink', 'ink2', 'accent', 'onAccent', 'accentInk', 'soft', 'stageFrom', 'stageTo', 'glow']) r.setProperty('--' + k, p[k]);
  p.pearl.forEach((c, i) => r.setProperty('--p' + (i + 1), c));
}
function render() {
  applyPal();
  const c = CON[concept];
  $('#concepts').innerHTML = Object.entries(CON).map(([k, v]) => `<button data-c="${k}" aria-pressed="${k === concept}">${v.name}</button>`).join('');
  $('#palettes').innerHTML = Object.entries(T.palettes).map(([k, v]) => `<button data-p="${k}" aria-pressed="${k === pal}"><i style="background:linear-gradient(135deg,${v.bg} 50%,${v.accent} 50%)"></i>${v.name}</button>`).join('');
  $('#about').innerHTML = `<div><h3>${c.name}</h3><p>${c.about[0]}</p></div><div><h3>Почему понятно</h3><p>${c.about[1]}</p></div><div><h3>Риск</h3><p>${c.about[2]}</p></div>`;
  $('#rail').innerHTML = c.screens.map(s => `<div class="slot"><b>${s[0]}</b>${s[1]()}</div>`).join('');
  bind();
  try { localStorage.setItem('st3c', concept); localStorage.setItem('st3p', pal); } catch (e) {}
}

/* breathing loop for a phone */
const loops = [];
function breathe(root, autoplay) {
  const p = root.querySelector('.pearl'), t = root.querySelector('.bt'), n = root.querySelector('.ex-n'), bc = root.querySelector('.bc');
  let on = false, timer, k = 0, count = 3;
  const step = () => {
    const inh = k % 2 === 0, dur = inh ? T.motion.inhale : T.motion.exhale;
    if (p) { p.classList.toggle('in', inh); p.classList.toggle('out', !inh); }
    if (t) t.textContent = inh ? 'Wdech nosem' : 'Powolny wydech';
    if (n) { let s = dur; n.textContent = s; const iv = setInterval(() => { s--; if (s > 0 && on) n.textContent = s; else clearInterval(iv); }, 1000); }
    if (!inh && bc) bc.textContent = ++count;
    k++; timer = setTimeout(() => on && step(), dur * 1000);
  };
  const start = () => { if (on) return; on = true; k = 0; step(); };
  const stop = () => { on = false; clearTimeout(timer); if (p) p.classList.remove('in', 'out'); if (t) t.textContent = 'Wdech nosem'; };
  if (autoplay) start();
  loops.push(stop);
  return { start, stop };
}
function dragPearl(ph) {
  const pe = ph.querySelector('.pearl'), box = pe.closest('.pw').parentElement, satsEl = [...ph.querySelectorAll('.sat')], q = ph.querySelector('.fq'), c = ph.querySelector('.fc');
  let sx, sy, on = false, hot = -1;
  const reset = () => { pe.style.animation = ''; pe.style.transition = 'transform .5s cubic-bezier(.2,.8,.2,1)'; pe.style.transform = ''; satsEl.forEach(x => x.classList.remove('hot')); q.textContent = 'Co robimy?'; c.textContent = 'Przeciągnij perłę do celu albo dotknij ikony'; };
  pe.addEventListener('pointerdown', e => { on = true; sx = e.clientX; sy = e.clientY; pe.setPointerCapture(e.pointerId); pe.style.transition = 'none'; pe.style.animation = 'none'; });
  pe.addEventListener('pointermove', e => { if (!on) return; const dx = e.clientX - sx, dy = e.clientY - sy; pe.style.transform = `translate(${dx}px,${dy}px)`; const pr = pe.getBoundingClientRect(); hot = -1; satsEl.forEach((s, j) => { const r = s.querySelector('span').getBoundingClientRect(); const d = Math.hypot(r.left + r.width / 2 - (pr.left + pr.width / 2), r.top + r.height / 2 - (pr.top + pr.height / 2)); const h = d < 80; s.classList.toggle('hot', h); if (h) hot = j; }); if (hot >= 0) { q.textContent = ['Oddech · 2 min', 'Check-in · 10 s', 'Mój plan', 'Zestaw'][hot]; c.textContent = 'Puść, żeby zacząć'; } else { q.textContent = 'Co robimy?'; c.textContent = 'Przeciągnij perłę do celu albo dotknij ikony'; } });
  pe.addEventListener('pointerup', () => { on = false; if (hot >= 0) { q.textContent = ['Zaczynamy oddech', 'Otwieram check-in', 'Otwieram plan', 'Otwieram zestaw'][hot]; setTimeout(reset, 1400); } else reset(); });
}
function bind() {
  loops.splice(0).forEach(f => f());
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  document.querySelectorAll('.slot').forEach((slot, i) => {
    const ph = slot.querySelector('.ph');
    // hold to breathe on home pearls
    if (i === 0 && concept !== 'C' && concept !== 'F') {
      const b = breathe(ph, false), pe = ph.querySelector('.pearl');
      pe.addEventListener('pointerdown', e => { e.preventDefault(); b.start(); });
      ['pointerup', 'pointerleave', 'pointercancel'].forEach(ev => pe.addEventListener(ev, () => b.stop()));
      pe.addEventListener('keydown', e => { if (e.key === ' ' || e.key === 'Enter') { e.preventDefault(); b.start(); } });
      pe.addEventListener('keyup', () => b.stop());
    }
    if (i === 1 && concept !== 'B' && concept !== 'F') breathe(ph, !reduce);
    if (concept === 'F' && i === 0) dragPearl(ph);
    if (i === 2 && ph.querySelector('.ex-p')) {
      const b = breathe(ph, !reduce), pb = ph.querySelector('.ex-p'), rp = ph.querySelector('.rp');
      let playing = !reduce;
      pb.onclick = () => { playing = !playing; playing ? b.start() : b.stop(); pb.innerHTML = playing ? ic('pause', 'bold') : ic('play', 'bold'); pb.setAttribute('aria-label', playing ? 'Pauza' : 'Wznów'); };
      if (rp) { const c = parseFloat(rp.getAttribute('stroke-dasharray')); let pct = .35; const iv = setInterval(() => { if (!document.body.contains(rp)) return clearInterval(iv); if (playing) { pct = (pct + .01) % 1; rp.style.strokeDashoffset = c * (1 - pct); } }, 1000); }
    }
    // check-in knob
    const pad = ph.querySelector('.pad'), knob = ph.querySelector('.knob'), w = ph.querySelector('.ci-w');
    if (pad && knob) {
      knob.style.background = `radial-gradient(circle at 35% 30%,#fff,var(--p2) 55%,var(--p3))`;
      knob.style.boxShadow = '0 6px 16px -6px rgba(0,0,0,.35)';
      const wheel = pad.classList.contains('wheel');
      const set = (x, y) => {
        x = Math.min(.95, Math.max(.05, x)); y = Math.min(.95, Math.max(.05, y));
        knob.style.left = x * 100 + '%'; knob.style.top = y * 100 + '%';
        if (!w) return;
        if (wheel) {
          const dx = x - .5, dy = y - .5, ang = (Math.atan2(dy, dx) * 180 / Math.PI + 450) % 360, d = Math.min(10, Math.round(Math.hypot(dx, dy) / .45 * 10));
          const lab = ['Złość', 'Lęk', 'Smutek', 'Spokój'][Math.round(ang / 90) % 4];
          w.textContent = `${lab} · ${d} z 10`; knob.setAttribute('aria-valuetext', w.textContent);
        } else {
          const words = y < .5 ? (x < .5 ? 'Napięty, rozdrażniony' : 'Podekscytowany, pełen energii') : (x < .5 ? 'Smutny, wyczerpany' : 'Spokojny, rozluźniony');
          w.textContent = words; knob.setAttribute('aria-valuetext', words);
        }
      };
      let drag = false;
      const mv = e => { if (!drag) return; const r = pad.getBoundingClientRect(); set((e.clientX - r.left) / r.width, (e.clientY - r.top) / r.height); };
      pad.addEventListener('pointerdown', e => { drag = true; pad.setPointerCapture(e.pointerId); mv(e); });
      pad.addEventListener('pointermove', mv);
      pad.addEventListener('pointerup', () => drag = false);
      knob.addEventListener('keydown', e => { const r = pad.getBoundingClientRect(), k = knob.getBoundingClientRect(); let x = (k.left + 22 - r.left) / r.width, y = (k.top + 22 - r.top) / r.height; const s = .05; if (e.key === 'ArrowLeft') x -= s; else if (e.key === 'ArrowRight') x += s; else if (e.key === 'ArrowUp') y -= s; else if (e.key === 'ArrowDown') y += s; else return; e.preventDefault(); set(x, y); });
    }
    ph.querySelectorAll('.chip,.words button').forEach(b => b.onclick = () => b.classList.toggle('on'));
    ph.querySelectorAll('.scale button').forEach(b => b.onclick = () => { ph.querySelectorAll('.scale button').forEach(x => x.classList.remove('on')); b.classList.add('on'); });
  });
}
document.addEventListener('click', e => {
  const c = e.target.closest('[data-c]'), p = e.target.closest('[data-p]');
  if (c) { concept = c.dataset.c; render(); }
  if (p) { pal = p.dataset.p; render(); }
});
const go = d => { const r = $('#rail'); r.scrollBy({ left: d * 362, behavior: 'smooth' }); };
$('#prev').onclick = () => go(-1); $('#next').onclick = () => go(1);
$('#rail').addEventListener('keydown', e => { if (e.key === 'ArrowLeft') go(-1); if (e.key === 'ArrowRight') go(1); });

const CMP = [['Узнаваемость', 9, 8, 6], ['Понятно, что делать', 9, 7, 9], ['Интерактив', 8, 9, 5], ['Минимализм', 8, 6, 9], ['Работает в панике', 9, 6, 8], ['VoiceOver / без анимации', 7, 5, 9], ['Сложность в SwiftUI', 6, 4, 8], ['Масштабируется на все разделы', 7, 6, 9]];
function cmp() {
  $('#cmp').innerHTML = `<tr><th>Критерий</th><th>A · Жемчужина</th><th>B · Орбита</th><th>C · Журнал</th></tr>` +
    CMP.map(r => `<tr><td>${r[0]}</td>${r.slice(1).map(v => `<td>${v}/10<div class="bar" style="width:${v * 10}%"></div></td>`).join('')}</tr>`).join('') +
    `<tr><td><b>Мой совет</b></td><td colspan="3">A как основа (жемчужина + одна кнопка), а для Дневника и Статистики взять типографику из C. B — только жест «потяни к цели», как бонус.</td></tr>`;
}
Promise.all([fetch('tokens.json').then(r => r.json()), fetch('icons.json').then(r => r.json())]).then(([t, i]) => { T = t; I = i; if (!T.palettes[pal]) pal = 'miod'; if (!CON[concept]) concept = 'F'; render(); cmp(); });
}
