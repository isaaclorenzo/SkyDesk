const $ = (s, r = document) => r.querySelector(s);
const el = (tag, props = {}, ...kids) => { const n = Object.assign(document.createElement(tag), props); n.append(...kids); return n; };
let s = await sky.invoke('settings');
const info = {};
const busy = new Set();

const PROVIDERS = [
  { id: 'codex', name: 'ChatGPT', about: 'Con tu plan de ChatGPT, a través de Codex, el programa oficial de OpenAI.' },
  { id: 'claude', name: 'Claude', about: 'Con tu plan de Claude, a través de tu Claude Code. Solo para uso personal: no repartas SkyDesk con esta opción.' },
  { id: 'gemini', name: 'Gemini', key: true, about: 'Con una clave gratuita de Google AI Studio. Es la opción más rápida. En el nivel gratuito, Google puede revisar lo que envías.', link: ['Crear clave', 'https://aistudio.google.com/apikey'] },
  { id: 'opencode', name: 'OpenCode', about: 'Con los modelos que tengas en OpenCode. Algunos gratuitos guardan lo que envías.' },
  { id: 'openai', name: 'Otro servidor', key: true, url: true, about: 'Compatible con OpenAI: Ollama o LM Studio en este PC, u OpenRouter.' },
];

const QUICKEST = { codex: 'gpt-6.1-terra', claude: 'claude-haiku-5-5', gemini: 'gemini-3.8-live' };

let hush;
const say = (t) => {
  $('#msg').textContent = t || '';
  clearTimeout(hush);
  hush = setTimeout(() => { $('#msg').textContent = ''; }, 2500 + String(t || '').length * 60);
};
async function save(patch, quiet) {
  const r = await sky.invoke('update', patch);
  s = r.settings;
  if (r.warn || !quiet) say(r.warn || 'Guardado');
}
const saveProvider = (id, c, quiet) => save({ providers: { [id]: c } }, quiet);

function body(p) {
  const c = s.providers[p.id];
  const i = info[p.id];
  const b = el('div', { className: 'body' }, el('p', { textContent: p.about }));
  if (p.link) b.lastChild.append(' ', Object.assign(el('a', { href: '#', textContent: p.link[0] }), { onclick: (e) => { e.preventDefault(); sky.invoke('link', p.link[1]); } }));
  if (p.url) {
    const u = el('input', { value: c.baseUrl, spellcheck: false });
    u.onchange = async () => { await saveProvider(p.id, { baseUrl: u.value.trim() }); check(p.id); };
    b.append(el('label', { className: 'field' }, el('span', { textContent: 'Dirección' }), u));
  }
  if (p.key) {
    const k = el('input', { type: 'password', placeholder: s.hasKey[p.id] ? 'Guardada y cifrada' : p.url ? 'Solo si el servidor la pide' : 'Pega tu clave', autocomplete: 'off' });
    k.onchange = async () => { try { s = await sky.invoke('key', p.id, k.value); say('Clave guardada, cifrada con tu usuario de Windows'); check(p.id); } catch (e) { say(e.message); } };
    const row = el('div', { className: 'keyrow' }, k);
    if (s.hasKey[p.id]) row.append(el('button', { className: 'btn', textContent: 'Borrar', onclick: async () => { s = await sky.invoke('key', p.id, ''); delete info[p.id]; draw(); check(p.id); } }));
    b.append(el('label', { className: 'field' }, el('span', { textContent: 'Clave' }), row));
  }
  const models = i?.models || [];
  const sel = el('select', { disabled: !models.length });
  if (!models.some((m) => m.id === c.model)) sel.append(el('option', { value: c.model, textContent: c.model || 'Elige un modelo' }));
  for (const m of models) sel.append(el('option', { value: m.id, textContent: `${m.name}${m.free ? ' · gratis' : ''}${m.vision ? '' : ' · sin imágenes'}` }));
  sel.value = c.model;
  const choose = async (id) => {
    const m = models.find((x) => x.id === id);
    const keep = m?.efforts?.includes(c.effort);
    await saveProvider(p.id, { model: id, vision: m?.vision, effort: keep ? c.effort : m?.efforts?.includes('low') && p.id !== 'opencode' ? 'low' : '' });
    draw();
  };
  sel.onchange = () => choose(sel.value);
  b.append(el('label', { className: 'field' }, el('span', { textContent: 'Modelo' }), sel));
  const m = models.find((x) => x.id === c.model);
  const quick = models.find((x) => x.id === QUICKEST[p.id]);
  if (quick && quick !== m) b.append(el('p', { className: 'quick' }, 'Este modelo es más lento. ', el('button', { className: 'btn', textContent: `Usar ${quick.name.replace(/ \(.*/, '')}`, onclick: () => choose(quick.id) })));
  if (m?.efforts?.length && s.tempo !== 'fast') {
    const e = el('select', {}, el('option', { value: '', textContent: 'Predeterminado' }), ...m.efforts.map((x) => el('option', { value: x, textContent: { none: 'Ninguno', minimal: 'Mínimo', low: 'Bajo (más rápido)', medium: 'Medio', high: 'Alto', xhigh: 'Muy alto', max: 'Máximo', ultra: 'Ultra' }[x] || x })));
    e.value = c.effort || '';
    e.onchange = () => saveProvider(p.id, { effort: e.value });
    b.append(el('label', { className: 'field' }, el('span', { textContent: 'Razonamiento' }), e));
  }
  if (m?.fast) {
    const f = el('input', { type: 'checkbox', checked: !!c.fast });
    f.onchange = () => saveProvider(p.id, { fast: f.checked });
    b.append(el('label', { className: 'check' }, f, el('span', {}, 'Modo rápido', el('small', { textContent: 'Gasta más cuota del plan.' }))));
  }
  return b;
}

function draw() {
  $('#providers').replaceChildren(...PROVIDERS.map((p) => {
    const on = s.provider === p.id;
    const i = info[p.id];
    const r = el('input', { type: 'radio', name: 'provider', checked: on });
    r.onchange = async () => { await save({ provider: p.id }); draw(); check(p.id); };
    const st = el('span', { className: `state ${i ? (i.ok ? 'ok' : 'bad') : ''}`, textContent: i ? (i.ok ? i.detail : i.login ? 'Falta iniciar sesión' : i.install ? 'No encontrado' : p.key && !p.url && !s.hasKey[p.id] ? 'Falta la clave' : 'No disponible') : busy.has(p.id) ? 'Buscando…' : '' });
    const d = el('div', { className: 'prov' }, el('label', {}, r, el('span', { className: 'name', textContent: p.name }), st));
    if (on) {
      const b = body(p);
      const fix = el('div', { className: 'fix' });
      if (i?.login) fix.append(el('button', { className: 'btn main', textContent: 'Iniciar sesión', onclick: (e) => outside(p.id, 'login', e.target) }));
      if (i?.install) fix.append(el('button', { className: 'btn main', textContent: 'Instalar Claude Code', onclick: (e) => outside(p.id, 'install', e.target) }));
      if (i?.browse) fix.append(el('button', { className: 'btn', textContent: 'Elegir el archivo…', onclick: (e) => outside(p.id, 'browse', e.target) }));
      if (i && !i.ok && !p.key) fix.append(el('button', { className: 'btn', textContent: 'Buscar otra vez', onclick: () => check(p.id) }));
      if (fix.childElementCount) b.prepend(fix);
      if (i && !i.ok) b.prepend(el('p', { textContent: i.detail, className: 'why' }));
      if (i?.bin) b.append(el('p', { className: 'path', textContent: i.bin }));
      d.append(b);
    }
    return d;
  }));
}

/** Pasos fuera de SkyDesk: el programa oficial abre su ventana, y al cerrarse se vuelve a mirar cómo ha quedado. */
async function outside(id, what, b) {
  b.disabled = true;
  if (what !== 'browse') b.textContent = 'Termina en la ventana que se ha abierto…';
  try {
    const r = await sky.invoke(what, id);
    if (!r) { draw(); return; }
    s = await sky.invoke('settings');
    await check(id, r);
    say(r.ok ? 'Todo listo' : r.detail);
  } catch (e) { draw(); say(e.message); }
}

async function check(id, known) {
  if (!known) { delete info[id]; busy.add(id); draw(); }
  const r = known || await sky.invoke('status', id);
  busy.delete(id);
  info[id] = r;
  const c = s.providers[id];
  const m = r.models?.find((x) => x.id === c.model);
  if (m && m.vision !== c.vision) await saveProvider(id, { vision: m.vision }, true);
  if (r.models?.length && !m) { const f = r.models[0]; await saveProvider(id, { model: f.id, vision: f.vision }, true); }
  draw();
}

// La versión de Microsoft Store no puede escribir en el inicio de Windows: se activa en Configuración.
if (s.store) $('[data-key=autostart]').closest('label').remove();
for (const n of document.querySelectorAll('[data-key]')) {
  const k = n.dataset.key;
  if (n.type === 'checkbox') n.checked = s[k]; else n.value = 'list' in n.dataset ? s[k].join('\n') : s[k];
  n.onchange = async () => {
    await save({ [k]: n.type === 'checkbox' ? n.checked : 'list' in n.dataset ? n.value.split('\n') : n.value });
    if (k === 'tempo') draw();
    if (k === 'voiceMode' && n.value === 'live' && !s.hasKey.gemini) say('Falta la clave: elige Gemini arriba, pégala y vuelve a elegir tu IA si usas otra.');
  };
}

const sc = $('#shortcut');
sc.value = s.shortcut.replace('Control', 'Ctrl');
sc.onfocus = () => say('Pulsa la combinación nueva');
sc.onkeydown = async (e) => {
  if (e.key === 'Tab') return;
  e.preventDefault();
  if (['Control', 'Alt', 'Shift', 'Meta'].includes(e.key)) return;
  const key = e.code === 'Space' ? 'Space' : /^F\d+$/.test(e.key) ? e.key : /^(Key|Digit)/.test(e.code) ? e.code.slice(-1) : null;
  const mods = [e.ctrlKey && 'Control', e.altKey && 'Alt', e.shiftKey && 'Shift'].filter(Boolean);
  if (!key || (!mods.length && !/^F\d/.test(key))) { say('Usa Ctrl, Alt o Mayús con una letra, un número, Espacio o una tecla F'); return; }
  await save({ shortcut: [...mods, key].join('+') });
  sc.value = s.shortcut.replace('Control', 'Ctrl');
};

// Se mira todo lo que hay en el PC, no solo lo elegido: así se ve de un vistazo con qué se puede trabajar.
for (const p of PROVIDERS) if (p.id === s.provider || !p.url) check(p.id);
