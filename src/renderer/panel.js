import { Voice, isStop } from './voice.js';

const $ = (id) => document.getElementById(id);
const card = $('card');
const log = $('log');
const input = $('input');
let settings = await sky.invoke('settings');
let answer = null; // párrafo que se está escribiendo
let steps = null;
let spoken = '';
let state = 'idle';

// ---------- Tamaño ----------
new ResizeObserver(() => sky.invoke('resize', card.offsetHeight + 12)).observe(card);
const down = () => { log.scrollTop = log.scrollHeight; };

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
function status(text = '') {
  $('status-text').textContent = text;
  $('status').hidden = !text && $('clear-notes').hidden;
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
  down();
}

// ---------- Confirmación ----------
let asking = null;
function ask(m) {
  asking = m.id;
  $('confirm-why').textContent = `SkyDesk necesita tu permiso para ${m.why}`;
  $('confirm-what').textContent = describe(m.action, m.element) + (m.window ? `\nVentana: ${m.window}` : '');
  $('confirm').hidden = false;
  // Pausa breve: evita aceptar sin querer un aviso que aparece justo bajo el cursor.
  $('allow').disabled = true;
  setTimeout(() => { $('allow').disabled = false; }, 600);
  voice.say(`Necesito tu permiso para ${m.why}.`);
}
$('allow').onclick = () => sky.invoke('confirm', asking, true);
$('deny').onclick = () => sky.invoke('confirm', asking, false);

// ---------- Eventos ----------
sky.on((m) => {
  switch (m.type) {
    case 'user': add('user', m.text); answer = null; if (!m.steer) { steps = null; spoken = ''; } break;
    case 'text':
      if (!answer) { if (!m.delta.trim()) break; answer = add('sky', ''); }
      answer.textContent += m.delta;
      spoken += m.delta;
      down();
      break;
    case 'text-break': answer = null; spoken = ''; break;
    case 'step': step(m.action, m.name); spoken = ''; break;
    case 'step-done': if (!m.ok && steps?.last) { steps.last.className = 'bad'; steps.last.textContent += `: ${m.error}`; } break;
    case 'state':
      state = m.state;
      card.dataset.state = state;
      $('go').ariaLabel = $('go').title = state === 'idle' ? 'Enviar' : 'Detener (o pulsa Esc dos veces)';
      input.placeholder = state === 'idle' ? 'Pídeme algo en tu PC' : 'Corrige o añade algo mientras trabajo';
      if (state === 'thinking') status('Pensando…');
      if (state === 'waiting') status('Haz ese paso. Sigo cuando cambie la pantalla.');
      if (state === 'stopping') status('Deteniendo…');
      if (state === 'idle') status();
      break;
    case 'takeover': status(m.on ? 'Tienes el control. Sigo cuando pares.' : 'Continúo'); break;
    case 'confirm': ask(m); break;
    case 'confirm-end': $('confirm').hidden = true; asking = null; break;
    case 'done':
      if (m.stopped) add('note', 'Detenido.');
      else { add('note', `${(m.ms / 1000).toFixed(1)} s`); voice.say(spoken); }
      answer = null;
      break;
    case 'error': add('error', m.message); answer = null; break;
    case 'notice': add('note', m.text); break;
    case 'annotated': $('clear-notes').hidden = !m.on; status($('status-text').textContent); break;
    case 'focus': input.focus(); break;
    case 'hidden': voice.listen(false); break;
    case 'settings': settings = m.settings; voice.configure(settings); break;
    case 'talk': if (m.on) voice.hold(); else voice.release(); break;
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
input.oninput = () => { grow(); sky.invoke('typing'); };
input.onkeydown = (e) => {
  if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); submit(); }
  if (e.key === 'Escape' && state === 'idle') sky.invoke('hide');
};
$('bar').onsubmit = (e) => {
  e.preventDefault();
  if (state !== 'idle') sky.invoke('stop'); else submit();
};
$('gear').onclick = () => sky.invoke('openSettings');
$('clear-notes').onclick = () => sky.invoke('clearAnnotations');
$('new').onclick = async () => {
  if (!(await sky.invoke('newChat'))) return;
  log.replaceChildren();
  log.hidden = true;
  answer = steps = null;
  status();
  input.focus();
};
$('grip').onpointerdown = (e) => {
  e.target.setPointerCapture(e.pointerId);
  let [x, y] = [e.screenX, e.screenY];
  e.target.onpointermove = (m) => { sky.invoke('move', m.screenX - x, m.screenY - y); [x, y] = [m.screenX, m.screenY]; };
  e.target.onpointerup = () => { e.target.onpointermove = null; };
};

// ---------- Voz ----------
const voice = new Voice({
  settings,
  onText: (t) => {
    voice.quiet();
    if (state !== 'idle' && isStop(t)) sky.invoke('stop'); else sky.invoke('submit', t);
  },
  onStatus: (t) => status(t || (state === 'idle' ? '' : 'Pensando…')),
  onError: (t) => { add('error', t); },
  onLevel: (v) => { $('level').style.transform = `scaleX(${v})`; },
  onListening: (on) => { $('mic').ariaPressed = String(on); $('mic').ariaLabel = $('mic').title = on ? 'Dejar de escuchar' : 'Escuchar'; },
});
$('mic').onclick = () => voice.listen(!voice.listening);
