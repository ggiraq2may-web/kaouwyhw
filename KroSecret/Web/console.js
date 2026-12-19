'use strict';
const $ = (q) => document.querySelector(q),
  $$ = (q) => Array.from(document.querySelectorAll(q));
const glyphs = {
  disk: 'M3 3H17L21 7V21H3ZM7 3V10H16V3M7 21V14H17V21M13 6V8',
  folder: 'M2 19V5H9L12 8H21V12M2 19L5 11H22L19 19Z',
  amp: 'M3 19V14M8 19V11M13 19V8M18 19V5M3 9L20 2',
  cabinet: 'M4 3H20V21H4ZM9 6H15M16 14A4 4 0 1 1 8 14A4 4 0 1 1 16 14',
  tape: 'M2 5H22V19H2ZM6 19L8 15H16L18 19M10 10A2 2 0 1 1 6 10A2 2 0 1 1 10 10H14A2 2 0 1 1 18 10A2 2 0 1 1 14 10',
  clip: 'M1 18H5L9 6H15L19 18H23M1 6H5M19 6H23',
  curve: 'M2 17H6Q9 17 11 12T17 7H22M12 3V6M12 18V21',
  cap: 'M3 6H21M3 19V17L7 12L10 16L15 8L21 18',

  bookmark: 'M6 4Q6 3 7 3H17Q18 3 18 4V21L12 17L6 21ZM9.5 9H14.5M12 6.5V11.5',
  settings:
    'M9 4L10 2H14L15 4L17 5L19.5 4.8L21.5 8.2L20 10.5V13.5L21.5 15.8L19.5 19.2L17 19L15 20L14 22H10L9 20L7 19L4.5 19.2L2.5 15.8L4 13.5V10.5L2.5 8.2L4.5 4.8L7 5ZM15.5 12A3.5 3.5 0 1 1 8.5 12A3.5 3.5 0 1 1 15.5 12',
  headphones:
    'M3 17V12A9 9 0 0 1 21 12V17M3 14Q3 12 5 12H8V20H5Q3 20 3 18ZM21 14Q21 12 19 12H16V20H19Q21 20 21 18Z',
  speaker: 'M3 9V15H7L12 19V5L7 9ZM16 9A5 5 0 0 1 16 15M18 5A9 9 0 0 1 18 19',
  left: 'M14 5L7 12L14 19',
  prev: 'M15 5L8 12L15 19',
  next: 'M9 5L16 12L9 19',
  down: 'M5 9L12 16L19 9',
  mic: 'M8 6A4 4 0 0 1 16 6V12A4 4 0 0 1 8 12ZM5 11V12A7 7 0 0 0 19 12V11M12 19V22',
  mute: 'M3 3L21 21M8 9V12A4 4 0 0 0 14 15M9 5A3.6 3.6 0 0 1 16 6V12M5 11V12A7 7 0 0 0 16 18M19 11V12L18.8 14M12 19V22',
  power: 'M12 2V11M6.7 5.1A9 9 0 1 0 17.3 5.1',
  sliders: 'M4 4V12M4 18V20M12 4V6M12 12V20M20 4V10M20 16V20M1.5 15H6.5M9.5 9H14.5M17.5 13H22.5',
  rooms: 'M2 10V14M6 7V17M10 4V20M14 8V16M18 5V19M22 10V14',
  library: 'M4 4V20M9 4V20M14 6L18 5L22 19L18 20Z',
  bypass: 'M4 4L20 20M13 3H15A6 6 0 0 1 21 9V13M3 10V15A6 6 0 0 0 9 21H14',
  wave: 'M2 9V15M6 5V19M10 8V16M14 4V20M18 7V17M22 10V14',
  echo: 'M5 8Q1 12 5 16M9 5Q2 12 9 19M13 7Q18 12 13 17M17 4Q25 12 17 20',
  pitch: 'M2 14Q5 2 8 14T14 14T20 14M16 7L19 4L22 7M19 4V10',
  focus: 'M2 11V13M6 7V17M10 4V20M14 9V16M18 12V14M19 2V8M16 5H22',
  end: 'M2 15V12Q12 3 22 12V16L17 18L15 14Q12 12 9 14L7 18L2 16Z',
  plus: 'M4 12H20M12 4V20',
  x: 'M6 6L18 18M6 18L18 6',
  check: 'M4 13L9 18L20 6',
  play: 'M7 4L20 12L7 20Z',
  stop: 'M5 5H19V19H5Z',
  trash: 'M4 6H20M9 6V3H15V6M6 6L7 21H17L18 6M10 10V17M14 10V17',
  refresh: 'M4 10A8 8 0 0 1 18.5 7L20 10M20 5V10H15M20 14A8 8 0 0 1 5.5 17L4 14M4 19V14H9',
  telegram: 'M2 11L22 3L18 21L10 15L17 8L7 13Z',
  server: 'M3 4H21V10H3ZM3 14H21V20H3ZM7 7H8M7 17H8',
  hand: 'M7 12V6Q9 3 10 6V12V3Q12 1 13 3V12V5Q15 3 16 5V13V8Q19 6 19 9V16Q18 22 12 22Q8 22 6 18L2 12Q2 9 5 11L7 13Z',
};
function icon(k) {
  return `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${glyphs[k]}"/></svg>`;
}
$$('[data-i]').forEach((n) => (n.innerHTML = icon(n.dataset.i)));
const safe = (x) =>
  String(x ?? '').replace(
    /[&<>"']/g,
    (a) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[a],
  );
const bridge = window.webkit?.messageHandlers?.consoleBus;
const send = (action, data = {}) => bridge?.postMessage({ action, ...data });
const base = [
  6, 50, 0, 22, 220, 30, -3, 40, 1, 0, 0, 0, 0, 0, 0, 6, 0.8, -3, 0, 6, -3, -3, 0, 0, 0, 0, 0, 0, 0, 2, 0.5,
  100, 100, 0, 0, -12, 0, 0, -3,
];
const options = { 22: ['Hard', 'Soft', 'Knee'], 23: ['إيقاف', 'تشغيل'], 34: cabinetNames, 37: tapeNames };
const modeNames = ['قياسي', 'النطاق الواسع', 'عزل الصوت'];
let micInfo = null;
const pathKeys = [24, 33, 36, 14, 28, 18, 11, 10, 9, 8];
const pathNames = ['AMP', 'CAB', 'TAPE', 'BUZZ', 'SHIFT', 'MAX', 'Clarity', 'Pitch', 'Delay', 'Silver'];
function currentPath() {
  return pathNames.filter((_, i) => v[pathKeys[i]]);
}
function trayClock() {
  $('#tray').textContent = new Date().toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });
}
trayClock();
setInterval(trayClock, 15000);
const params = {
  1: ['إرسال الصدى', 'wave', 0, 100, '%'],
  2: ['خرج الصوت', 'sliders', -12, 18, ' dB', 0.1],
  3: ['مستوى التكرار', 'echo', 0, 80, '%'],
  4: ['زمن التأخير', 'rooms', 50, 500, ' ms'],
  5: ['التغذية الراجعة', 'sliders', 0, 72, '%'],
  6: ['طبقة الصوت', 'pitch', -7, 7, ' st'],
  7: ['درجة الوضوح', 'focus', 0, 100, '%'],
  13: ['قوّة المايك', 'amp', 0, 100, '%'],
  15: ['الدخول', 'mic', -12, 24, ' dB', 0.1],
  16: ['سقف القصّ', 'clip', 0.01, 1, '', 0.01],
  17: ['الخروج', 'sliders', -24, 12, ' dB', 0.1],
  19: ['قبل القصّ', 'amp', -18, 24, ' dB', 0.1],
  20: ['السقف', 'cap', -24, 0, ' dB', 0.1],
  21: ['بعد القصّ', 'sliders', -24, 12, ' dB', 0.1],
  22: ['النمط'],
  23: ['تعويض المستوى'],
  25: ['المضخّم الأول', 'amp', -18, 24, ' dB', 0.1],
  26: ['المضخّم الثاني', 'amp', -18, 24, ' dB', 0.1],
  27: ['الخروج', 'sliders', -18, 12, ' dB', 0.1],
  29: ['الدخول', 'mic', 1, 4, '×', 0.05],
  30: ['العتبة', 'clip', 0.05, 1, '', 0.01],
  31: ['شدّة القصّ', 'curve', 0, 100, '%'],
  32: ['التماثل', 'sliders', 0, 100, '%'],
  34: ['الكابينة'],
  35: ['الخروج', 'sliders', -30, 6, ' dB', 0.1],
  37: ['الشريط'],
  38: ['الخروج', 'sliders', -30, 6, ' dB', 0.1],
};
const effects = [
  ['تأخير', 'echo', 9, 4, [3, 4, 5]],
  ['طبقة الصوت', 'pitch', 10, 6, [6]],
  ['وضوح', 'focus', 11, 7, [7]],
  ['Kro AMP', 'amp', 24, 25, [25, 26, 27]],
  ['Kro CAB', 'cabinet', 33, 35, [34, 35]],
  ['Kro TAPE', 'tape', 36, 38, [37, 38]],
  ['Kro BUZZ', 'clip', 14, 16, [15, 16, 17]],
  ['Kro SHIFT', 'curve', 28, 30, [29, 30, 31, 32]],
  ['Kro MAX', 'cap', 18, 20, [22, 19, 20, 21, 23]],
];
let v = base.slice(),
  library = [],
  active = 'studio',
  panel = '',
  service = 'tg',
  connected = { tg: '', dc: '' },
  ready = { tg: false, dc: false },
  rooms = [],
  servers = [],
  channels = [],
  guild = '',
  call = null,
  loading = false,
  dcError = false,
  search = '';
let toastTimer, debounce, modalOrigin;
function note(text) {
  $('#notice').textContent = text;
  $('#notice').hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => ($('#notice').hidden = true), 3500);
}
function store() {
  const saved = v.slice();
  if (held !== null) saved[1] = held;
  const storage = JSON.stringify({ v: saved, library });
  if (bridge) send('store', { storage });
  else
    try {
      localStorage.setItem('kro.v1', storage);
    } catch {}
}
function restore(storage) {
  try {
    let o = JSON.parse(storage);
    const validate = (a) =>
      Array.isArray(a) &&
      [13, base.length].includes(a.length) &&
      a.every(Number.isFinite) &&
      Number.isInteger(a[0]) &&
      a[0] >= 0 &&
      a[0] < bank.length;
    const expand = (a) =>
      base.map((d, k) => {
        if (k >= a.length) return d;
        if (k === 0) return a[0];
        if (options[k]) return options[k][a[k]] ? a[k] : d;
        if (params[k]) return Math.max(params[k][2], Math.min(params[k][3], a[k]));
        return a[k] > 0.5 ? 1 : 0;
      });
    if (validate(o.v)) v = expand(o.v);
    if (Array.isArray(o.library))
      library = o.library
        .filter((p) => validate(p?.v) && typeof p.name === 'string')
        .slice(0, 32)
        .map((p) => ({ name: p.name.slice(0, 32), v: expand(p.v) }));
  } catch {}
}
function patch() {
  send('patch', { v });
  clearTimeout(debounce);
  debounce = setTimeout(store, 180);
}
function page(key) {
  releaseHold();
  if (key !== 'studio') endAudition();
  if (panel) closeSheet();
  active = key;
  $$('main>section').forEach((el) => (el.hidden = el.id !== active));
  $$('nav button').forEach((el) =>
    el.setAttribute('aria-current', el.dataset.act === active ? 'page' : 'false'),
  );
  $('main').scrollTop = 0;
  $('#transport').hidden = active !== 'studio' && !call;
  if (key === 'rooms') accounts();
  if (key === 'library') drawLibrary();
  if (key === 'studio') paint();
}
function sheet(type, title, body) {
  releaseHold();
  if (!panel) modalOrigin = document.activeElement;
  panel = type;
  $('#overlay').hidden = false;
  $('#sheetTitle').textContent = title;
  $('#sheetBody').innerHTML = body;
  $('.sheet').scrollTop = 0;
  $('#shell > main').inert = $('header').inert = $('nav').inert = $('#transport').inert = true;
  $('.sheetTop button').focus({ preventScroll: true });
}
function closeSheet() {
  if (panel === 'microphone') send('endModes');
  if (panel === 'test') {
    clearTest();
    paint();
  }
  $('#overlay').hidden = true;
  panel = '';
  $('#shell > main').inert = $('header').inert = $('nav').inert = $('#transport').inert = false;
  $('#sheetBody').innerHTML = '';
  if (modalOrigin?.isConnected) modalOrigin.focus({ preventScroll: true });
}
function num(k) {
  const value = v[k];
  return (params[k][4] === ' dB' || k === 6) && value > 0 ? '+' + value + params[k][4] : value + params[k][4];
}
function fader(k, pre = '') {
  let [label, g, min, max, unit, step = 1] = params[k];
  if (options[k])
    return `<div class="choose"><label for="s${k}">${label}</label><select id="s${k}" data-index="${k}" dir="auto">${options[k].map((l, i) => `<option value="${i}" ${i === v[k] ? 'selected' : ''}>${safe(l)}</option>`).join('')}</select></div>`;
  return `<div class="fader" data-num="${k}"><i>${icon(g)}</i><label for="${pre}s${k}">${label}</label><input type="range" id="${pre}s${k}" min="${min}" max="${max}" step="${step}" value="${v[k]}" data-k="${k}" style="--amount:${(100 * (v[k] - min)) / (max - min)}%"><output id="${pre}o${k}" for="${pre}s${k}">${num(k)}</output></div>`;
}
// The fader sends new input. A momentary press goes to 100%, then restores
// the prior send without resetting any active delay or reverb buffer.
let held = null;
const holdButton = $('#hold');
function setSend(value) {
  v[1] = value;
  $('#s1').value = value;
  $('#o1').textContent = num(1);
  plot();
  send('patch', { v });
}
function holdSend() {
  if (held !== null) return;
  if (!v[8] || v[12]) return note('شغّل الكرت الفضي وألغِ التجاوز أولًا.');
  held = v[1];
  holdButton.setAttribute('aria-pressed', 'true');
  setSend(100);
}
function releaseHold() {
  if (held === null) return;
  const original = held;
  held = null;
  holdButton.setAttribute('aria-pressed', 'false');
  setSend(original);
}
holdButton.addEventListener('pointerdown', (e) => {
  if (!e.isPrimary || e.button !== 0) return;
  holdButton.setPointerCapture(e.pointerId);
  holdSend();
});
for (const e of ['pointerup', 'pointercancel', 'lostpointercapture'])
  holdButton.addEventListener(e, releaseHold);
holdButton.addEventListener('keydown', (e) => {
  if ([' ', 'Enter'].includes(e.key)) {
    e.preventDefault();
    holdSend();
  }
});
holdButton.addEventListener('keyup', releaseHold);
holdButton.addEventListener('contextmenu', (e) => e.preventDefault());
holdButton.addEventListener('blur', releaseHold);
window.addEventListener('blur', releaseHold);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) releaseHold();
});
function tiles() {
  $('#fx').innerHTML = [3, 4, 5, 6, 7, 8, 0, 1, 2]
    .map((i) => {
      const [label, g, sw, n] = effects[i];
      const summary =
        sw === 33
          ? 'IR ' + (v[34] + 1) + '/61'
          : sw === 36
            ? tapeNames[v[37]]
            : sw === 18
              ? options[22][v[22]]
              : num(n);
      return `<div class="tile ${v[sw] ? 'active' : ''}"><button data-act="switch" class="toggle" data-k="${sw}" role="switch" aria-label="تشغيل ${label}" aria-checked="${!!v[sw]}"><span>${icon('check')}</span></button><button data-act="detail" data-k="${i}" aria-label="ضبط ${label}"><b dir="auto">${label}</b><small>${icon(g)}${summary}</small></button></div>`;
    })
    .join('');
  let list = currentPath();
  $('#enabledCount').textContent = (v[12] ? 0 : list.length) + ' / 10';
  $('#activeFX').textContent = v[12] ? 'BYPASS' : list.length ? list.join(' › ') : 'DRY';
  $('#fx').classList.toggle('bypassed', !!v[12]);
}
function paint() {
  const p = bank[v[0]];
  $('#power').setAttribute('aria-pressed', !!v[8]);
  $('#unit').classList.toggle('off', !v[8] || !!v[12]);
  $('#bypass').setAttribute('aria-pressed', !!v[12]);
  $('#bypass span').textContent = v[12] ? 'استعادة المؤثرات' : 'تجاوز الكل';
  $('#preset-name').textContent = p.name;
  $('#index').textContent = String(v[0] + 1).padStart(2, '0') + ' / 15';
  $('#decay').textContent = p.decay.toFixed(2) + ' s';
  $('#faders').innerHTML = fader(13) + fader(1) + fader(2);
  tiles();
  plot();
}
function resetPanel() {
  paint();
  patch();
  if (active === 'library') drawLibrary();
}
function preset(i) {
  v[0] = (i + bank.length) % bank.length;
  v[1] = bank[v[0]].mix;
  v[8] = 1;
  v[12] = 0;
  resetPanel();
}
function presetButtons() {
  return bank
    .map(
      (p, i) =>
        `<button data-act="select" data-k="${i}" class="${i === v[0] ? 'on' : ''}"><small>${String(i + 1).padStart(2, '0')}</small><b>${p.name}</b><small>${p.decay.toFixed(2)} s</small>${i === v[0] ? '<i>' + icon('check') + '</i>' : ''}</button>`,
    )
    .join('');
}
function drawLibrary() {
  $('#allRooms').innerHTML = presetButtons();
  $('#saved').innerHTML =
    library
      .map(
        (o, i) =>
          `<div class="savedRow"><button data-act="recall" data-k="${i}"><b>${safe(o.name)}</b></button><button data-act="remove" data-k="${i}" aria-label="حذف"><i>${icon('trash')}</i></button></div>`,
      )
      .join('') || '<p>احفظ مزيجك المفضّل من الاستوديو حتى تسترجعه بضغطة واحدة.</p>';
}
function detail(i) {
  const [label, g, sw, n, keys] = effects[i];
  const info = [
    'يكرّر الصوت بعد فترة تختارها. التغذية الراجعة تحدّد عدد التكرارات.',
    'كل خطوة تغيّر طبقة الصوت بنصف نغمة. اسحب لليسار لصوت أغلظ أو لليمين لصوت أحدّ.',
    'يخفّف الترددات المنخفضة ويبرز تفاصيل الكلام.',
    'AMPER • مرحلتا التضخيم مع ضبط النغمة في المنتصف. غيّر الدخول والخرج أو شغّله مع صدى الكرت الفضي.',
    'Boogex • اختر من 61 استجابة أصلية للكابينة. يتوفر هنا مسار الكابينة فقط، دون مضخّم Boogex وبقية مراحله.',
    'CRTIV Tape Bus • استجابات الشريط الثماني الموجودة بالملف. التشبّع وتذبذب سرعة الشريط غير مضمّنين.',
    'BuzzCut • مسار القصّ العادي بعيّنة واحدة لكل عيّنة دخل. وضع رفع تردد العيّنات غير مفعّل.',
    'ClipShifter • قصّ أحادي بعتبة ثابتة. تحكّم بتماثل الجهتين. لا تتغيّر العتبة تلقائيًا في هذه النسخة.',
    'Clipmax • قصّ حاد أو ناعم أو متدرّج. خيار التعويض يغيّر مستوى الصوت تلقائيًا حسب النمط.',
  ][i];
  sheet(
    'effect',
    label,
    `<p>${info}</p>${keys.map((key) => fader(key)).join('')}<button class="primary" data-act="enable" data-k="${sw}">${v[sw] ? 'إيقاف التأثير' : 'تشغيل التأثير'}</button>`,
  );
}
function plot() {
  const c = $('#wave'),
    w = c.clientWidth,
    h = c.clientHeight;
  if (!w || !h) return;
  const d = Math.min(devicePixelRatio || 1, 3);
  if (c.width !== Math.round(w * d) || c.height !== Math.round(h * d)) {
    c.width = Math.round(w * d);
    c.height = Math.round(h * d);
  }
  const a = c.getContext('2d');
  a.setTransform(d, 0, 0, d, 0, 0);
  a.clearRect(0, 0, w, h);
  a.fillStyle = '#ffffff23';
  for (let x = 2; x < w; x += 10) for (let y = 7; y < h - 21; y += 10) a.fillRect(x, y, 1.05, 1.05);
  // A schematic of the selected reverb, deliberately separate from the OUT meter.
  const p = bank[v[0]],
    layers = 24,
    amp = (h - 25) * (0.52 + (0.38 * v[1]) / 100),
    start = 0.26 + 0.045 * Math.sin(v[0]),
    spread = 0.06 + Math.log(1 + p.decay) * 0.042;
  for (let r = layers; r >= 0; r--) {
    let t = r / layers;
    const grad = a.createLinearGradient(0, 0, w, 0);
    grad.addColorStop(0, '#28cc4126');
    grad.addColorStop(0.21, '#24e657');
    grad.addColorStop(0.48, '#d6ff63');
    grad.addColorStop(0.8, '#48eb70');
    grad.addColorStop(1, '#47df5426');
    a.beginPath();
    a.lineWidth = 0.85 + 0.45 * (1 - t);
    a.strokeStyle = grad;
    a.globalAlpha = 0.48 + 0.52 * (1 - t);
    for (let j = 0; j <= 205; j++) {
      const x = j / 205,
        xx = x - start - t * 0.23;
      const core = Math.exp(-Math.pow(xx / spread, 2));
      const tail = Math.exp(-Math.pow((xx - 0.25) / (0.093 + spread * 0.4), 2)) * 0.47;
      const fine = Math.exp(-Math.pow((xx - 0.43) / 0.1, 2)) * 0.15;
      const y =
        h -
        25 -
        t * 27 -
        amp *
          (0.99 - t * 0.61) *
          (core * (0.86 + 0.14 * Math.cos(xx * 36 + t * 5)) +
            tail * (0.8 + 0.2 * Math.sin(x * 26 + t * 7 + v[0])) +
            fine);
      if (!j) a.moveTo(0, y);
      else a.lineTo(x * w, y);
    }
    a.stroke();
  }
  a.globalAlpha = 1;
}
$('#levels').innerHTML = '<b></b>'.repeat(18);
const lamps = $$('#levels b');
function meter(x) {
  let n = Math.max(0, Math.floor((1 + (20 * Math.log10(Math.max(1e-5, x))) / 54) * 18));
  lamps.forEach((l, i) => (l.className = i < n ? (i >= 14 ? 'hot' : 'on') : ''));
}
new ResizeObserver(plot).observe($('#screen'));
document.addEventListener('input', (e) => {
  let el = e.target;
  if (el.id === 'outputLevel') {
    if (call?.service === 'dc') {
      call.listen = Number(el.value);
      $('#outputRead').textContent = call.listen + '%';
      send('outputLevel', { value: call.listen });
    }
    return;
  }
  if (el.type === 'range') {
    const k = +el.dataset.k;
    v[k] = Number(el.value);
    el.parentNode.querySelector('output').textContent = num(k);
    el.style.setProperty('--amount', ((el.value - el.min) * 100) / (el.max - el.min) + '%');
    patch();
    if (k === 1) {
      if (held !== null) {
        held = null;
        $('#hold').setAttribute('aria-pressed', 'false');
      }
      if (el.id === 'compares1') {
        $('#s1').value = v[1];
        $('#o1').textContent = num(1);
      }
      plot();
    }
    if (k > 2) tiles();
  }
  if (el.id === 'find') {
    search = el.value;
    filterRooms();
  }
});

function filterRooms() {
  const items = service === 'tg' ? rooms : guild ? channels : servers;
  const chosen = items.filter((r) => r.name.toLowerCase().includes(search.trim().toLowerCase()));
  const label = service === 'tg' ? 'صعود' : guild ? 'فتح الرابط' : 'الرومات';
  const action = service === 'tg' ? 'join' : guild ? 'restricted' : 'guild';
  $('#directory').innerHTML =
    chosen
      .map(
        (o) =>
          `<button data-act="${action}" data-id="${safe(o.id)}">${icon(o.channel ? 'telegram' : service === 'dc' && !guild ? 'server' : 'rooms')}<b>${safe(o.name)}</b><span>${label}</span></button>`,
      )
      .join('') ||
    `<p>${search ? 'ماكو نتيجة مطابقة.' : loading ? 'جاري التحديث…' : service === 'tg' ? 'ماكو محادثات صوتية نشطة حاليًا في مجموعاتك وقنواتك.' : dcError ? 'لم يمنح ديسكورد صلاحية عرض هذه القائمة.' : 'ماكو عناصر صوتية متاحة لهذا الحساب.'}</p>`;
}
function accounts() {
  $$('.seg button').forEach((el) => el.classList.toggle('on', el.dataset.act === service));
  const tg = service === 'tg',
    name = connected[service];
  const restriction =
    'المؤثرات تعمل في روم Kro عبر Discord Social SDK. رابط قناة السيرفر يفتح ديسكورد بصوته المعتاد.';
  const cfg = tg
    ? 'أضف API ID وAPI Hash للتطبيق في ملف الإعدادات قبل البناء.'
    : 'يتطلّب الربط إضافة Discord Social SDK ومعرّف التطبيق وتفعيل صلاحيات الاتصال قبل البناء.';
  if (!name) {
    $('#account').innerHTML =
      `<div class="sign"><i>${icon(tg ? 'telegram' : 'rooms')}</i><h2>${tg ? 'ربط تيليجرام' : 'ربط ديسكورد'}</h2><p>${tg ? 'اختر المحادثة النشطة من مجموعاتك وقنواتك ثم اصعد والمايك مكتوم.' : restriction}</p>
    ${ready[service] ? `<button class="primary" data-act="login">${loading ? 'جارٍ الربط…' : tg ? 'الدخول برقم الهاتف' : 'المتابعة عبر Discord'}</button>` : ''}
    </div><div class="block"><b>${bridge ? (ready[service] ? 'الخصوصية' : 'إعداد التطبيق') : 'معاينة الواجهة'}</b><p>${!bridge ? 'الربط الحقيقي متاح من مشروع الآيفون بعد إعداد المنصة. تقدر تجرّب المؤثرات من الاستوديو هنا بدون حساب.' : !ready[service] ? cfg : tg ? 'عند أول دخول تحتاج API ID وAPI Hash من my.telegram.org/apps. يحفظ الآيفون هذه البيانات والجلسة في Keychain.' : 'يتم تسجيل الدخول في شاشة ديسكورد الرسمية. لا يحتاج التطبيق إلى توكن حسابك الشخصي.'}</p></div>`;
    return;
  }
  $('#account').innerHTML =
    `<div class="block"><div class="row"><b>${safe(name)}</b><button class="minor" data-act="logout">تسجيل الخروج</button></div></div>
    ${tg ? '' : `<div class="block"><p>${restriction}</p><button class="primary" data-act="createLobby">إنشاء روم Kro خاص</button><button class="secondary" data-act="lobby">صعود برمز دعوة</button></div>`}
    <div class="racklabel"><h2>${tg ? 'الرومات النشطة' : guild ? safe(servers.find((s) => s.id === guild)?.name) : 'السيرفرات'}</h2><button class="minor" data-act="${guild && !tg ? 'servers' : 'refresh'}">${guild && !tg ? 'رجوع' : icon('refresh') + 'تحديث'}</button></div>
    <input id="find" type="search" placeholder="بحث بالاسم" value="${safe(search)}" aria-label="البحث بالاسم"><div id="directory" class="roomlist"></div>`;
  filterRooms();
}
function route() {
  $('.route').classList.toggle('live', !!call?.online);
  $('.route').dataset.act = call?.service === 'dc' && call.online ? 'callPanel' : 'rooms';
  $('.route').classList.toggle('busy', !!call && !call.online);
  $('#routename').textContent =
    (call?.name || 'اختيار روم صوتي') + (call?.service === 'dc' && call.count ? ' · ' + call.count : '');
  $('#status').textContent = call ? (call.online ? 'متصل' : 'جاري الصعود') : 'غير متصل';
  $('#transport').hidden = active !== 'studio' && !call;
  $('#try').hidden = !!call;
  $('#inCall').hidden = !call;
  if (!call) {
    meter(0);
    return;
  }
  $('#mute').disabled = !call.online;
  $('#mute').innerHTML = !call.online
    ? 'جاري الصعود…'
    : call.locked
      ? icon('hand') + 'طلب التحدّث'
      : call.muted
        ? icon('mute') + 'فتح المايك'
        : icon('mic') + 'كتم المايك';
  $('#speaker').innerHTML = icon('speaker') + '<span>' + (call.speaker ? 'السماعة' : 'مكبر الصوت') + '</span>';
  $('#speaker').setAttribute('aria-pressed', String(!!call.speaker));
  $('#speaker').classList.toggle('on', !!call.speaker);
  if (call.muted) meter(0);
}
function micStatus() {
  const preferred = modeNames[micInfo?.preferred] || 'تلقائي';
  const actual = modeNames[micInfo?.active] || 'تلقائي';
  $('#micLabel').textContent = micInfo?.running ? actual : 'نمط المايك';
  if ($('#modeDetails'))
    $('#modeDetails').textContent = micInfo
      ? 'المختار ' + preferred + (micInfo.running ? ' · الفعلي ' + actual : ' · المايك غير نشط')
      : 'الخيارات متاحة على الآيفون';
}
function microphone() {
  sheet(
    'microphone',
    'نمط المايك',
    `<div class="block"><b>النطاق الواسع · Wide Spectrum</b><p>يلتقط الأصوات المحيطة مع صوتك. اختره من لوحة الآيفون. يظهر عند دعم الجهاز والمايك الحالي له.</p><p id="modeDetails"></p></div>
 <p>القياسي للتوازن وعزل الصوت لتخفيف الضوضاء. في وضع التجربة يفتح المايك مؤقتًا من دون حفظ الصوت أو إرساله.</p>
 ${bridge ? '<button data-act="modes" class="primary">فتح أنماط المايك في iOS</button>' : '<p>المعاينة لا تتحكم بأنماط النظام. افتح المشروع على الآيفون للوصول إليها.</p>'}`,
  );
  micStatus();
}
function callPanel() {
  if (!call?.online || call.service !== 'dc') return;
  sheet(
    'call',
    'روم Kro الخاص',
    `<h2 dir="ltr">Discord · Kro</h2><p id="who">${call.count ?? '—'} مشارك في الروم</p><div class="fader"><i>${icon('headphones')}</i><label for="outputLevel">الاستماع</label><input id="outputLevel" type="range" min="0" max="100" value="${call.listen}"><output id="outputRead">${call.listen}%</output></div>
 <button class="primary" data-act="shareLobby">مشاركة رمز الدعوة</button><p>شارك الرمز مع المدعوين فقط. يختار الطرف الآخر صعود برمز دعوة في نفس تطبيق Kro.</p>`,
  );
}
window.receive = (m) => {
  switch (m.event) {
    case 'micMode':
      micInfo = m;
      micStatus();
      break;
    case 'members':
      if (call?.service === 'dc') {
        call.count = m.count;
        if ($('#who')) $('#who').textContent = m.count + ' مشارك في الروم';
        route();
      }
      break;
    case 'config':
      ready = { tg: m.tg, dc: m.dc };
      restore(m.storage);
      resetPanel();
      if (active === 'rooms') accounts();
      break;
    case 'notice':
      loading = false;
      note(m.text);
      if (active === 'rooms') accounts();
      break;
    case 'auth':
      loading = false;
      connected[m.service] = m.step === 'ready' ? m.name : '';
      if (!connected[m.service]) {
        if (m.service === 'tg') rooms = [];
        else {
          servers = [];
          guild = '';
          channels = [];
        }
      }
      if (active === 'rooms') accounts();
      break;
    case 'listing':
      loading = true;
      if (active === 'rooms') accounts();
      break;
    case 'rooms':
      rooms = m.items;
      loading = false;
      if (active === 'rooms') accounts();
      break;
    case 'servers':
      servers = m.items;
      loading = false;
      dcError = !m.ok;
      if (active === 'rooms') accounts();
      break;
    case 'channels':
      if (guild !== m.guild) return;
      channels = m.items;
      loading = false;
      dcError = !m.ok;
      if (active === 'rooms') accounts();
      break;
    case 'joining':
    case 'live':
      endAudition();
      call = {
        name: m.name,
        service: m.service,
        online: m.event === 'live',
        muted: true,
        listen: 100,
        speaker: false,
        locked: !!m.locked,
      };
      page('studio');
      route();
      break;
    case 'participants':
      if (call) {
        call.locked = m.locked;
        if (call.locked) call.muted = true;
        route();
      }
      break;
    case 'muted':
      if (call) {
        call.muted = m.value;
        call.locked = m.locked;
        route();
      }
      break;
    case 'speaker':
      if (call) {
        call.speaker = !!m.value;
        route();
      }
      break;
    case 'level':
      if (call) meter(m.peak);
      break;
    case 'left':
      if (panel === 'call') closeSheet();
      call = null;
      route();
      break;
    case 'previewLevel':
      if (playing?.id === m.id || loopNode?.id === m.id) meter(m.peak);
      break;
    case 'previewEnd':
      if (loopNode?.id === m.id) endAudition();
      if (playing?.id === m.id) {
        playing = null;
        meter(0);
        if (panel === 'test') testSheet();
      }
      break;
    case 'recording':
      if (panel === 'test') started();
      else send('endRecord', { keep: false });
      break;
    case 'cancelled':
      if (panel === 'test') testSheet();
      break;
    case 'background':
      releaseHold();
      endAudition();
      if (panel === 'test') closeSheet();
      break;
    case 'sample':
      if (panel === 'test') {
        clip = new Float32Array(bytes(m.audio).buffer);
        rate = m.rate;
        testSheet();
      }
      break;
  }
};
// The local audition and the real-time native capture use the same C++ source.
const bytes = (b) => Uint8Array.from(atob(b), (c) => c.charCodeAt(0));
let clip = null,
  rate = 48000,
  wasm,
  ctx,
  playing,
  stream,
  recorder,
  recordTimer,
  clock,
  epoch = 0,
  sourceKind = '';
async function audio() {
  const AudioContext = window.AudioContext || window.webkitAudioContext;
  if (!AudioContext) throw new Error('Web Audio is unavailable');
  if (!ctx) ctx = new AudioContext();
  if (ctx.state !== 'running') await ctx.resume();
  if (ctx.state !== 'running') throw new Error('Web Audio could not start');
  return ctx;
}
function ensureWasm() {
  if (!wasm)
    wasm = new WebAssembly.Instance(new WebAssembly.Module(bytes(wasm64)), {
      env: {
        pow: Math.pow,
        powf: Math.pow,
        expf: Math.exp,
        sinf: Math.sin,
        log1pf: Math.log1p,
        log10f: Math.log10,
        sinhf: Math.sinh,
      },
    }).exports;
}
// Stream small blocks for the comparison player. Moving a fader neither restarts
// playback nor clears the impulse response that is already decaying.
let previewSerial = 0;
function nativePreview(dry, loop) {
  const id = ++previewSerial;
  const raw = new Uint8Array(clip.buffer, clip.byteOffset, clip.byteLength);
  let binary = '';
  for (let i = 0; i < raw.length; i += 8192)
    binary += String.fromCharCode(...raw.subarray(i, i + 8192));
  send('preview', { id, dry, loop, rate, audio: btoa(binary) });
  return { id, disconnect: () => send('stopPreview', { id }) };
}
function stopPlay() {
  if (playing) {
    playing.onaudioprocess = null;
    playing.disconnect();
    playing = null;
  }
  if (!call) meter(0);
}
async function listen(dry) {
  if (!clip || call) return;
  stopPlay();
  if (bridge) {
    playing = nativePreview(dry, false);
    testSheet(dry ? 'dry' : 'wet');
    return;
  }
  const data = clip, sourceRate = rate;
  let c;
  try {
    c = await audio();
    ensureWasm();
  } catch {
    note('تعذّر تشغيل محرك الصوت في هذا المتصفح.');
    return;
  }
  if (data !== clip || call || panel !== 'test') return;
  const step = sourceRate / c.sampleRate;
  wasm.clear();
  const node = (playing = c.createScriptProcessor(1024, 0, 1));
  const floats = new Float32Array(wasm.memory.buffer, wasm.block(), 1024);
  const params = new Float32Array(wasm.memory.buffer, wasm.params(), base.length);
  let cursor = 0,
    quiet = 0;
  node.onaudioprocess = (e) => {
    const out = e.outputBuffer.getChannelData(0);
    if (playing !== node) {
      out.fill(0);
      return;
    }
    for (let j = 0; j < out.length; j++) {
      const k = Math.floor(cursor);
      floats[j] = k >= data.length ? 0 : data[k] + ((data[k + 1] ?? 0) - data[k]) * (cursor - k);
      cursor += step;
    }
    params.set(v);
    if (dry) params[12] = 1;
    const peak = wasm.render(out.length, c.sampleRate);
    meter(peak);
    for (let j = 0; j < out.length; j++) out[j] = floats[j] * 0.62;
    if (cursor > data.length) {
      quiet = peak < 0.000015 ? quiet + out.length : 0;
      if ((dry || quiet > 0.85 * c.sampleRate || cursor > data.length + rate * 36) && !node.done) {
        node.done = true;
        setTimeout(() => {
          if (node === playing) {
            stopPlay();
            if (panel === 'test') testSheet();
          }
        }, 80);
      }
    }
  };
  node.connect(c.destination);
  testSheet(dry ? 'dry' : 'wet');
}
async function pluck() {
  stopPlay();
  try {
    if (!bridge) await audio();
  } catch {
    note('تعذّر تشغيل محرك الصوت في هذا المتصفح.');
    return;
  }
  rate = 48000;
  clip = new Float32Array(rate * 2);
  for (const [t, f] of [
    [0.08, 196],
    [0.46, 246.94],
    [0.86, 293.66],
    [1.35, 392],
  ]) {
    for (let i = 0; i < rate * 0.54; i++) {
      let s = i / rate,
        a = s * f * Math.PI * 2;
      clip[Math.round(rate * t) + i] +=
        0.24 *
        (1 - Math.exp(-s * 1200)) *
        Math.exp(-s * 8.4) *
        (Math.sin(a) + 0.45 * Math.sin(a * 2) + 0.22 * Math.sin(3 * a));
    }
  }
  sourceKind = 'نغمة تجريبية';
  listen(false);
}
function clearTimers() {
  clearInterval(clock);
  clearTimeout(recordTimer);
}
function started() {
  stopPlay();
  clearTimers();
  sourceKind = 'عيّنة صوتك';
  let start = performance.now();
  sheet(
    'test',
    'تسجيل العيّنة',
    '<b id="clock">00:05</b><p>تكلّم الآن. التسجيل محلي ويتوقّف تلقائيًا بعد خمس ثوانٍ.</p><button data-act="done" class="primary">' +
      icon('stop') +
      'إنهاء التسجيل</button>',
  );
  clock = setInterval(() => {
    if ($('#clock'))
      $('#clock').textContent = '00:0' + Math.max(0, 5 - Math.floor((performance.now() - start) / 1000));
  }, 100);
  if (!bridge) recordTimer = setTimeout(() => endRecording(true), 5000);
}
function clearTest() {
  ++epoch;
  stopPlay();
  endRecording(false);
  if (clip) clip.fill(0);
  clip = null;
  sourceKind = '';
  if (ctx?.state === 'running') ctx.suspend();
}
function endRecording(keep) {
  clearTimers();
  if (bridge) {
    send('endRecord', { keep });
    return;
  }
  if (recorder?.state === 'recording') {
    if (!keep) recorder.onstop = null;
    recorder.stop();
  }
  if (stream) stream.getTracks().forEach((t) => t.stop());
  stream = recorder = null;
}
async function record() {
  stopPlay();
  if (bridge) {
    send('record');
    return;
  }
  const id = ++epoch;
  try {
    const c = await audio();
    if (panel !== 'test' || epoch !== id) return;
    const mic = await navigator.mediaDevices.getUserMedia({
      audio: { channelCount: 1, echoCancellation: false, autoGainControl: false, noiseSuppression: false },
    });
    if (panel !== 'test' || epoch !== id) {
      mic.getTracks().forEach((t) => t.stop());
      return;
    }
    stream = mic;
    const chunks = [];
    recorder = new MediaRecorder(stream);
    recorder.ondataavailable = (e) => {
      if (e.data.size) chunks.push(e.data);
    };
    recorder.onstop = async () => {
      try {
        const decoded = await c.decodeAudioData(await new Blob(chunks).arrayBuffer());
        if (id !== epoch || panel !== 'test') return;
        rate = decoded.sampleRate;
        clip = decoded.getChannelData(0).slice(0, rate * 5);
        testSheet();
      } catch {
        if (panel === 'test') {
          testSheet();
          note('جرّب تسجيل عيّنة أطول.');
        }
      }
    };
    recorder.start();
    started();
  } catch {
    endRecording(false);
    note('الميكروفون غير متاح في هذا العارض. جرّب النغمة المدمجة أو افتح المعاينة في متصفح يسمح بالمايك.');
  }
}
function testSheet(mode = '') {
  clearTimers();
  sheet(
    'test',
    'جرّب صوتك',
    `<p>${clip ? sourceKind + ' · ' + (clip.length / rate).toFixed(1) + ' ث' : 'سجّل خمس ثوانٍ واسمع الفرق. تُمسح العيّنة عند إغلاق هذه النافذة.'}</p>
 ${clip ? `<div class="block"><div class="row"><b>${v[12] ? 'تجاوز الكل' : v[8] ? bank[v[0]].name : 'الصدى متوقف'}</b><small>${num(2)}</small></div>${fader(1, 'compare')}<div class="testActions"><button class="secondary ${mode === 'dry' ? 'on' : ''}" data-act="dry">${icon('play')}الأصلي</button><button class="secondary ${mode === 'wet' ? 'on' : ''}" data-act="wet">${icon('play')}بالمؤثرات</button></div>${mode ? '<button data-act="stop" class="danger">' + icon('stop') + 'إيقاف الاستماع</button>' : ''}<button data-act="audition" class="primary">${icon('sliders')}تعديل أثناء الاستماع</button></div>` : ''}
 <button data-act="record" class="primary">${icon('mic')}${clip ? 'تسجيل عيّنة جديدة' : 'تسجيل عيّنة'}</button>
 <button data-act="demo" class="secondary">${icon('wave')}تشغيل نغمة تجريبية</button>`,
  );
}

let loopNode = null;
async function audition() {
  if (!clip || call || loopNode) return;
  stopPlay();
  if (bridge) {
    loopNode = nativePreview(false, true);
    showAudition();
    return;
  }
  const data = clip, hz = rate;
  let c;
  try {
    c = await audio();
    ensureWasm();
  } catch {
    note('تعذّر تشغيل محرك الصوت في هذا المتصفح.');
    return;
  }
  if (data !== clip || call || loopNode || panel !== 'test') return;
  wasm.clear();
  // Local audition only. The microphone for calls runs entirely in native code.
  const node = (loopNode = c.createScriptProcessor(1024, 0, 1));
  const floats = new Float32Array(wasm.memory.buffer, wasm.block(), 1024);
  const settings = new Float32Array(wasm.memory.buffer, wasm.params(), base.length);
  let cursor = 0,
    peak = 0;
  const step = hz / c.sampleRate;
  node.onaudioprocess = (e) => {
    const out = e.outputBuffer.getChannelData(0);
    if (node !== loopNode) {
      out.fill(0);
      return;
    }
    for (let j = 0; j < out.length; j++) {
      const k = Math.floor(cursor);
      const fade = Math.max(0, Math.min(1, k / 128, (data.length - 1 - k) / 128));
      floats[j] = k >= data.length ? 0 : fade * (data[k] + ((data[k + 1] ?? 0) - data[k]) * (cursor - k));
      cursor += step;
      if (cursor >= data.length + hz * 0.65) cursor = 0;
    }
    settings.set(v);
    peak = Math.max(peak * 0.88, wasm.render(out.length, c.sampleRate));
    meter(peak);
    for (let j = 0; j < out.length; j++) out[j] = floats[j] * 0.62;
  };
  node.connect(c.destination);
  showAudition();
}
function showAudition() {
  panel = 'mix';
  closeSheet();
  paint();
  $('#try').innerHTML = icon('stop') + 'إيقاف التجربة';
  $('#try').classList.add('stop');
  $('#routename').textContent = sourceKind;
  $('#status').textContent = 'تجربة محليّة';
}
function endAudition() {
  if (!loopNode) return;
  loopNode.onaudioprocess = null;
  loopNode.disconnect();
  loopNode = null;
  $('#try').innerHTML = icon('play') + 'جرّب صوتك';
  $('#try').classList.remove('stop');
  clearTest();
  route();
}

document.addEventListener('change', (e) => {
  if (e.target.dataset.index) {
    const k = +e.target.dataset.index;
    v[k] = +e.target.value;
    tiles();
    patch();
  }
});
document.addEventListener('click', (e) => {
  if (e.target === $('#overlay')) {
    closeSheet();
    return;
  }
  let button = e.target.closest('button[data-act]');
  if (!button) return;
  releaseHold();
  const { act, k, id } = button.dataset;
  const i = Number(k);
  switch (act) {
    case 'chain':
      sheet(
        'chain',
        'مسار الصوت',
        `<div class="block"><b dir="ltr">${v[12] ? 'BYPASS' : currentPath().join(' → ') || 'DRY'}</b><p>ضع علامة على أكثر من بلوقن لتشغيلها معًا. اضغط الاسم لضبطه. الحفظ يشمل المفاتيح والقيم.</p></div>
      <p>اضبط إرسال الصدى على صفر، ثم اضغط مطولًا «صدى لحظي» وقت الكلام. عند الإفلات يرجع الشريط لمستواه ويكمل الصدى إلى أن يتلاشى. إطفاء الكرت أو تجاوز الكل يقطعه فورًا.</p>
      <button class="primary" data-act="pair">تشغيل المضخّم + الصدى</button>`,
      );
      break;
    case 'pair':
      v[24] = v[8] = 1;
      v[12] = 0;
      if (!v[1]) v[1] = bank[v[0]].mix;
      if (v[25] === 0) v[25] = 6;
      closeSheet();
      resetPanel();
      note('المضخّم والصدى شغّالان معًا');
      break;
    case 'micPanel':
      endAudition();
      microphone();
      break;
    case 'modes':
      if (bridge) send('modes');
      break;
    case 'createLobby':
      if (call) return note('غادر الروم الحالي أولًا.');
      send('createLobby');
      break;
    case 'callPanel':
      callPanel();
      break;
    case 'shareLobby':
      if (call?.online) send('shareLobby');
      break;
    case 'external':
      if (call) return note('غادر المكالمة أولًا.');
      send('openDiscord', { guild, channel: id });
      closeSheet();
      break;

    case 'studio':
    case 'rooms':
    case 'library':
      page(act);
      return;
    case 'save':
      sheet(
        'save',
        'حفظ الإعدادات',
        `<input maxlength="32" type="text" id="title" placeholder="اسم المزيج" aria-label="اسم المزيج"><button class="primary" data-act="confirm">حفظ في مكتبتي</button>`,
      );
      $('#title').focus();
      break;
    case 'confirm': {
      const name = $('#title').value.trim() || bank[v[0]].name + ' · ' + (library.length + 1);
      if (library.length >= 32) return note('المكتبة ممتلئة. احذف إعدادًا قبل الحفظ.');
      library.unshift({ name, v: v.slice() });
      store();
      closeSheet();
      if (active === 'library') drawLibrary();
      note('تم الحفظ في مكتبتي');
      break;
    }
    case 'recall':
      v = library[i].v.slice();
      page('studio');
      resetPanel();
      note('تم تطبيق الإعدادات');
      break;
    case 'remove':
      sheet(
        'remove',
        'حذف الإعداد؟',
        `<p>${safe(library[i].name)}</p><button class="danger" data-act="delete" data-k="${i}">حذف</button>`,
      );
      break;
    case 'delete':
      library.splice(i, 1);
      store();
      closeSheet();
      drawLibrary();
      break;
    case 'settings':
      sheet(
        'settings',
        'الإعدادات',
        `<div class="block"><div class="row"><b>KroSecret</b><small>iPHONE / XP 1.1</small></div>
 <p>${bridge ? 'واجهة آيفون · المعالجة محلية' : 'معاينة تفاعلية للاستوديو. ربط الحسابات والصعود متاحان في مشروع الآيفون بعد الإعداد.'}</p></div>
 <p>تؤثّر الإضافات على صوت المايك فقط. تبدأ كل مكالمة مكتومة. محدد الخرج مفعّل دائمًا. اضغط المربع للتشغيل، والاسم للضبط. أزرار Kro تستخدم أجزاء محددة من معالجة الإضافات الأصلية. تفاصيل كل جزء تحت اسمه.</p>
 <button class="secondary" data-act="reset">استعادة الإعدادات الأصلية</button>${bridge && !connected.tg && !call ? '<button class="minor" data-act="resetTG">مسح بيانات تطبيق تيليجرام المحلية</button>' : ''}<div id="credit">© Kro · Dev @krofullpower</div>`,
      );
      break;
    case 'reset':
      v = base.slice();
      closeSheet();
      resetPanel();
      note('تمت استعادة الإعدادات');
      break;
    case 'close':
      closeSheet();
      break;
    case 'next':
      preset(v[0] + 1);
      break;
    case 'prev':
      preset(v[0] - 1);
      break;
    case 'presets':
      sheet('presets', 'صدى الكرت الفضّي', '<div class="presets">' + presetButtons() + '</div>');
      break;
    case 'select':
      preset(i);
      if (panel) closeSheet();
      page('studio');
      break;
    case 'silver':
      v[8] = 1 - v[8];
      v[12] = 0;
      resetPanel();
      break;
    case 'bypass':
      v[12] = 1 - v[12];
      resetPanel();
      break;
    case 'detail':
      detail(i);
      break;
    case 'switch':
    case 'enable':
      v[i] = 1 - v[i];
      v[12] = 0;
      if (panel) closeSheet();
      resetPanel();
      break;
    case 'test':
      if (loopNode) endAudition();
      else if (!call) testSheet();
      break;
    case 'audition':
      audition();
      break;
    case 'record':
      record();
      break;
    case 'done':
      endRecording(true);
      break;
    case 'demo':
      pluck();
      break;
    case 'stop':
      stopPlay();
      testSheet();
      break;
    case 'wet':
    case 'dry':
      listen(act === 'dry');
      break;
    case 'tg':
    case 'dc':
      service = act;
      search = '';
      accounts();
      break;
    case 'login':
      if (!loading && ready[service]) {
        loading = true;
        accounts();
        send('login', { service });
      }
      break;
    case 'resetTG':
      send('resetTG');
      closeSheet();
      break;
    case 'logout':
      send('logout', { service });
      break;
    case 'refresh':
      loading = true;
      search = '';
      accounts();
      send('refresh', { service });
      break;
    case 'servers':
      search = guild = '';
      accounts();
      break;
    case 'guild':
      guild = id;
      channels = [];
      search = '';
      loading = true;
      dcError = false;
      accounts();
      send('channels', { guild });
      break;
    case 'restricted':
      sheet(
        'discordLink',
        'قناة السيرفر',
        `<p>يفتح الرابط تطبيق ديسكورد أو المتصفح. صوت مكالمة السيرفر هناك لا يمر بمؤثرات Kro.</p><button class="primary" data-act="external" data-id="${safe(id)}">فتح القناة في Discord</button>`,
      );
      break;
    case 'lobby':
    case 'join':
      if (call) return note('غادر الروم الحالي أولًا.');
      send('join', { service, id, name: rooms.find((r) => r.id === id)?.name || 'Discord' });
      break;
    case 'leave':
      send('leave');
      break;
    case 'mute':
      if (call?.online) call.locked ? send('hand') : send('mute', { value: !call.muted });
      break;
    case 'speaker':
      if (call) send('speaker', { value: !call.speaker });
      break;
  }
});
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && panel) closeSheet();
  if (e.key === 'Enter' && panel === 'save') $('[data-act=confirm]').click();
});
if (!bridge)
  try {
    restore(localStorage.getItem('kro.v1'));
  } catch {}
send('ready');
page('studio');
if (!bridge) patch();
