const $ = (s, r = document) => r.querySelector(s);
const el = (tag, props = {}, ...kids) => { const n = Object.assign(document.createElement(tag), props); n.append(...kids); return n; };
let s = await sky.invoke('settings');
const info = {};

const PROVIDERS = [
  { id: 'codex', name: 'ChatGPT', about: 'Usa tu plan de ChatGPT a través de Codex, el programa oficial de OpenAI. gpt-6.1-terra es rápido y sabe manejar el ordenador.' },
  { id: 'claude', name: 'Claude', about: 'Usa tu plan de Claude a través de Claude Code, tal como lo tienes instalado. Anthropic lo admite para uso personal con su programa, pero pide clave de API para productos que se reparten a otros: no distribuyas SkyDesk con esta opción.' },
  { id: 'gemini', name: 'Google AI Studio', key: true, about: 'Con clave gratuita. En el nivel gratuito Google puede revisar lo que envías, incluidas las capturas, y el límite diario es bajo.', link: ['Crear clave', 'https://aistudio.google.com/apikey'] },
  { id: 'opencode', name: 'OpenCode', about: 'Usa los modelos que tengas en OpenCode, incluidos los gratuitos. Algunos gratuitos guardan lo que envías.' },
  { id: 'openai', name: 'Otro servidor', key: true, url: true, about: 'Cualquier servidor compatible con OpenAI: Ollama o LM Studio en este PC, u OpenRouter.' },
];

const QUICKEST = { codex: 'gpt-6.1-terra', claude: 'claude-haiku-5-5', gemini: 'gemini-3.5-flash-lite' };

const say = (t) => { $('#msg').textContent = t || ''; };
async function save(patch) {
  const r = await sky.invoke('update', patch);
  s = r.settings;
  say(r.warn || 'Guardado');
}
const saveProvider = (id, c) => save({ providers: { [id]: c } });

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
    b.append(el('label', { className: 'check' }, f, el('span', {}, 'Modo rápido', el('small', { textContent: 'Responde antes, pero gasta más cuota del plan.' }))));
  }
  return b;
}

function draw() {
  $('#providers').replaceChildren(...PROVIDERS.map((p) => {
    const on = s.provider === p.id;
    const i = info[p.id];
    const r = el('input', { type: 'radio', name: 'provider', checked: on });
    r.onchange = async () => { await save({ provider: p.id }); draw(); check(p.id); };
    const st = el('span', { className: `state ${i ? (i.ok ? 'ok' : 'bad') : ''}`, textContent: i ? (i.ok ? i.detail : 'No disponible') : on ? 'Comprobando…' : '' });
    const d = el('div', { className: 'prov' }, el('label', {}, r, el('span', { className: 'name', textContent: p.name }), st));
    if (on) {
      const b = body(p);
      if (i?.login) b.prepend(el('button', { className: 'btn login', textContent: 'Iniciar sesión', onclick: () => login(p.id) }));
      if (i && !i.ok) b.prepend(el('p', { textContent: i.detail, style: 'color:var(--bad)' }));
      d.append(b);
    }
    return d;
  }));
}

/** El programa oficial abre su ventana o el navegador; al cerrarse se vuelve a mirar si ya hay sesión. */
async function login(id) {
  const b = $('.login');
  b.disabled = true;
  b.textContent = 'Termina en la ventana que se ha abierto…';
  try {
    const r = await sky.invoke('login', id);
    await check(id, r);
    say(r.ok ? 'Sesión iniciada' : 'No se ha iniciado la sesión. Vuelve a intentarlo.');
  } catch (e) { draw(); say(e.message); }
}

async function check(id, known) {
  if (!known) { delete info[id]; draw(); }
  const r = known || await sky.invoke('status', id);
  info[id] = r;
  const c = s.providers[id];
  const m = r.models?.find((x) => x.id === c.model);
  if (m && m.vision !== c.vision) await saveProvider(id, { vision: m.vision });
  if (r.models?.length && !m) { const f = r.models[0]; await saveProvider(id, { model: f.id, vision: f.vision }); }
  say('');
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
    if (k === 'voiceMode' && n.value === 'live' && !s.hasKey.gemini) say('Falta la clave: elige Google AI Studio arriba, pégala y vuelve a elegir tu IA si usas otra.');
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

draw();
if (s.provider) check(s.provider);
