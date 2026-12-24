import { Voice, answerTo, isStop } from './voice.js';
import { brief, EXAMPLES, suggest } from './suggest.js';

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
let pinned = false; // el usuario ha desplegado la caja a propósito mientras trabaja
let asking = null;
let drawn = false; // hay dibujos sobre la pantalla
let asked = ''; // lo último que se ha pedido
const past = []; // lo pedido desde que se abrió, lo más reciente primero; no se guarda en el disco
let apps = []; // nombres del menú Inicio, para completar «abre…»

// ---------- Caja u orbe ----------
new ResizeObserver(() => sky.invoke('resize', card.offsetHeight, card.offsetWidth)).observe(card);
const down = () => { log.scrollTop = log.scrollHeight; };
const calm = matchMedia('(prefers-reduced-motion: reduce)');

const busy = () => live || hearing || state !== 'idle';
/** Conversación continua con Gemini, o frase a frase con la IA elegida. */
const direct = () => settings.voiceMode === 'live' || (settings.voiceMode === 'auto' && settings.provider === 'gemini' && settings.hasKey.gemini);
function update() {
  const idle = !busy() && !note;
  if (idle) hands = acted = pinned = false;
  const alone = !live && !hearing && !hands && !acted; // aún no hace nada más que pensar la respuesta
  const full = !!asking || pinned || !!input.value.trim() || (document.hasFocus() && alone);
  $('pill').hidden = idle;
  pill(note || (state === 'idle' || state === 'listening' ? 'Escuchando' : 'Trabajando'));
  const echo = state === 'thinking' && !steps && !pinned && !!asked;
  card.toggleAttribute('data-echo', echo);
  input.placeholder = state === 'idle' ? hello() : echo ? brief(asked) : 'Corrige o añade algo';
  card.toggleAttribute('data-rest', idle && $('bubble').hidden);
  card.toggleAttribute('data-asking', !!asking);
  const mode = full ? 'full' : 'mini';
  if (card.dataset.mode !== mode) {
    card.dataset.mode = mode;
    morph(!full);
    if (full && !asking && document.hasFocus()) input.focus(); // al volver a salir, lista para la siguiente petición
  }
}

/** Los pasos van más deprisa de lo que se lee: cada uno se queda un momento y, si se acumulan, se salta al último. */
const HOLD = 420;
let shown = 0;
let later;
function pill(text) {
  const p = $('pill-text');
  clearTimeout(later);
  if (p.textContent === text) { p.classList.toggle('wait', state === 'thinking'); return; }
  const left = shown + HOLD - performance.now();
  if (left > 0 && !$('pill').hidden && 'step' in p.dataset) { later = setTimeout(() => pill(text), left); return; }
  shown = performance.now();
  p.textContent = text;
  p.classList.toggle('wait', state === 'thinking');
  p.toggleAttribute('data-step', state === 'acting');
  if (!calm.matches && !$('pill').hidden) p.animate([{ opacity: 0, transform: 'translateY(4px)' }, {}], { duration: 130, easing: 'ease-out' });
}

// Hasta la primera petición, la caja propone qué se le puede decir.
let tried = !!localStorage.getItem('tried');
let example = 0;
const hello = () => (tried ? '¿Qué hacemos?' : `Prueba: «${EXAMPLES[example]}»`);
if (!tried) setInterval(() => { if (tried || state !== 'idle' || input.value) return; example = (example + 1) % EXAMPLES.length; input.placeholder = hello(); }, 4000);

let turn = 0;
/** La caja se recoge en el orbe, y vuelve a salir de él. */
function morph(mini) {
  const mine = ++turn;
  const [from, to] = mini ? [glass, badge] : [badge, glass];
  for (const e of [glass, badge]) { e.getAnimations().forEach((a) => a.cancel()); e.hidden = false; }
  if (!mini) down();
  const o = { duration: calm.matches ? 0 : 170, easing: 'cubic-bezier(.3,0,.1,1)', fill: 'both' };
  const small = { opacity: 0, transform: 'scale(.4)' };
  const whole = { opacity: 1, transform: 'none' };
  to.animate([small, whole], o);
  const a = from.animate([whole, small], o);
  a.finished.then(() => {
    if (mine !== turn) return;
    from.hidden = true;
    for (const e of [glass, badge]) e.getAnimations().forEach((x) => x.cancel());
  }).catch(() => {});
}
addEventListener('blur', () => { if (!input.value.trim()) pinned = false; update(); });

function add(cls, text) {
  const p = document.createElement('p');
  p.className = `msg ${cls}`;
  p.textContent = text;
  if (/^(sky|error|note)$/.test(cls)) { log.querySelectorAll('.now').forEach((n) => n.classList.remove('now')); p.classList.add('now'); }
  log.append(p);
  log.hidden = !log.classList.contains('all') && !log.querySelector('.now');
  while (log.children.length > 60) log.firstChild.remove();
  down();
  return p;
}
function status(text = '') { note = text; update(); }

let fade;
/** Un error lleva siempre su salida: arreglarlo en Ajustes o volver a intentarlo. */
function remedy(text) {
  const setup = /Ajustes|sesi[oó]n|clave|proveedor|instal|No encuentro (Codex|Claude|OpenCode)|direcci[oó]n del servidor|https/i.test(text);
  const ask = asked;
  if (!setup && !ask) return null;
  const b = document.createElement('button');
  b.type = 'button';
  b.className = 'btn fix';
  b.textContent = setup ? 'Abrir Ajustes' : 'Reintentar';
  b.onclick = () => { for (const x of document.querySelectorAll('.fix')) x.remove(); if (setup) sky.invoke('openSettings'); else { bubble(''); sky.invoke('submit', ask); } };
  return b;
}
/** El orbe dice «hecho» sin palabras. */
function tick() {
  card.toggleAttribute('data-done', true);
  clearTimeout(tick.t);
  tick.t = setTimeout(() => card.removeAttribute('data-done'), 1300);
}

/** Lo que SkyDesk dice, bajo el orbe. Al terminar se queda lo justo para leerlo; con el ratón encima, no se va. */
function bubble(text, bad = false, extra = null) {
  clearTimeout(fade);
  const b = $('bubble');
  b.textContent = text;
  b.hidden = !text;
  b.classList.toggle('error', bad);
  b.classList.toggle('wide', text.length > 46); // mientras se escribe no cambia de ancho a cada palabra
  if (extra) b.append(extra);
  b.scrollTop = 1e6;
  if (text) linger();
}
function linger() {
  clearTimeout(fade);
  const b = $('bubble');
  fade = setTimeout(() => {
    if (state !== 'idle' || b.matches(':hover')) { linger(); return; }
    b.hidden = true;
    update();
  }, Math.min(14000, 3200 + b.textContent.length * 55));
}

const VERBS = { read: 'Leer el texto', wait_for: 'Esperar a', click: 'Pulsar', double_click: 'Doble clic en', right_click: 'Clic derecho en', hover: 'Señalar', drag: 'Arrastrar', type: 'Escribir', set_text: 'Rellenar', key: 'Teclas', scroll: 'Desplazar', wait: 'Esperar', open_app: 'Abrir', open_url: 'Abrir', focus_window: 'Ir a', remember: 'Recordar' };
const KEYS = { volumeup: 'Subir el volumen', volumedown: 'Bajar el volumen', volumemute: 'Silenciar', playpause: 'Pausar o reanudar', nexttrack: 'Siguiente canción', prevtrack: 'Canción anterior' };
const CAPS = { ctrl: 'Ctrl', control: 'Ctrl', shift: 'Mayús', alt: 'Alt', win: 'Windows', enter: 'Intro', delete: 'Supr', escape: 'Esc', space: 'Espacio', left: 'Izquierda', right: 'Derecha', up: 'Arriba', down: 'Abajo', printscreen: 'Impr Pant' };
const WAYS = { up: 'hacia arriba', down: 'hacia abajo', left: 'a la izquierda', right: 'a la derecha' };
function describe(a, name) {
  if (a.do === 'key') return KEYS[a.keys] || `Pulsar ${String(a.keys || '').split('+').map((k) => CAPS[k.trim().toLowerCase()] || k.trim().replace(/^./, (c) => c.toUpperCase())).join('+')}`;
  if (a.do === 'scroll') return `Desplazar ${WAYS[a.direction] || WAYS.down}`;
  const id = a.text ?? a.keys ?? a.target?.split('|')[0] ?? '';
  const what = name && a.text == null && a.keys == null ? '' : id; // «e12» no le dice nada a nadie si se sabe cómo se llama
  const where = name ? `${/^(Pulsar|Señalar)$|en$/.test(VERBS[a.do]) ? '' : ' en'} «${name.slice(0, 80)}»` : '';
  if (a.target && ['type', 'set_text'].includes(a.do) && !name) return `${VERBS[a.do]} «${a.text}» en «${a.target.split('|')[0]}»`;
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
    log.hidden = !log.classList.contains('all');
    steps = { d, ol: d.lastChild, n: 0 };
    answer = null;
  }
  const text = describe(a, name).slice(0, 200);
  // Cinco toques de volumen son una línea, no cinco.
  const li = steps.last?.textContent === text ? steps.last : document.createElement('li');
  li.textContent = text;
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
  $('confirm-why').textContent = `¿Me das permiso para ${m.why}?`;
  $('confirm-what').textContent = describe(m.action, m.element) + (m.window ? `\nVentana: ${m.window}` : '');
  $('confirm').hidden = false;
  // Pausa breve: evita aceptar sin querer un aviso que aparece justo bajo el cursor.
  $('allow').disabled = true;
  setTimeout(() => { $('allow').disabled = false; }, 600);
  $('confirm-voice').hidden = !hearing || live;
  if (!live) voice.say(`Necesito tu permiso para ${m.why}.`);
  update();
}
$('allow').onclick = () => sky.invoke('confirm', asking, true);
$('deny').onclick = () => sky.invoke('confirm', asking, false);
addEventListener('keydown', (e) => { if (asking && e.key === 'Escape') $('deny').click(); });

// ---------- Eventos ----------
sky.on((m) => {
  switch (m.type) {
    case 'user':
      add('user', m.text);
      asked = m.text;
      remember(m.text);
      log.querySelectorAll('.now').forEach((n) => n.classList.remove('now'));
      log.hidden = !log.classList.contains('all');
      answer = null;
      bubble('');
      if (!m.steer) { steps = null; spoken = ''; }
      break;
    case 'heard':
      if (!heard) { heard = add('user', ''); answer = steps = null; bubble(''); }
      heard.textContent += m.delta;
      down();
      break;
    case 'text':
      if (!answer) { if (!m.delta.trim()) break; answer = add('sky', ''); }
      answer.textContent += m.delta;
      bubble(answer.textContent);
      if (!m.quiet) spoken += m.delta;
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
      if (state !== 'idle') card.removeAttribute('data-done');
      if (state === 'thinking') status(steps || !asked ? 'Pensando' : asked);
      else if (state === 'waiting') status('Te toca a ti');
      else if (state === 'stopping') status('Deteniendo');
      else if (state === 'idle' || state === 'listening') status();
      else update();
      break;
    case 'takeover': card.toggleAttribute('data-held', m.on); status(m.on ? 'Tienes el control' : 'Sigo'); break;
    case 'confirm': ask(m); break;
    case 'confirm-end': $('confirm').hidden = true; asking = null; update(); break;
    case 'done':
      if (m.stopped) add('note', 'Detenido.'); else if (acted) tick();
      else if (!m.live) { const t = add('time', `${(m.ms / 1000).toFixed(1)} s`); t.classList.add('note'); voice.say(spoken); }
      if (!$('bubble').hidden) linger();
      answer = heard = null;
      break;
    case 'error':
      { const p = add('error', m.message); const b = remedy(m.message); if (b) p.append(b); }
      bubble(m.message, true, remedy(m.message));
      answer = null;
      if (m.unheard) voice.listen(true); // la conversación directa no ha podido empezar: se escucha frase a frase
      break;
    case 'notice': add('note', m.text); bubble(m.text); break;
    case 'annotated': drawn = m.on; break;
    case 'menu': menu(m.pick); break;
    case 'live': live = m.on; if (m.on) { bubble(''); asked = ''; } voice.live(m.on); update(); break;
    case 'live-audio': voice.play(m.data, m.rate); break;
    case 'live-quiet': voice.hush(); answer = heard = null; break;
    case 'focus': write(); if (m.fresh && settings.listenOnOpen && !busy()) talk(); break;
    case 'hidden': voice.listen(false); break;
    case 'settings': settings = m.settings; voice.configure(settings); break;
    case 'talk': if (live) break; if (m.on && direct()) talk(); else if (m.on) voice.hold(); else voice.release(); break;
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
/** Para la flecha arriba y para completar. Lo pegado y lo larguísimo no se propone. */
function remember(t) {
  if (!tried) { tried = true; localStorage.setItem('tried', '1'); }
  const i = past.indexOf(t);
  if (i >= 0) past.splice(i, 1);
  past.unshift(t);
  past.length = Math.min(past.length, 50);
  at = -1;
}
let at = -1; // por dónde va la flecha arriba
function recall(step) {
  const to = at + step;
  if (to < -1 || to >= past.length) return;
  at = to;
  input.value = at < 0 ? '' : past[at];
  grow();
  touch();
  update();
  input.setSelectionRange(input.value.length, input.value.length);
}
const ghost = { rest: '' };
function hint() {
  const t = input.value;
  const end = input.selectionStart === t.length && input.selectionEnd === t.length;
  const one = input.scrollHeight < 40;
  ghost.rest = end && one && at < 0 ? suggest(t, { past, routines: settings.routines, apps }) : '';
  $('ghost').firstChild.textContent = ghost.rest ? t : '';
  $('ghost').lastChild.textContent = ghost.rest;
}
function grow() { hint(); size(); }
function size() { input.style.height = 'auto'; input.style.height = `${input.scrollHeight}px`; }
const touch = () => sky.invoke('typing', !!input.value.trim());
input.oninput = () => { at = -1; grow(); touch(); update(); };
input.onselect = input.onkeyup = input.onclick = hint;
input.onpointerdown = touch;
/** Teclee donde teclee dentro de SkyDesk, el texto va al campo. */
function write() {
  if (asking) return;
  if (busy()) pinned = true;
  update();
  input.focus();
}
addEventListener('keydown', (e) => {
  if (document.activeElement !== input && e.key.length === 1 && e.key !== ' ' && !e.ctrlKey && !e.metaKey && !e.altKey) write();
});
// Al volver de Ajustes o de otra ventana, el campo queda listo; pulsar un botón no se lleva el foco.
addEventListener('focus', () => { update(); if (card.dataset.mode === 'full' && !asking) input.focus(); });
for (const b of document.querySelectorAll('#bar .icon')) b.onmousedown = (e) => e.preventDefault();
$('bar').onclick = (e) => { if (!e.target.closest('button')) input.focus(); };
input.onkeydown = (e) => {
  if (ghost.rest && !e.shiftKey && !e.ctrlKey && !e.altKey && (e.key === 'Tab' || e.key === 'ArrowRight' || e.key === 'End')) {
    e.preventDefault();
    input.value += ghost.rest;
    grow(); touch(); update();
    return;
  }
  if ((e.key === 'ArrowUp' || e.key === 'ArrowDown') && !e.shiftKey && !e.isComposing && (at >= 0 || !input.value)) { e.preventDefault(); recall(e.key === 'ArrowUp' ? 1 : -1); return; }
  if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); submit(); }
  if (e.key === 'Escape') { if (!busy()) sky.invoke('hide'); else if (pinned) { pinned = false; sky.invoke('typing', false, true); update(); } }
};
$('bar').onsubmit = (e) => {
  e.preventDefault();
  // Con texto escrito, el botón y Entrar lo envían aunque esté trabajando; sin texto, lo detiene.
  if (state !== 'idle' && !input.value.trim()) sky.invoke('stop'); else submit();
};
$('close').onclick = () => { if (busy()) { pinned = false; input.value = ''; grow(); sky.invoke('typing', false, true); update(); } else sky.invoke('hide'); };
$('more').onclick = () => sky.invoke('menu', { all: log.classList.contains('all'), drawn });
card.oncontextmenu = (e) => { e.preventDefault(); $('more').onclick(); };
async function menu(pick) {
  if (pick === 'log') {
    log.classList.toggle('all');
    log.hidden = !log.childElementCount || (!log.classList.contains('all') && !log.querySelector('.now'));
    write();
    down();
  }
  if (pick === 'new') clearChat();
}
async function clearChat() {
  if (!(await sky.invoke('newChat'))) return;
  log.replaceChildren();
  log.hidden = true;
  answer = steps = null;
  bubble('');
  status();
  write();
}
$('halt').onclick = () => {
  voice.quiet();
  if (state !== 'idle') sky.invoke('stop'); else { hands = false; voice.listen(false); update(); }
};

let dragged = false;
function draggable(el) {
  el.onpointerdown = (e) => {
    if (e.button || (el !== e.target && e.target.closest('textarea, #bar button'))) return;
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
    el.onpointerup = el.onpointercancel = () => { el.onpointermove = null; if (dragged) sky.invoke('moved'); };
  };
}
draggable($('bar'));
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
    const yes = asking ? answerTo(t) : null;
    if (yes !== null) { $(yes ? 'allow' : 'deny').click(); return; }
    if (state !== 'idle' && isStop(t)) sky.invoke('stop'); else sky.invoke('submit', t);
  },
  onStatus: (t) => { const keep = hands; note = t || (state === 'idle' || state === 'listening' ? '' : 'Pensando'); if (keep && !t) { settle(); pill(note || 'Escuchando'); } else update(); },
  onError: (t) => { add('error', t); bubble(t, true); update(); },
  onNotice: (t) => { add('note', t); bubble(t); update(); },
  onLevel: (v) => { card.style.setProperty('--level', v.toFixed(2)); },
  onListening: (on) => {
    hearing = on;
    if (on) hands = true;
    $('mic').ariaPressed = String(on);
    $('mic').ariaLabel = $('mic').title = on ? 'Dejar de escuchar' : 'Hablar';
    if (on) { bubble(''); update(); } else settle();
  },
  onFrame: (pcm) => sky.invoke('liveAudio', pcm),
});
function talk() {
  if (live || hearing) return;
  if (direct()) { hands = true; sky.invoke('live', true); } else voice.listen(true);
}
$('mic').onclick = () => { if (live) sky.invoke('stop'); else if (voice.listening) voice.listen(false); else talk(); };
input.focus();
update();
const names = async () => { apps = await sky.invoke('apps').catch(() => []); };
setTimeout(names, 6000);
