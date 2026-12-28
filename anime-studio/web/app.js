import { miniatura, vineta, retrato, lugar, objeto } from './dibujo.js';

const $ = (s) => document.querySelector(s), S = { id: null, tab: 'guion', scene: null, take: null, rehearsal: false, undo: [], note: '', filter: '' };
let H, V;
/** Crea nodos; el texto entra siempre como texto, nunca como HTML. */
function h(tag, at = {}, ...kids) {
  const [name, ...cls] = tag.split('.'), n = document.createElement(name || 'div');
  if (cls.length) n.className = cls.join(' ');
  if (at instanceof Node || typeof at !== 'object' || Array.isArray(at)) { kids.unshift(at); at = {}; }
  for (const [k, v] of Object.entries(at || {})) if (v != null && v !== false) { if (k.startsWith('on')) n.addEventListener(k.slice(2), v); else if (k === 'style') n.style.cssText = v; else if (k in n && typeof v !== 'string') n[k] = v; else n.setAttribute(k, v === true ? '' : v); }
  n.append(...kids.flat(3).filter((x) => x != null && x !== false && x !== ''));
  return n;
}
let quiet;
function say(text, bad) { const a = $('#aviso'); a.textContent = text; a.className = bad ? 'mal' : ''; clearTimeout(quiet); quiet = setTimeout(() => { a.textContent = ''; }, bad ? 9000 : 5000); }
async function api(path, { body, method = body === undefined ? 'GET' : 'POST', raw } = {}) {
  const r = await fetch(`/api/${path}`, { method, headers: method === 'GET' ? {} : { 'x-anime': '1' }, body: raw || (body === undefined ? undefined : JSON.stringify(body)) }), j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.error || `Error ${r.status}`);
  return j;
}
const at = (act = '', q = {}) => { const p = new URLSearchParams({ ...q, ...(S.rehearsal ? { ensayo: '1' } : {}) }); return `proyectos/${S.id}${act ? `/${act}` : ''}${p.size ? `?${p}` : ''}`; };
const file = (f, v = '') => `/api/${at('archivo', { ruta: f, v })}`;
/** Envuelve una acción: bloquea su botón, cuenta los errores y vuelve a pintar. */
const act = (fn) => async (e) => { const b = e?.currentTarget; if (b) b.disabled = true; try { await fn(e); } catch (x) { say(x.message, true); } finally { if (b?.isConnected) b.disabled = false; } };
const take = (v) => { if (v) V = v; paint(); };
async function save(change, msg) { const before = structuredClone(V.data), next = structuredClone(V.data); change(next); const v = await api(at(), { method: 'PUT', body: next }); S.undo.push(before); if (S.undo.length > 40) S.undo.shift(); take(v); if (msg) say(msg); }
const scenesOf = (d) => (d.episodes || [{ scenes: d.scenes }]).flatMap((e) => e.scenes);
const look = () => H.looks.find((l) => l.id === V.data.settings.look) || H.looks[0], colors = () => H.palettes[V.data.settings.palette]?.colors || look().colors;
const model = () => V.models.find((m) => m.id === V.data.settings.model) || V.models[0];
const sec = (ms) => `${(Math.round(ms / 100) / 10).toLocaleString('es')} s`, sg = (n) => `${(+n).toLocaleString('es')} s`;
const sketch = (shot, scene) => vineta(shot, { colors: colors(), aspect: scene.aspect, cast: scene.cast, key: scene.place?.key || scene.id });

// ——— Ficha de edición
function ask(title, fields, value, onSave, { onDelete, ok = 'Guardar', intro } = {}) {
  const d = $('#ficha'), read = {}, control = ([key, label, type = 'text', opt]) => {
    const v = value[key], id = `f_${key}`;
    if (type === 'check') { const i = h('input', { type: 'checkbox', id, checked: !!v }); read[key] = () => i.checked; return h('label.si', i, label); }
    if (type === 'checks') { const all = Object.entries(opt).map(([k, n]) => { const i = h('input', { type: 'checkbox', checked: (v || []).includes(k) }); i.dataset.k = k; return h('label.si', i, n); }); read[key] = () => all.map((l) => l.firstChild).filter((i) => i.checked).map((i) => i.dataset.k); return h('div', h('p.gris.menor', label), h('.fila', all.length ? all : h('span.menor', 'Todavía no hay nada que elegir'))); }
    if (type === 'select') { const i = h('select', { id }, Object.entries(opt).map(([k, n]) => h('option', { value: k, selected: String(v ?? '') === k }, n))); read[key] = () => i.value; return h('label', label, i); }
    const facts = type === 'facts', i = type === 'area' || facts ? h('textarea', { id, rows: facts ? 3 : opt || 4 }) : h('input', { id, type: type === 'num' ? 'number' : 'text', step: 'any', ...(type === 'list' ? { list: `${id}_l` } : {}) });
    i.value = facts ? Object.entries(v || {}).map(([a, b]) => `${a} = ${b}`).join('\n') : v ?? '';
    read[key] = () => (type === 'num' ? (i.value === '' ? undefined : +i.value) : facts ? Object.fromEntries(i.value.split('\n').map((l) => l.split('=')).filter((p) => p.length > 1).map(([a, ...b]) => [a.trim(), b.join('=').trim()])) : i.value.trim());
    return h('label', label, i, type === 'list' && h('datalist', { id: `${id}_l` }, opt.map((o) => h('option', { value: o }))));
  };
  const groups = fields.map((f) => (Array.isArray(f[0]) ? h('.dos', f.map(control)) : control(f)));
  d.replaceChildren(h('form', { onsubmit: (e) => { e.preventDefault(); act(async () => { await onSave(Object.fromEntries(Object.entries(read).map(([k, f]) => [k, f()]))); d.close(); })({ currentTarget: e.submitter }); } }, h('h2', title), intro && h('p.gris', intro), groups, h('footer', onDelete && h('button.rojo', { type: 'button', onclick: act(async () => { await onDelete(); d.close(); }) }, 'Quitar'), h('button', { type: 'button', onclick: () => d.close() }, 'Cancelar'), h('button.fuerte', { type: 'submit' }, ok))));
  d.showModal();
}
const upload = (label, accept, fn, cls = 'boton') => { const i = h('input', { type: 'file', accept, onchange: () => i.files[0] && act(async () => { say('Recibiendo el archivo…'); await fn(i.files[0]); })() }); return h(`label.${cls}`, label, i); };
const copy = (text, msg = 'Copiado') => act(async () => { await navigator.clipboard.writeText(text); say(msg); });

// ——— Guion: la hoja de exposición
function guion() {
  const all = V.compiled.scenes;
  if (!all.length) return [h('.titular', h('div', h('h2', 'La hoja está en blanco'), h('p', 'Cuéntale tu idea al Director o añade la primera escena a mano.'))), h('.fila', h('button.fuerte', { onclick: () => go('direccion') }, 'Ir a Dirección'), h('button', { onclick: () => editScene() }, 'Añadir escena'))];
  const cs = all.find((s) => s.id === S.scene) || all[0], s = cs.scene, plan = cs.plan, raw = scenesOf(V.data).find((x) => x.id === cs.id);
  S.scene = cs.id;
  const notes = V.compiled.issues.filter((i) => i.scene === cs.id);
  // Cada fila es un trozo de plano dentro de una toma: así se ve qué se lleva cada modelo.
  const rows = (plan?.takes.length ? plan.takes.flatMap((t) => t.shots.map((x) => ({ n: x.of, take: t, x }))) : s.shots.map((x, i) => ({ n: x.n ?? i + 1, take: null, x })));
  const cells = [], span = (list, key) => { const out = []; list.forEach((r, i) => { const k = key(r); if (out.at(-1)?.k === k) out.at(-1).to = i + 1; else out.push({ k, r, from: i, to: i + 1 }); }); return out; }, where = (g) => `grid-row:${g.from + 2}/${g.to + 2}`;
  for (const g of span(rows, (r) => r.n)) {
    const i = g.k - 1, shot = s.shots[i], open = () => editShot(cs.id, i);
    cells.push(h('.reloj', { style: `${where(g)};grid-column:1;min-height:${Math.min(210, 34 + (shot.to - shot.from) * 30)}px` }, sg(shot.from), h('small', sg(Math.round((shot.to - shot.from) * 100) / 100))));
    cells.push(h('.fotograma', { style: `${where(g)};grid-column:2` }, sketch(shot, s), h('div', h('h3', shot.size, h('span', shot.move), shot.key && h('b.clave', 'clave')), h('p', shot.action), shot.cut && h('p.gris.menor', `Corta en: ${shot.cut}`), h('button.plano-b', { onclick: open, 'aria-label': `Editar el plano ${g.k}` }, 'Editar plano')), h('div', shot.lines.map((l) => h('.voz', h('b', `${l.name || l.who}${l.thought ? ' (piensa)' : ''}`), h('q', { lang: s.language }, l.text), l.sub && h('p.gris.menor', l.sub))), shot.sfx && h('p.gris.menor', `Ruido: ${shot.sfx}`))));
  }
  const OPEN = { sheet: 'Abre con la hoja de diseño', refs: 'Con referencias', start: 'Desde un fotograma clave', continue: 'Sigue de la anterior', text: 'Solo con texto' };
  for (const g of span(rows, (r) => r.take?.id)) cells.push(h('.toma', { style: `${where(g)};grid-column:3` }, g.r.take && h('button', { onclick: () => { S.take = g.r.take.id; go('rodaje'); } }, h('b', g.r.take.id), h('span', `Pide ${g.r.take.request} s`), h('span', OPEN[g.r.take.opening]))));
  const f = (o) => Object.entries(o || {}).map(([k, v]) => `${k}: ${v}`).join(' · ') || '—';
  const league = h('.liga'), det = h('details', { ontoggle: () => { if (det.open && !league.childElementCount) fill(); } }, h('summary', '¿Qué modelo le va mejor a esta escena?'), h('p.gris.menor', 'Encaje calculado con lo que cada modelo admite: tomas, referencias, voces y formato. No mide la calidad del dibujo.'), league);
  const fill = act(async () => { const l = await api(at('comparar', { escena: cs.id })); league.replaceChildren(...l.filter((x) => !x.error).map((x) => h('button', { 'aria-pressed': String(x.id === model().id), title: x.notes.join('\n'), onclick: () => setModel(x.id), style: `--p:${x.fit}%` }, h('b', V.models.find((m) => m.id === x.id).name), h('i'), h('small', `${x.takes} toma${x.takes > 1 ? 's' : ''} · ${x.billable} s`)))); });
  return [
    h('.titular', h('div', h('h2', V.data.title), h('p', V.data.brief || `${all.length} escenas, ${sec(V.compiled.films.reduce((a, x) => a + x.planned_ms, 0))}`)), h('.fila', h('button', { onclick: () => editScene() }, 'Añadir escena'), h('button', { onclick: rawJson }, 'Ver como JSON'))),
    h('.pestanas', all.map((x) => h('button', { 'aria-pressed': String(x.id === cs.id), onclick: () => { S.scene = x.id; paint(); } }, `${x.scene.title || x.id} · ${sg(x.scene.duration)}`))),
    h('.hoja', h('.perfora', h('i'), h('i'), h('i')),
      h('.fila.junta', { style: 'padding:14px 16px 0' }, h('h3', { style: 'font-size:23px' }, s.title || cs.id), h('.fila', h('button.plano-b', { onclick: () => editScene(cs.id) }, 'Editar escena'), h('button.plano-b', { onclick: () => editShot(cs.id) }, 'Añadir plano'))),
      h('dl.datos', h('div', h('dt', 'Qué pasa'), h('dd', s.action)), h('div', h('dt', 'Luz'), h('dd', s.light || '—')), h('div', h('dt', 'Sonido'), h('dd', s.sound || '—')), h('div', h('dt', 'Continuidad'), h('dd', `Entra ${f(raw?.entry)}. Sale ${f(V.seen[cs.id] || raw?.exit)}`))),
      notes.length > 0 && h('ul.lapiz', notes.map((n) => h('li', { class: n.level === 'error' ? '' : 'suave' }, n.msg))),
      h('.pliego', h('.cab', { style: 'grid-column:1' }, 'Tiempo'), h('.cab', { style: 'grid-column:2' }, 'Plano, acción y voz'), h('.cab', { style: 'grid-column:3' }, 'Toma'), cells),
      h('.pie', h('span', h('b', model().name), ` lo rueda en ${plan?.takes.length || 0} toma${plan?.takes.length === 1 ? '' : 's'} y pide ${plan?.billable || 0} s`), h('span.gris.menor', 'Cambia de modelo arriba: la dirección no se toca, se reparte de otra forma'))),
    h('div', { style: 'margin-top:22px' }, det),
  ];
}
const setModel = act(async (id) => save((d) => { d.settings.model = id; for (const s of scenesOf(d)) delete s.model; }, `Ahora rueda ${V.models.find((m) => m.id === id).name}`));
const names = (m) => Object.fromEntries(Object.entries(m || {}).map(([k, v]) => [k, v.name || k]));
function editShot(id, i) {
  const raw = scenesOf(V.data).find((s) => s.id === id), cast = Object.fromEntries((raw.cast || []).map((k) => [V.data.cast[k]?.name || k, V.data.cast[k]?.name || k])), last = raw.shots.at(-1), fresh = i == null, shot = fresh ? { from: last?.to ?? 0, to: (last?.to ?? 0) + 2.5, size: 'CLOSE', move: 'PUSH-IN' } : raw.shots[i], l = shot.lines?.[0] || {};
  ask(fresh ? 'Plano nuevo' : `Plano ${i + 1}`, [[['from', 'Desde (s)', 'num'], ['to', 'Hasta (s)', 'num']], [['size', 'Encuadre', 'list', H.sizes], ['move', 'Cámara', 'list', H.moves]], ['action', 'Acción, en inglés: es lo que lee el modelo', 'area', 5], [['cut', 'Instante del corte'], ['sfx', 'Ruido concreto']], [['who', 'Quién habla', 'select', { '': 'Nadie', ...cast }], ['sub', 'Subtítulo']], ['text', 'Frase, en el idioma de la película'], [['thought', 'Es un pensamiento', 'check'], ['key', 'Es un plano clave', 'check']]], { ...shot, who: l.who || '', text: l.text, sub: l.sub, thought: l.thought },
    ({ who, text, sub, thought, key, cut, sfx, ...v }) => save((d) => { const s = scenesOf(d).find((x) => x.id === id), old = fresh ? {} : s.shots[i], n = { ...old, ...v, lines: who && text ? [{ who, text, ...(sub ? { sub } : {}), ...(thought ? { thought } : {}) }, ...(old.lines || []).slice(1)] : [] }; for (const [k, x] of Object.entries({ key, cut, sfx })) if (x) n[k] = x; else delete n[k]; if (fresh) { s.shots.push(n); s.duration = Math.max(s.duration, n.to); } else { const shift = n.to - old.to; if (s.shots[i + 1] && shift) { s.shots.slice(i + 1).forEach((x) => { x.from = +(x.from + shift).toFixed(2); x.to = +(x.to + shift).toFixed(2); }); s.duration = s.shots.at(-1).to; } else if (shift && i === s.shots.length - 1) s.duration = n.to; if (i) s.shots[i - 1].to = n.from; s.shots[i] = n; } }, 'Plano guardado'),
    { onDelete: fresh || raw.shots.length < 2 ? null : () => save((d) => { const s = scenesOf(d).find((x) => x.id === id), [gone] = s.shots.splice(i, 1), len = gone.to - gone.from; s.shots.slice(i).forEach((x) => { x.from = +(x.from - len).toFixed(2); x.to = +(x.to - len).toFixed(2); }); s.duration = s.shots.at(-1).to; }, 'Plano quitado') });
}
const slug = (t) => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '') || 'x';
function editScene(id) {
  const raw = scenesOf(V.data).find((s) => s.id === id) || { cast: [], props: [], pace: 'calm' }, others = Object.fromEntries(scenesOf(V.data).filter((s) => s.id !== id).map((s) => [s.id, s.title || s.id]));
  ask(id ? raw.title || id : 'Escena nueva', [['title', 'Título'], ['action', 'Qué pasa, en inglés: un deseo, un obstáculo y un giro', 'area', 3], ['cast', 'Reparto', 'checks', names(V.data.cast)], ['props', 'Objetos', 'checks', names(V.data.props)], [['place', 'Lugar', 'select', { '': 'Sin lugar fijo', ...Object.fromEntries(Object.entries(V.data.places || {}).map(([k, v]) => [k, v.name || k])) }], ['pace', 'Pulso', 'select', { calm: 'Tranquila', action: 'Acción' }]], ['light', 'Luz de toda la escena, en inglés'], ['sound', 'Sonidos del lugar, en inglés'], ['entry', 'Cómo empieza (hecho = valor)', 'facts'], ['exit', 'Cómo termina (hecho = valor)', 'facts'], [['continue_from', 'Sigue sin corte desde', 'select', { '': 'Ninguna', ...others }], ['transition', 'Entrada', 'select', { cut: 'Corte', dissolve: 'Disolvencia' }]], [['model', 'Modelo solo para esta escena', 'select', { '': 'El del proyecto', ...Object.fromEntries(V.models.map((m) => [m.id, m.name])) }]]], raw,
    (v) => save((d) => { for (const k of ['place', 'continue_from', 'model', 'light', 'sound']) if (!v[k]) delete v[k]; if (v.transition === 'cut') delete v.transition; if (id) { const s = scenesOf(d).find((x) => x.id === id); for (const k of ['place', 'continue_from', 'model', 'transition', 'light', 'sound']) if (!(k in v)) delete s[k]; Object.assign(s, v); } else { let k = slug(v.title || 'escena'); while (scenesOf(d).some((s) => s.id === k)) k += '_2'; (d.episodes?.at(-1).scenes || d.scenes).push({ id: k, duration: 5, ...v, shots: [{ from: 0, to: 2.5, size: 'EXTREME CLOSE-UP', move: 'PUSH-IN', action: v.action || 'a small detail starts to move' }, { from: 2.5, to: 5, size: 'LOW ANGLE', move: 'QUARTER ORBIT', action: v.action || 'the consequence arrives' }] }); S.scene = k; } }, 'Escena guardada'),
    { onDelete: id && (() => { S.scene = null; return save((d) => { for (const e of d.episodes || [d]) e.scenes = e.scenes.filter((s) => s.id !== id); }, 'Escena quitada. Puedes deshacerlo'); }) });
}
function rawJson() { ask('El proyecto como JSON', [['json', 'Todo lo que hay en proyecto.json', 'area', 20]], { json: JSON.stringify(V.data, null, 2) }, ({ json }) => { let j; try { j = JSON.parse(json); } catch (e) { throw new Error(`No es un JSON válido: ${e.message}`); } return save((d) => { for (const k in d) delete d[k]; Object.assign(d, j); }, 'Proyecto guardado'); }); }

// ——— Dirección
function direccion() {
  const has = V.compiled.scenes.length, box = h('textarea', { id: 'idea', placeholder: has ? 'Por ejemplo: que el segundo plano sea más bajo y NAO dude antes de aceptar la manivela' : 'Por ejemplo: una repartidora de fideos cruza un mercado inundado para entregar el último pedido antes de que apaguen la ciudad' }), time = h('input', { id: 'segundos', type: 'number', min: 3, max: 900, placeholder: 'Los que pida' }), run = h('.marcha', { hidden: true, role: 'status' }), cards = h('ul.carta');
  const WHO = { claude: 'Escribe tu Claude Code', anthropic: 'Escribe Claude con tu clave de la API', compatible: 'Escribe el modelo de tu servidor' };
  box.value = S.idea || ''; box.oninput = () => { S.idea = box.value; };
  const start = act(async () => {
    run.hidden = false; run.textContent = 'Dirigiendo… suele tardar uno o dos minutos';
    const before = structuredClone(V.data), r = await fetch(`/api/${at('dirigir')}`, { method: 'POST', headers: { 'x-anime': '1' }, body: JSON.stringify({ request: box.value, seconds: +time.value || undefined }) });
    if (!r.ok) { run.hidden = true; throw new Error((await r.json()).error); }
    const rd = r.body.pipeThrough(new TextDecoderStream()).getReader(); let buf = '';
    for (;;) {
      const { value, done } = await rd.read(); if (done) break; buf += value;
      const lines = buf.split('\n'); buf = lines.pop();
      for (const l of lines) { const m = JSON.parse(l); if (m.error) { run.hidden = true; throw new Error(m.error); } if (m.step) run.textContent = m.step.round === 1 ? 'Dirigiendo… suele tardar uno o dos minutos' : `Corrigiendo ${m.step.issues} detalles de dirección, vuelta ${m.step.round} de 3`; if (m.done) { S.undo.push(before); S.idea = ''; S.note = m.note; S.scene = null; V = await api(at()); go('guion'); say(m.issues ? `Guion listo, con ${m.issues} avisos por mirar` : 'Guion listo y revisado'); } }
    }
  });
  const first = V.compiled.scenes.slice(0, 2).flatMap((s) => s.scene.shots.map((x) => sketch(x, s.scene))).slice(0, 6);
  return [h('.titular', h('div', h('h2', has ? '¿Qué quieres cambiar?' : '¿Qué quieres ver?'), h('p', has ? 'Lo que no nombres se queda como está. Si algo no te convence, puedes deshacerlo.' : 'Una frase basta. También puedes pegar un guion entero.'))),
    h('.direccion', h('div', box, h('.fila', { style: 'margin-top:14px' }, h('label', { style: 'width:150px' }, 'Duración total (s)', time), h('button.fuerte', { onclick: start, style: 'margin-top:auto' }, has ? 'Aplicar el cambio' : 'Dirigir'), h('div', { style: 'margin-top:auto' }, upload('Abrir un guion', '.txt,.md,.fountain', async (f) => { box.value = S.idea = `${box.value ? `${box.value}\n\n` : ''}SCRIPT:\n${await f.text()}`; say('Guion cargado'); }))), h('p.gris.menor', { style: 'margin-top:10px' }, `${WHO[H.writer] || H.writer}. Lo que escribe se comprueba y vuelve a corregirse hasta tres veces.`), run, S.note && h('.marcha', S.note)),
      h('div', first.length ? h('.story', first) : null, h('.fila.junta', { style: 'margin-top:20px' }, h('h3', 'Carta de variación'), h('button', { onclick: act(async () => { const c = await api('carta'); cards.replaceChildren(...Object.values(c).map((x) => h('li', x))); S.card = Object.values(c).join('; '); use.hidden = false; }) }, 'Sacar una')), h('p.gris.menor', 'Un lugar, un tiempo, una apertura y un giro al azar, para no repetir siempre la misma escena.'), cards, ...[h('button.plano-b', { hidden: true, onclick: () => { box.value = S.idea = `${box.value}${box.value ? '\n' : ''}Use this card: ${S.card}`; box.focus(); } }, 'Añadirla a la idea')].map((b) => (use = b)))),
  ];
}
let use;

// ——— Reparto
function reparto() {
  const c = colors(), pic = (k, ref, draw) => { const i = V.images[ref || `diseno_${k}`]; return i?.file ? h('img', { src: file(i.file, V.data.title), alt: `Diseño de ${k}` }) : draw; };
  const group = (kind, title, hint, draw, extra) => [h('.fila.junta', h('div', h('h3', { style: 'font-size:23px' }, title), h('p.gris', hint)), h('button', { onclick: () => edit(kind) }, 'Añadir')), h('.elenco', Object.entries(V.data[kind] || {}).map(([k, v], i) => h('article', pic(k, v.ref, draw(k, v, i)), h('div', h('h3', v.name || k), h('p', v.look), extra?.(v)), h('.fila', h('button.plano-b', { onclick: () => edit(kind, k) }, 'Editar'), upload('Poner imagen', '.png,.jpg,.jpeg,.webp', async (f) => { const ref = v.ref || `diseno_${k}`; if (!v.ref && kind === 'props') await save((d) => { d.props[k].ref = ref; }); take(await api(at('imagen', { nombre: ref, archivo: f.name }), { raw: f, method: 'POST' })); say('Imagen guardada'); }, 'boton.plano-b')))))];
  return [h('.titular', h('div', h('h2', 'Reparto, lugares y objetos'), h('p', 'Cada diseño se escribe una vez y viaja igual a todas las tomas. Los dibujos de aquí son un boceto: el diseño real es la imagen que pongas o generes.'))),
    ...group('cast', 'Personajes', 'Quince palabras que los distingan de un vistazo.', (k, v, i) => retrato(c, i, v.name || k, v.look), (v) => v.voice && h('p.gris.menor', `Voz: ${v.voice}`)), ...group('places', 'Lugares', 'Vacíos y con sitio para moverse.', (k) => lugar(c, k, k)), ...group('props', 'Objetos', 'Solo los que cambian de manos o de estado.', (k, v) => objeto(c, k, v.name || k))];
}
function edit(kind, key) {
  const v = V.data[kind]?.[key] || {}, used = key && scenesOf(V.data).filter((s) => s.place === key || s.cast?.includes(key) || s.props?.includes(key)).map((s) => s.title || s.id);
  ask(key ? v.name || key : { cast: 'Personaje nuevo', places: 'Lugar nuevo', props: 'Objeto nuevo' }[kind], [['name', kind === 'places' ? 'Nombre (puede quedar vacío)' : 'Nombre, en una palabra'], ['look', 'Cómo es, en inglés', 'area', 3], ...(kind === 'cast' ? [['voice', 'Cómo suena su voz, en inglés']] : []), ['source_kind', 'Si partes de una imagen, ¿qué es?', 'select', { '': 'No parto de ninguna', anime: 'Ya es anime', manga: 'Manga', photo: 'Foto', '3d': '3D', cartoon: 'Dibujo animado', painting: 'Pintura' }]], v,
    (n) => save((d) => { const name = kind === 'places' ? n.name : (n.name || 'NUEVO').toUpperCase(), k = key || slug(n.name || n.look.split(' ').slice(0, 2).join(' ')); if (!n.look) throw new Error('Falta describir cómo es'); if (!key && d[kind]?.[k]) throw new Error('Ya existe uno con ese nombre'); const out = { ...v, ...n, name }; if (!out.voice) delete out.voice; if (!out.source_kind) { delete out.source_kind; delete out.source; } else out.source ??= `origen_${k}`; if (key && v.name && v.name !== name) for (const s of scenesOf(d)) for (const x of s.shots) { x.action = x.action.replace(new RegExp(`\\b${v.name}\\b`, 'g'), name); for (const l of x.lines || []) if (l.who === v.name) l.who = name; } (d[kind] ??= {})[k] = out; }, 'Guardado'),
    { intro: used?.length ? `Sale en ${used.join(', ')}.` : '', onDelete: key && !used.length ? () => save((d) => { delete d[kind][key]; }, 'Quitado') : null });
}

// ——— Estilo
function estilo() {
  const st = V.data.settings, set = (k) => (e) => act(() => save((d) => { if (e.target.value) d.settings[k] = k === 'fps' ? +e.target.value : e.target.value; else delete d.settings[k]; }))();
  const sel = (k, label, opts) => h('label', label, h('select', { id: `s_${k}`, onchange: set(k) }, Object.entries(opts).map(([v, n]) => h('option', { value: v, selected: String(st[k] ?? '') === v }, n))));
  const grid = h('.galeria'), draw = () => grid.replaceChildren(...H.looks.filter((l) => `${l.name} ${l.id} ${l.look} ${l.medium}`.toLowerCase().includes(S.filter)).map((l) => h('button', { 'aria-pressed': String(l.id === st.look), title: l.look, onclick: act(() => save((d) => { d.settings.look = l.id; })) }, miniatura(l), l.name)));
  draw();
  const find = h('input', { id: 'buscar', type: 'search', placeholder: `Buscar entre ${H.looks.length} estilos`, value: S.filter, oninput: () => { S.filter = find.value.toLowerCase(); draw(); } }), res = [...new Set([st.resolution || '1080p', '480p', '720p', '1080p', '4k'])];
  return [h('.titular', h('div', h('h2', look().name), h('p', look().look)), h('div', { style: 'width:min(280px,100%)' }, find)),
    h('.mandos', sel('aspect', 'Formato', { '16:9': '16:9 horizontal', '9:16': '9:16 vertical', '1:1': '1:1 cuadrado', '4:3': '4:3 clásico', '3:4': '3:4', '21:9': '21:9 cine' }), sel('tempo', 'Tempo', Object.fromEntries(Object.entries(H.tempos).map(([k, v]) => [k, v.name]))), sel('direction', 'Género', H.directions), sel('fps', 'Dibujos por segundo', { '': 'Los del estilo', ...Object.fromEntries(Object.entries(H.fps).map(([k, v]) => [k, `${k}, ${v}`])) }), sel('language', 'Idioma de las voces', { ja: 'Japonés', en: 'Inglés', es: 'Español', ko: 'Coreano', zh: 'Chino', fr: 'Francés', de: 'Alemán', it: 'Italiano', pt: 'Portugués' }), sel('resolution', 'Calidad', Object.fromEntries(res.map((r) => [r, r])))),
    h('h3', 'Paleta'), h('.paletas', h('button', { 'aria-pressed': String(!st.palette), onclick: act(() => save((d) => { delete d.settings.palette; })) }, h('span', look().colors.map((c) => h('i', { style: `background:${c}` }))), 'La del estilo'), Object.entries(H.palettes).map(([k, p]) => h('button', { 'aria-pressed': String(st.palette === k), onclick: act(() => save((d) => { d.settings.palette = k; })) }, h('span', p.colors.map((c) => h('i', { style: `background:${c}` }))), p.name))),
    h('h3', { style: 'margin-bottom:12px' }, 'Estilo'), grid, h('p.gris.menor', { style: 'margin-top:22px' }, 'Las miniaturas se dibujan aquí con los colores y la técnica de cada estilo: orientan, no son una muestra de lo que hará el modelo.')];
}

// ——— Rodaje
const SAY = { pendiente: 'Pendiente', enviada: 'En marcha', hecha: 'Recibida', aprobada: 'Aprobada', fallida: 'Ha fallado', dudosa: 'Sin confirmar', revisar: 'Revisa el corte' };
async function confirmSend(kind, ids) {
  const r = await api(at(kind), { body: { ids } });
  if (r.confirm) { const n = kind === 'rodar' ? `${r.takes.length} tomas, ${r.seconds} s de vídeo: ${r.takes.map((t) => `${t.id} con ${t.model} en ${t.backend}`).join('; ')}` : `${r.pictures.length} imágenes en ${r.backend}`; return ask('Esto tiene un coste', [], {}, async () => { after(await api(at(kind), { body: { ids, yes: true } })); }, { intro: `Vas a pedir ${n}. El precio lo marca el servicio con tu cuenta.`, ok: 'Pedirlo' }); }
  return after(r);
}
function after(r) {
  take(r.view);
  if (r.relay) return ask('Petición preparada para Higgsfield', [], {}, async () => {}, { ok: 'Entendido', intro: `Está en ${r.relay.file}. Pídele a Claude, con el conector de Higgsfield, que la presupueste y la lance. ${r.relay.missing.length ? `Antes hay que subir allí ${r.relay.missing.join(', ')} y apuntar su identificador. ` : ''}También puedes copiar cada texto, generarlo donde quieras y traer aquí el resultado.` });
  say(r.sent.length ? `Pedido: ${r.sent.join(', ')}` : r.blocked.length ? `Todavía no: ${r.blocked[0].id} ${r.blocked[0].why.join(', ')}` : 'No hay nada listo que pedir', !r.sent.length && r.blocked.length > 0);
}
function rodaje() {
  const c = V.compiled, todo = c.pictures.filter((p) => !p.done), done = c.takes.filter((t) => ['hecha', 'aprobada'].includes(t.status)).length;
  const picture = (p) => { const i = V.images[p.id]; return h('article', i?.file && h('img', { src: file(i.file), alt: p.name }), h('.fila.junta', h('h3', p.id), h(`span.estado${p.done ? '.hecha' : ''}`, p.done ? 'Lista' : p.waits.length ? 'Espera' : 'Pendiente')), p.waits.length > 0 && h('p.gris.menor', `Necesita antes ${p.waits.join(', ')}`), h('details', h('summary', 'Texto'), h('pre', p.prompt)), h('.fila', h('button.plano-b', { onclick: copy(p.prompt) }, 'Copiar'), upload('Poner imagen', '.png,.jpg,.jpeg,.webp', async (f) => { take(await api(at('imagen', { nombre: p.id, archivo: f.name }), { raw: f, method: 'POST' })); say('Imagen guardada'); }, 'boton.plano-b'))); };
  const card = (t) => {
    const s = c.scenes.find((x) => x.id === t.scene).scene, g = V.takes[t.id], wait = c.waiting.find((w) => w.id === t.id), text = [t.prompt, ...(t.multi || []).map((m, i) => `[${i + 1} · ${m.duration} s] ${m.prompt}`)].filter(Boolean).join('\n\n'), cut = h('input', { type: 'number', step: 0.01, min: 0, max: 3, value: g?.cut ?? 0.5, 'aria-label': 'Segundo del corte', style: 'width:96px' }), id = `toma_${t.id}`;
    return h('article.tarjeta', { id }, h('.ver', g?.file ? h('video', { src: file(g.file, g.version), controls: true, preload: 'metadata', playsInline: true }) : h('.tira', t.shots.slice(0, 4).map((x) => sketch(x, s)))),
      h('.que', h('.fila.junta', h('h3', t.id), h(`span.estado.${t.status}`, SAY[t.status] || t.status)), h('p', `${V.models.find((m) => m.id === t.model)?.name || t.model} · pide ${t.request} s, se usan ${sec(t.windows.reduce((a, [x, y]) => a + y - x, 0))} · ${t.shots.length} plano${t.shots.length > 1 ? 's' : ''} · ${t.resolution || 'calidad fija'}`), wait && h('p.gris', `Espera: ${wait.why.join(' · ')}`), g?.error && h('p.rojo', g.error), t.status === 'dudosa' && h('p.menor', 'El envío se cortó a medias. Mira en tu cuenta del servicio si llegó a cobrarse antes de repetirlo.'), g?.warn.map((w) => h('p.rojo.menor', w)),
        h('details', { open: S.take === t.id }, h('summary', `Texto que recibe el modelo, ${t.words} palabras`), h('pre', text), t.negative && h('p.gris.menor', `Negativo: ${t.negative}`)), g?.contact && h('details', h('summary', 'Hoja de contactos'), h('img', { src: file(g.contact, g.version), alt: `Fotogramas de ${t.id}`, loading: 'lazy' })),
        h('.fila', h('button', { onclick: copy(text, 'Texto copiado') }, 'Copiar texto'), upload(g?.file ? 'Cambiar vídeo' : 'Traer vídeo', '.mp4,.mov,.webm,.mkv', async (f) => { take(await api(at('recibir', { toma: t.id, archivo: f.name }), { raw: f, method: 'POST' })); say(`${t.id} recibida y revisada`); }), ['hecha', 'revisar'].includes(t.status) && h('button.fuerte', { onclick: act(async () => take(await api(at('aprobar'), { body: { id: t.id } }))) }, 'Aprobar'), (g?.file || t.status === 'dudosa') && h('button', { onclick: act(async () => take(await api(at('repetir'), { body: { id: t.id } }))) }, 'Repetir'), !wait && !g?.file && !['enviada', 'dudosa'].includes(t.status) && h('button.fuerte', { onclick: act(() => confirmSend('rodar', [t.id])) }, S.rehearsal ? 'Ensayar' : 'Pedir')),
        t.finish.cutSheet && g?.file && h('.fila', h('span.menor.gris', 'La hoja se corta en el segundo'), cut, h('button', { onclick: act(async () => { take(await api(at('limpiar'), { body: { id: t.id, at: +cut.value } })); say('Corte rehecho'); }) }, 'Cortar ahí'))));
  };
  const going = Object.values(V.takes).some((t) => t.status === 'enviada');
  return [h('.titular', h('div', h('h2', `${done} de ${c.takes.length} tomas recibidas`), h('p', S.rehearsal ? 'Estás ensayando: las imágenes y las tomas son simuladas y no cuestan nada.' : `En total se piden ${c.billable} s de vídeo a ${model().name}.`)), h('.fila', todo.length > 0 && h('button', { class: todo.length && 'fuerte', onclick: act(() => confirmSend('dibujar')) }, S.rehearsal ? 'Dibujar lo que falta (ensayo)' : 'Pedir las imágenes'), h('button', { class: todo.length ? '' : 'fuerte', onclick: act(() => confirmSend('rodar')) }, S.rehearsal ? 'Ensayar las tomas listas' : 'Pedir las tomas listas'), going && h('button', { onclick: act(poll) }, 'Mirar si ya están'))),
    c.pictures.length > 0 && [h('h3', { style: 'font-size:23px' }, 'Imágenes que sostienen el dibujo'), h('.imagenes', c.pictures.map(picture))], h('h3', { style: 'font-size:23px' }, 'Tomas'), h('.lista', c.takes.map(card))];
}
async function poll() { const r = await api(at('recoger'), { body: {} }); take(r.view); if (r.news.length) say(r.news.map((n) => `${n.id}: ${SAY[n.status] || n.status}`).join(' · ')); }
setInterval(() => { if (S.id && V && !document.hidden && !$('#ficha').open && !document.querySelector('video:not([paused])')?.currentTime && Object.values(V.takes).some((t) => t.status === 'enviada')) poll().catch(() => {}); }, 12000);

// ——— Montaje
function montaje() {
  const c = V.compiled, film = c.films[0], miss = c.takes.filter((t) => !['hecha', 'aprobada'].includes(t.status)), burn = h('input', { type: 'checkbox', id: 'quemar' }), out = h('.pelicula');
  if (!film) return [h('h2', 'Aún no hay nada que montar')];
  if (S.film?.id === S.id && S.film.rehearsal === S.rehearsal) show(S.film);
  function show(r) { out.replaceChildren(h('video', { src: file(r.file, r.v), controls: true, playsInline: true }), h('.fila', { style: 'margin-top:12px' }, h('a.boton.fuerte', { href: file(r.file), download: r.file.split('/').pop() }, 'Descargar la película'), r.subtitles && h('a.boton', { href: file(r.subtitles), download: r.subtitles.split('/').pop() }, 'Descargar los subtítulos'), h('span.gris', `${sec(r.duration_ms)}${r.loudness == null ? ', sin sonido' : `, ${r.loudness.toLocaleString('es')} LUFS`}`)), h('ul', r.warn.map((w) => h('li.rojo.menor', w)))); }
  const run = act(async () => { say('Montando…'); const r = await api(at('montar'), { body: { partial: miss.length > 0, burn: burn.checked } }); S.film = { ...r, id: S.id, rehearsal: S.rehearsal, v: Date.now() }; show(S.film); say('Película lista'); });
  return [h('.titular', h('div', h('h2', film.title || V.data.title), h('p', `${sec(film.planned_ms)} en ${film.scenes.length} escenas. Cada toma entra por su tramo útil, el sonido se iguala a −16 LUFS y las voces mandan sobre la música.`))),
    h('.regla', film.scenes.map((id) => { const s = c.scenes.find((x) => x.id === id).scene; return h('div', { style: `--s:${s.duration}` }, s.shots.map((x) => h('i', { style: `--s:${x.to - x.from}` }, sketch(x, s))), h('span', s.title || id)); })),
    film.joins.length > 0 && h('ul.menor.gris', film.joins.map((j) => h('li', `${j.from} → ${j.to}: ${j.kind}${j.ok ? '' : ', los encuadres se parecen demasiado y el salto se notará'}`))),
    h('.fila', { style: 'margin-top:22px' }, h('button.fuerte', { onclick: run, disabled: miss.length === c.takes.length }, miss.length ? 'Montar lo que hay' : 'Montar la película'), h('label.si', burn, 'Subtítulos dentro de la imagen'), miss.length > 0 && h('span.gris', `Faltan ${miss.map((t) => t.id).join(', ')}`)), out];
}

// ——— Casa y navegación
const TABS = { direccion: ['Dirección', direccion], guion: ['Guion', guion, () => V.compiled.scenes.length], reparto: ['Reparto', reparto, () => Object.keys(V.data.cast || {}).length], estilo: ['Estilo', estilo], rodaje: ['Rodaje', rodaje, () => `${V.compiled.takes.filter((t) => ['hecha', 'aprobada'].includes(t.status)).length}/${V.compiled.takes.length}`], montaje: ['Montaje', montaje] };
const go = (tab) => { const next = `#/${S.id}/${tab}`; if (location.hash === next) { S.tab = tab; paint(true); } else location.hash = next; };
function paint(top) {
  const m = $('#sitio'), y = m.scrollTop;
  document.body.className = S.id ? '' : 'sola';
  if (!S.id) {
    document.title = 'Estudio de anime'; $('#barra').replaceChildren(h('h1', 'Estudio de anime'));
    const fresh = (body) => act(async () => { const { id } = await api('proyectos', { body }); location.hash = `#/${id}/${body.example ? 'guion' : 'direccion'}`; });
    m.replaceChildren(h('.titular', h('div', h('h2', 'Tus películas'), h('p', 'Dirige una vez y rueda con el modelo que quieras: el estudio traduce la misma escena a la forma de hablar de cada uno.')), h('.fila', h('button.fuerte', { onclick: () => ask('Película nueva', [['title', 'Título']], {}, (v) => fresh({ title: v.title || 'Sin título' })()) }, 'Película nueva'), h('button', { onclick: fresh({ example: true }) }, 'Abrir el ejemplo'))),
      ...[H.projects.length && h('.proyectos', H.projects.map((p) => h('button', { onclick: () => { location.hash = `#/${p.id}/guion`; } }, miniatura(H.looks.find((l) => l.id === p.look) || H.looks[0]), h('span', p.title, h('small', `${p.scenes} escena${p.scenes === 1 ? '' : 's'}`)))))].filter(Boolean),
      h('h3', { style: 'margin:38px 0 14px;font-size:23px' }, 'O empieza por el dibujo'), h('.galeria', H.looks.map((l) => h('button', { title: l.look, onclick: () => ask(`Película nueva en ${l.name}`, [['title', 'Título']], {}, (v) => fresh({ title: v.title || 'Sin título', look: l.id })(), { ok: 'Crear' }) }, miniatura(l), l.name))));
    return;
  }
  document.title = `${V.data.title} · Estudio de anime`;
  const fam = Object.groupBy(V.models, (x) => x.family);
  $('#barra').replaceChildren(h('button.casa', { onclick: () => { location.hash = ''; }, 'aria-label': 'Todas las películas' }, '←'), h('h1', V.data.title), h('label', 'Rueda', h('select', { id: 'modelo', onchange: (e) => setModel(e.target.value) }, Object.entries(fam).map(([f, l]) => h('optgroup', { label: f }, l.map((x) => h('option', { value: x.id, selected: x.id === model().id }, x.name)))))), h('button', { onclick: learnModel }, 'Otro modelo'), h('label.si', h('input', { type: 'checkbox', id: 'ensayo', checked: S.rehearsal, onchange: act(async (e) => { S.rehearsal = e.target.checked; V = await api(at()); paint(); }) }), 'Ensayo gratis'), h('button', { disabled: !S.undo.length, onclick: act(async () => { const d = S.undo.pop(); take(await api(at(), { method: 'PUT', body: d })); say('Deshecho'); }) }, 'Deshacer'));
  $('#mesas').replaceChildren(...Object.entries(TABS).map(([k, [n, , count]]) => h('button', { onclick: () => go(k), ...(k === S.tab ? { 'aria-current': 'page' } : {}) }, n, count && h('small', String(count())))), h('p', model().check === 'guía' ? model().best : `${model().best ? `${model().best} ` : ''}Sintaxis supuesta: haz una prueba corta antes de gastar.`));
  m.replaceChildren(...TABS[S.tab][1]().flat(3).filter(Boolean)); m.scrollTop = top === true ? 0 : y;
  if (S.tab === 'rodaje' && S.take) { document.getElementById(`toma_${S.take}`)?.scrollIntoView({ block: 'center' }); S.take = null; }
}
function learnModel() { ask('Añadir otro modelo', [['ref', 'Dirección del modelo, por ejemplo fal:fal-ai/veo3.1/image-to-video']], {}, async ({ ref }) => { const r = await api(at('modelo'), { body: { ref } }); V = r.view; await save((d) => { d.settings.model = r.id; }, `Añadido. ${r.notes[0] || ''}`); }, { ok: 'Leer su ficha', intro: 'El estudio lee qué admite el modelo (duración, referencias, planos, sonido) y se adapta a él. Vale cualquiera de fal; los de Replicate necesitan tu clave.' }); }
async function route() {
  const [, id, tab] = location.hash.split('/');
  try {
    if (id && (id !== S.id || !V)) { S.id = id; S.undo = []; S.scene = null; S.note = ''; V = await api(at()); }
    if (!id) { S.id = null; V = null; H = await api('inicio'); }
    S.tab = TABS[tab] ? tab : 'guion'; paint(true);
  } catch (e) { S.id = null; V = null; H = await api('inicio'); paint(true); say(e.message, true); }
}
H = await api('inicio');
addEventListener('hashchange', route);
await route();
