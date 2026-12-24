import { Voice, isStop } from './voice.js';

const $ = (id) => document.getElementById(id);
const card = $('card');
const glass = $('glass');
const badge = $('badge');
const log = $('log');
const input = $('input');
let settings = await sky.invoke('settings');
let answer = null; // párrafo que se está escribiendo
let heard = null; // lo que se va oyendo en directo
let steps = null;
let spoken = '';
let state = 'idle';
let note = '';
let live = false;
let hearing = false; // micrófono abierto
let hands = false; // el turno empezó hablando
let acted = false; // ya ha empezado a actuar en este turno
let pinned = false; // el usuario ha desplegado el panel a propósito
let asking = null;

// ---------- Panel o insignia ----------
new ResizeObserver(() => sky.invoke('resize', card.offsetHeight, card.offsetWidth)).observe(card);
const down = () => { log.scrollTop = log.scrollHeight; };
const calm = matchMedia('(prefers-reduced-motion: reduce)');

const busy = () => live || hearing || state !== 'idle';
function update() {
  if (!busy() && !note) { hands = acted = pinned = false; }
  if (asking) pinned ||= false;
  const mini = !asking && !pinned && (live || hearing || hands || acted) && !input.value.trim();
  $('fold').hidden = !(pinned && busy());
  $('pill-text').textContent = note || (state === 'idle' || state === 'listening' ? 'Escuchando' : 'Trabajando');
  $('status-text').textContent = note;
  $('status').hidden = !note && $('clear-notes').hidden && $('fold').hidden;
  const mode = mini ? 'mini' : 'full';
  if (card.dataset.mode !== mode) { card.dataset.mode = mode; morph(mini); }
}

let turn = 0;
/** El panel se pliega dentro de la insignia, y vuelve a salir de ella. */
function morph(mini) {
  const mine = ++turn;
  for (const e of [glass, badge]) { e.getAnimations().forEach((a) => a.cancel()); e.hidden = false; }
  if (!mini) down();
  const w = glass.offsetWidth;
  const h = glass.offsetHeight;
  const side = Math.max(0, w / 2 - 34);
  const open = { clipPath: 'inset(0 0 0 0 round 27px)', opacity: 1, filter: 'hue-rotate(0deg)' };
  const shut = { clipPath: `inset(${Math.max(0, h - 78)}px ${side}px 10px ${side}px round 24px)`, opacity: 0, filter: 'hue-rotate(25deg)' };
  const o = { duration: calm.matches ? 0 : 280, easing: 'cubic-bezier(.4,0,.2,1)', fill: 'both' };
  const a = glass.animate(mini ? [open, { ...shut, opacity: 1, offset: 0.7 }, shut] : [shut, { ...open, opacity: 1, offset: 0.7 }, open], o);
  badge.animate(mini ? [{ opacity: 0, transform: 'scale(.6)' }, { opacity: 0, transform: 'scale(.7)', offset: 0.35 }, { opacity: 1, transform: 'none' }] : [{ opacity: 1 }, { opacity: 0, transform: 'scale(.7)', offset: 0.5 }, { opacity: 0, transform: 'scale(.7)' }], { ...o, fill: 'none' });
  a.finished.then(() => {
    if (mine !== turn) return;
    (mini ? glass : badge).hidden = true;
    a.cancel();
  }).catch(() => {});
}

function add(cls, text) {
  const p = document.createElement('p');
  p.className = `msg ${cls}`;
  p.textContent = text;
  log.append(p);
  log.hidden = false;
  while (log.children.length > 60) log.firstChild.remove();
  down();
  return p;
}
function status(text = '') { note = text; update(); }
/** Lo que SkyDesk dice, junto a la insignia. */
function bubble(text) {
  $('bubble').textContent = text;
  $('bubble').hidden = !text;
  $('bubble').scrollTop = 1e6;
}

const VERBS = { read: 'Leer el texto', wait_for: 'Esperar a', click: 'Clic', double_click: 'Doble clic', right_click: 'Clic derecho', hover: 'Señalar', drag: 'Arrastrar', type: 'Escribir', set_text: 'Rellenar', key: 'Teclas', scroll: 'Desplazar', wait: 'Esperar', open_app: 'Abrir', open_url: 'Abrir', focus_window: 'Ir a', remember: 'Recordar' };
function describe(a, name) {
  const what = a.text ?? a.keys ?? a.target ?? '';
  const where = name ? ` en «${name.slice(0, 80)}»` : '';
  if (a.do === 'wait_for' && a.gone) return `Esperar a que desaparezca «${what}»`;
  if (['type', 'set_text', 'remember', 'wait_for'].includes(a.do)) return `${VERBS[a.do]} «${what}»${where}`;
  if (what) return `${VERBS[a.do]} ${what}${where}`;
  return `${VERBS[a.do] || a.do}${where}`;
}
function step(a, name) {
  if (!steps) {
    const d = document.createElement('details');
    d.className = 'steps';
    d.append(document.createElement('summary'), document.createElement('ol'));
    log.append(d);
    log.hidden = false;
    steps = { d, ol: d.lastChild, n: 0 };
    answer = null;
  }
  const li = document.createElement('li');
  li.textContent = describe(a, name).slice(0, 200);
  steps.ol.append(li);
  steps.n++;
  steps.last = li;
  steps.d.firstChild.textContent = steps.n === 1 ? '1 acción' : `${steps.n} acciones`;
  status(li.textContent);
  $('tip').animate([{}, { transform: 'scale(.8)' }, {}], { duration: 220, easing: 'ease-out' });
  down();
}

// ---------- Confirmación ----------
function ask(m) {
  asking = m.id;
  $('confirm-why').textContent = `SkyDesk necesita tu permiso para ${m.why}`;
  $('confirm-what').textContent = describe(m.action, m.element) + (m.window ? `\nVentana: ${m.window}` : '');
  $('confirm').hidden = false;
  // Pausa breve: evita aceptar sin querer un aviso que aparece justo bajo el cursor.
  $('allow').disabled = true;
  setTimeout(() => { $('allow').disabled = false; }, 600);
  if (!live) voice.say(`Necesito tu permiso para ${m.why}.`);
  update();
}
$('allow').onclick = () => sky.invoke('confirm', asking, true);
$('deny').onclick = () => sky.invoke('confirm', asking, false);

// ---------- Eventos ----------
sky.on((m) => {
  switch (m.type) {
    case 'user': add('user', m.text); answer = null; bubble(''); if (!m.steer) { steps = null; spoken = ''; } break;
    case 'heard':
      if (!heard) { heard = add('user', ''); answer = steps = null; bubble(''); }
      heard.textContent += m.delta;
      down();
      break;
    case 'text':
      if (!answer) { if (!m.delta.trim()) break; answer = add('sky', ''); }
      answer.textContent += m.delta;
      bubble(answer.textContent);
      spoken += m.delta;
      down();
      break;
    case 'text-break': answer = heard = null; spoken = ''; break;
    case 'step': step(m.action, m.name); spoken = ''; break;
    case 'step-done': if (!m.ok && steps?.last) { steps.last.className = 'bad'; steps.last.textContent += `: ${m.error}`; } break;
    case 'state':
      state = m.state;
      card.dataset.state = state;
      delete card.dataset.held;
      if (state === 'acting' || state === 'waiting') acted = true;
      $('go').ariaLabel = $('go').title = state === 'idle' ? 'Enviar' : 'Detener (o pulsa Esc dos veces)';
      input.placeholder = state === 'idle' ? 'Controla tu PC' : 'Corrige o añade algo';
      if (state === 'thinking') status('Pensando…');
      else if (state === 'waiting') status('Te toca: sigo cuando lo hagas');
      else if (state === 'stopping') status('Deteniendo…');
      else if (state === 'idle' || state === 'listening') status();
      else update();
      break;
    case 'takeover': card.toggleAttribute('data-held', m.on); status(m.on ? 'Tienes el control' : 'Continúo'); break;
    case 'confirm': ask(m); break;
    case 'confirm-end': $('confirm').hidden = true; asking = null; update(); break;
    case 'done':
      if (m.stopped) add('note', 'Detenido.');
      else if (!m.live) { add('note', `${(m.ms / 1000).toFixed(1)} s`); voice.say(spoken); }
      answer = heard = null;
      break;
    case 'error': add('error', m.message); bubble(m.message); answer = null; break;
    case 'notice': add('note', m.text); bubble(m.text); break;
    case 'annotated': $('clear-notes').hidden = !m.on; update(); break;
    case 'live': live = m.on; if (m.on) bubble(''); voice.live(m.on); update(); break;
    case 'live-audio': voice.play(m.data, m.rate); break;
    case 'live-quiet': voice.hush(); answer = heard = null; break;
    case 'focus': if (card.dataset.mode === 'mini') { pinned = true; update(); } input.focus(); break;
    case 'hidden': voice.listen(false); break;
    case 'settings': settings = m.settings; voice.configure(settings); break;
    case 'talk': if (live) break; if (m.on) voice.hold(); else voice.release(); break;
  }
});

// ---------- Entrada ----------
function submit() {
  const t = input.value.trim();
  if (!t) return;
  input.value = '';
  grow();
  voice.quiet();
  sky.invoke('submit', t);
}
function grow() { input.style.height = 'auto'; input.style.height = `${input.scrollHeight}px`; }
const touch = () => sky.invoke('typing', !!input.value.trim());
input.oninput = () => { grow(); touch(); };
input.onpointerdown = touch;
/** Teclee donde teclee dentro de SkyDesk, el texto va al campo. */
function write() {
  if (asking) return;
  if (card.dataset.mode === 'mini') { pinned = true; update(); }
  input.focus();
}
addEventListener('keydown', (e) => {
  if (document.activeElement !== input && e.key.length === 1 && e.key !== ' ' && !e.ctrlKey && !e.metaKey && !e.altKey) write();
});
// Al volver de Ajustes o de otra ventana, el campo queda listo; pulsar un botón no se lleva el foco.
addEventListener('focus', () => { if (card.dataset.mode === 'full' && !asking) input.focus(); });
for (const b of document.querySelectorAll('#bar .icon')) b.onmousedown = (e) => e.preventDefault();
$('bar').onclick = (e) => { if (!e.target.closest('button')) input.focus(); };
input.onkeydown = (e) => {
  if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); submit(); }
  if (e.key === 'Escape' && !busy()) sky.invoke('hide');
};
$('bar').onsubmit = (e) => {
  e.preventDefault();
  // Con texto escrito, el botón y Entrar lo envían aunque esté trabajando; sin texto, lo detiene.
  if (state !== 'idle' && !input.value.trim()) sky.invoke('stop'); else submit();
};
$('gear').onclick = () => sky.invoke('openSettings');
$('clear-notes').onclick = () => sky.invoke('clearAnnotations');
$('fold').onclick = () => { pinned = false; sky.invoke('typing', false, true); update(); };
$('new').onclick = async () => {
  if (!(await sky.invoke('newChat'))) return;
  log.replaceChildren();
  log.hidden = true;
  answer = steps = null;
  bubble('');
  status();
  input.focus();
};
$('halt').onclick = () => {
  voice.quiet();
  if (state !== 'idle') sky.invoke('stop'); else { hands = false; voice.listen(false); update(); }
};

let dragged = false;
function draggable(el) {
  el.onpointerdown = (e) => {
    el.setPointerCapture(e.pointerId);
    dragged = false;
    let far = 0;
    let [x, y] = [e.screenX, e.screenY];
    el.onpointermove = (m) => {
      const [dx, dy] = [m.screenX - x, m.screenY - y];
      far += Math.abs(dx) + Math.abs(dy);
      if (far < 5) return;
      dragged = true;
      sky.invoke('move', dx, dy);
      [x, y] = [m.screenX, m.screenY];
    };
    el.onpointerup = el.onpointercancel = () => { el.onpointermove = null; };
  };
}
draggable($('grip'));
draggable($('orb'));
$('orb').onclick = () => {
  if (dragged) { dragged = false; return; }
  touch();
  write();
};

// ---------- Voz ----------
/** Tras hablar sin que saliera ninguna orden, la insignia vuelve a ser panel. */
const settle = () => setTimeout(() => { if (!busy() && !note) { hands = false; update(); } }, 500);
const voice = new Voice({
  settings,
  onText: (t) => {
    voice.quiet();
    if (state !== 'idle' && isStop(t)) sky.invoke('stop'); else sky.invoke('submit', t);
  },
  onStatus: (t) => { const keep = hands; note = t || (state === 'idle' ? '' : 'Pensando…'); if (keep && !t) { settle(); $('status-text').textContent = note; $('pill-text').textContent = note || 'Escuchando'; } else update(); },
  onError: (t) => { add('error', t); bubble(t); },
  onNotice: (t) => { add('note', t); bubble(t); },
  onLevel: (v) => { card.style.setProperty('--level', v.toFixed(2)); },
  onListening: (on) => {
    hearing = on;
    if (on) hands = true;
    $('mic').ariaPressed = String(on);
    $('mic').ariaLabel = $('mic').title = on ? 'Dejar de escuchar' : 'Escuchar';
    if (on) { bubble(''); update(); } else settle();
  },
  onFrame: (pcm) => sky.invoke('liveAudio', pcm),
});
$('mic').onclick = () => {
  if (live) sky.invoke('stop');
  else if (settings.voiceMode === 'live') { hands = true; sky.invoke('live', true); } else voice.listen(!voice.listening);
};
input.focus();
