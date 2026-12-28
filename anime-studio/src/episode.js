// El compilador: de un proyecto (uno o varios episodios) a lo que se puede pedir ya, lo que espera y por qué.
import { normalize } from './scene.js';
import { lint } from './lint.js';
import { adapt } from './adapt.js';
import { sizeOf } from './gramatica.js';
import { castPrompt, placePrompt, propPrompt, redrawPrompt, sheetPrompt, keyframePrompt, seenIn } from './pictures.js';

const list = (v) => (v == null ? [] : [].concat(v));
const DONE = new Set(['hecha', 'aprobada']);

export function compile(project, models, state = {}) {
  const images = { ...project.images, ...state.images };
  const st = project.settings || {};
  const issues = [], pictures = new Map(), scenes = [];
  const add = (level, code, msg, where) => issues.push({ level, code, msg, ...where });
  const episodes = project.episodes?.length ? project.episodes : [{ id: 'ep1', title: project.title, target: project.target, scenes: project.scenes }];
  const missing = new Set();

  // 1. Cada escena se comprueba y se adapta por separado: un fallo no impide ver las demás.
  const ids = new Set();
  for (const ep of episodes) {
    for (const raw of list(ep.scenes)) {
      const where = { episode: ep.id, scene: raw.id };
      if (ids.has(raw.id)) { add('error', 'repetida', `Hay dos escenas con el identificador «${raw.id}»`, where); continue; }
      ids.add(raw.id);
      try {
        const scene = normalize(raw, project), id = raw.model || st.model || 'kling_4_5_preview', model = models[id];
        if (!model) throw new Error(`No conozco el modelo «${id}»`);
        const found = lint(scene);
        found.forEach((i) => issues.push({ ...i, ...where }));
        const looks = pictureNeeds(scene, project, images, pictures);
        // La descripción de la hoja debe decir lo mismo que el prompt que la dibuja.
        if (!scene.sheet && !scene.sheetMap) scene.sheetMap = sheetPrompt(scene, looks).map;
        const plan = adapt(scene, model, { opening: raw.opening || st.opening, resolution: raw.resolution || st.resolution, sound: raw.audio ?? st.audio });
        plan.notes.forEach((n) => issues.push({ ...n, ...where }));
        for (const t of plan.takes) for (const m of t.medias) {
          if (m.ref.startsWith('ultimo:') || pictures.has(m.ref)) continue;
          if (m.ref.startsWith('hoja_')) pictures.set(m.ref, { id: m.ref, kind: 'hoja', scene: scene.id, aspect: scene.aspect, refs: looks.map((e) => e.ref), prompt: sheetPrompt(scene, looks).prompt });
          else if (m.ref.startsWith('clave_')) {
            const shot = t.shots[0], use = [...seenIn(shot, scene.cast), ...(scene.place ? [scene.place] : []), ...seenIn(shot, scene.props)].filter((e) => e.ref);
            pictures.set(m.ref, { id: m.ref, kind: 'clave', scene: scene.id, aspect: t.aspect, refs: use.map((e) => e.ref), prompt: keyframePrompt(scene, shot, use) });
          }
          else if (!images[m.ref]) missing.add(m.ref);
        }
        scenes.push({ id: scene.id, episode: ep.id, scene, raw, plan, model: id, bad: found.some((i) => i.level === 'error') || plan.notes.some((n) => n.level === 'error') });
      } catch (e) { add('error', 'escena', e.message, where); }
    }
  }
  for (const m of missing) add('error', 'imagen', `Falta la imagen «${m}» y no hay cómo dibujarla`);

  continuity(scenes, state, add);
  const films = episodes.map((ep) => film(ep, scenes.filter((s) => s.episode === ep.id), add));

  // 2. Qué puede salir ya y qué espera.
  const takes = scenes.flatMap((s) => s.plan.takes), byTake = new Map(takes.map((t) => [t.id, t])), byScene = new Map(scenes.map((s) => [s.id, s]));
  const takeState = (id) => state.takes?.[id]?.status;
  const has = (ref) => (ref.startsWith('ultimo:') ? DONE.has(takeState(lastTake(ref.slice(7), byScene, byTake))) : !!images[ref]);
  const ready = [], waiting = [], pending = [];
  for (const s of scenes) for (const t of s.plan.takes) {
    t.deps = [...new Set([...t.after.map((x) => lastTake(x, byScene, byTake)), ...s.waits.flatMap((id) => byScene.get(id)?.plan.takes.map((x) => x.id) || [])])].filter((x) => x && x !== t.id);
    t.status = takeState(t.id) || 'pendiente';
    if (['enviada', 'dudosa', 'revisar', 'hecha', 'aprobada'].includes(t.status)) { pending.push({ id: t.id, status: t.status }); continue; }
    const why = [];
    if (s.bad) why.push('la escena tiene errores');
    for (const id of s.waits) if (!released(state, byScene.get(id))) why.push(`espera a ver cómo termina «${id}»`);
    for (const x of t.after) { const id = lastTake(x, byScene, byTake); if (!DONE.has(takeState(id))) why.push(`espera a la toma «${id}»`); }
    for (const m of t.medias) if (!m.ref.startsWith('ultimo:') && !has(m.ref)) why.push(`falta la imagen «${m.ref}»`);
    (why.length ? waiting : ready).push(why.length ? { id: t.id, why: [...new Set(why)] } : { id: t.id });
  }
  const need = [...pictures.values()].map((p) => ({ ...p, done: !!images[p.id], waits: p.refs.filter((r) => !images[r]) }));
  const size = Math.min(12, Math.max(1, project.batch || 12));
  const batches = [];
  for (let i = 0; i < ready.length; i += size) batches.push(ready.slice(i, i + size).map((r) => r.id));

  return {
    title: project.title || '', issues, scenes: scenes.map(({ raw, ...s }) => s), takes, pictures: need, films, ready, waiting, pending, batches,
    waves: waves(takes), handoffs: handoffs(films, scenes), billable: scenes.reduce((a, s) => a + s.plan.billable, 0), ok: !issues.some((i) => i.level === 'error'),
  };
}

/** Apunta los diseños que usa una escena y devuelve quienes los tienen, en el orden en que se adjuntan. */
function pictureNeeds(scene, project, images, pictures) {
  const all = [...scene.cast.map((e) => ['personaje', e, project.cast]), ...(scene.place ? [['lugar', scene.place, project.places]] : []), ...scene.props.map((e) => ['objeto', e, project.props])].filter(([, e]) => e.ref);
  for (const [kind, e, lib] of all) {
    const src = lib?.[e.key] || {};
    if (src.source && ['anime', 'manga'].includes(src.source_kind || 'anime')) { images[e.ref] ??= { file: src.source }; continue; }
    if (pictures.has(e.ref)) continue;
    const base = { id: e.ref, kind, name: e.name, aspect: kind === 'lugar' ? scene.aspect : kind === 'objeto' ? '1:1' : '16:9', refs: [] };
    if (src.source) { images[`original_${e.key}`] ??= { file: src.source }; pictures.set(e.ref, { ...base, kind: 'redibujo', refs: [`original_${e.key}`], prompt: redrawPrompt(e, scene, src.source_kind) }); } else pictures.set(e.ref, { ...base, prompt: { personaje: castPrompt, lugar: placePrompt, objeto: propPrompt }[kind](e, scene) });
  }
  return all.map(([, e]) => e);
}

// «escena» o «escena_2»: siempre la última toma de lo que se nombra.
const lastTake = (id, byScene, byTake) => (byTake.has(id) ? id : byScene.get(id)?.plan.takes.at(-1).id);
const released = (state, s) => !!s && !!state.scenes?.[s.id]?.observed_exit;

/** Hechos que cambian: lo que una escena da por supuesto debe coincidir con cómo terminó la anterior. */
function continuity(scenes, state, add) {
  const last = new Map();
  for (const s of scenes) {
    const { raw } = s, where = { scene: s.id }, waits = new Set(list(raw.after));
    for (const id of waits) if (!scenes.some((x) => x.id === id)) { add('error', 'after', `«${s.id}» espera a «${id}», que no existe`, where); waits.delete(id); }
    if (raw.continue_from) { if (scenes.some((x) => x.id === raw.continue_from)) { /* la toma ya depende del fotograma */ } else add('error', 'continua', `«${s.id}» continúa «${raw.continue_from}», que no existe`, where); }
    const seen = state.scenes?.[s.id]?.observed_exit;
    for (const [fact, value] of Object.entries(raw.entry || {})) {
      const prev = last.get(fact);
      if (!prev) continue;
      if (String(prev.value) !== String(value)) { add('error', 'continuidad', `«${s.id}» empieza con ${fact} = ${value}, pero «${prev.scene}» lo deja en ${prev.value}`, where); continue; }
      // Solo espera si alguien lo cambió y no hay una imagen o un acuerdo que ya lo fije.
      if (prev.changed && !raw.entry_sources?.[fact]) waits.add(prev.scene);
      const real = state.scenes?.[prev.scene]?.observed_exit;
      if (real && fact in real && String(real[fact]) !== String(value)) add('error', 'visto', `En «${prev.scene}» se ve ${fact} = ${real[fact]} y «${s.id}» necesita ${value}: repite el plano o cambia la entrada`, where);
    }
    for (const [fact, value] of Object.entries(raw.exit || {})) {
      const before = raw.entry?.[fact] ?? last.get(fact)?.value;
      if (before === undefined || String(before) !== String(value)) last.set(fact, { value, scene: s.id, changed: true });
      else if (!last.has(fact)) last.set(fact, { value, scene: s.id, changed: false });
    }
    if (seen) for (const [fact, value] of Object.entries(raw.exit || {})) if (fact in seen && String(seen[fact]) !== String(value)) add('aviso', 'final_distinto', `«${s.id}» debía terminar con ${fact} = ${value} y se ve ${seen[fact]}`, where);
    s.waits = [...waits];
  }
}

/** Duración y uniones de un episodio. */
function film(ep, scenes, add) {
  const joins = [];
  for (let i = 1; i < scenes.length; i++) {
    const a = scenes[i - 1], b = scenes[i], x = a.scene.shots.at(-1), y = b.scene.shots[0];
    if (!x || !y) continue;
    const kind = b.raw.continue_from === a.id ? 'continua' : b.raw.transition === 'dissolve' ? 'disolvencia' : 'corte';
    const zx = sizeOf(x.size), zy = sizeOf(y.size), step = zx && zy ? Math.abs(zx.rank - zy.rank) : 0;
    const who = (s, sc) => sc.cast.filter((c) => c.name && `${s.size} ${s.action}`.toUpperCase().includes(c.name.toUpperCase())).map((c) => c.key);
    const A = who(x, a.scene), B = who(y, b.scene), other = !A.some((k) => B.includes(k));
    const ok = kind !== 'corte' || step >= 2 || other;
    if (!ok) add('aviso', 'union', `De «${a.id}» a «${b.id}» se pasa a un encuadre muy parecido de la misma persona: empieza dos tamaños más cerca o más lejos, o con otra cosa`, { scene: b.id, episode: ep.id });
    joins.push({ from: a.id, to: b.id, kind, step, ok });
  }
  const planned = scenes.reduce((a, s) => a + s.scene.ms, 0) - joins.filter((j) => j.kind === 'disolvencia').length * 750;
  const target = ep.target ? Math.round(ep.target * 1000) : null;
  if (target && Math.abs(planned - target) > Math.max(1000, target * 0.03)) add('aviso', 'duracion', `${ep.title || ep.id} suma ${planned / 1000} s y se pidieron ${ep.target}`, { episode: ep.id });
  return { id: ep.id, title: ep.title || '', scenes: scenes.map((s) => s.id), joins, planned_ms: planned, target_ms: target, delta_ms: target ? planned - target : 0 };
}

/** Lo que un episodio deja cambiado y otro posterior necesita. */
function handoffs(films, scenes) {
  const out = [], idx = new Map(films.map((f, i) => [f.id, i]));
  for (const s of scenes) for (const id of [...s.waits, ...list(s.raw.continue_from)]) {
    const p = scenes.find((x) => x.id === id);
    if (p && idx.get(p.episode) < idx.get(s.episode)) out.push({ from: p.episode, to: s.episode, scene: id, needed_by: s.id });
  }
  return out;
}

/** Tandas que pueden rodarse a la vez. */
function waves(takes) {
  const by = new Map(takes.map((t) => [t.id, t])), level = new Map();
  const depth = (id, path = new Set()) => {
    if (level.has(id)) return level.get(id);
    if (path.has(id)) throw new Error(`Las tomas se esperan unas a otras: ${[...path, id].join(' → ')}`);
    const t = by.get(id), d = t?.deps.length ? 1 + Math.max(...t.deps.map((x) => depth(x, new Set(path).add(id)))) : 0;
    level.set(id, d);
    return d;
  };
  const out = [];
  for (const t of takes) (out[depth(t.id)] ??= []).push(t.id);
  return out;
}
