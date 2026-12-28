// De una escena a las tomas que hay que pedir a un modelo concreto: cuántas, de cuántos segundos,
// cómo abre cada una, qué se recorta después y qué sonido falta.
import { fitDuration } from './models.js';
import { write } from './dialects.js';
import { r2 } from './scene.js';

const SHEET = 0.5;      // lo que tarda en desaparecer la hoja de referencia
const JOIN = 1.5;       // cada unión de más cuesta como 1,5 s: arriesga la continuidad
const ratio = (a) => { const [w, h] = a.split(':').map(Number); return w / h; };

const height = (r) => ({ '2k': 1440, '4k': 2160 })[String(r).toLowerCase()] ?? (Number(String(r).replace(/p$/i, '')) || null);
/** La calidad pedida o la más cercana. Un borrador nunca se encarece y la gama más alta solo entra si se pide por su nombre. */
export function pickRes(list, want) {
  if (!list.length || list.includes(want)) return list.length ? want : undefined;
  const h = height(want) ?? 1080, sized = list.filter(height);
  if (sized.length === list.length) return sized.reduce((a, b) => (Math.abs(height(b) - h) < Math.abs(height(a) - h) ? b : a));
  const tiers = list.filter((r) => !height(r));
  return tiers[h < 720 ? 0 : Math.min(1, tiers.length - 1)];
}

export function adapt(scene, model, opt = {}) {
  const notes = [];
  const note = (code, msg, level = 'aviso') => { if (!notes.some((n) => n.code === code)) notes.push({ level, code, msg }); };
  const designs = [...scene.cast, ...(scene.place ? [scene.place] : []), ...scene.props].filter((e) => e.ref);
  const mode = chooseOpening(scene, model, designs, opt.opening, note);
  const sound = !!model.audio && !scene.silent && opt.sound !== false;
  const lines = scene.shots.flatMap((s) => s.lines.map((l) => ({ ...l, at: s.from, to: s.to })));
  if (model.langs !== '*' && lines.length && !model.langs.includes(scene.language)) note('idioma', `${model.name} no habla este idioma: dobla las voces aparte`);

  let aspect = scene.aspect;
  if (model.aspects.length && !model.aspects.includes(aspect)) {
    aspect = [...model.aspects].sort((a, b) => Math.abs(Math.log(ratio(a) / ratio(scene.aspect))) - Math.abs(Math.log(ratio(b) / ratio(scene.aspect))))[0];
    note('formato', `${model.name} no da ${scene.aspect}: se pide en ${aspect} y se recorta en el montaje`);
  }
  const resolution = pickRes(model.res, opt.resolution);

  // 1. Un plano más largo que lo que da el modelo se rueda en partes encadenadas por su último fotograma.
  const units = [];
  for (const s of scene.shots) {
    const len = s.to - s.from, max = model.dur.max, parts = Math.ceil(r2(len / max));
    for (let p = 0; p < parts; p++) units.push({ ...s, from: r2(s.from + (len / parts) * p), to: r2(s.from + (len / parts) * (p + 1)), part: p, parts, lines: p ? [] : s.lines });
    if (parts > 1) note('plano_largo', `El plano ${s.n} no cabe en una toma: se encadena en ${parts}`);
  }

  // 2. Agrupar planos en tomas gastando los menos segundos y uniones posibles.
  const headOf = (i) => (mode === 'sheet' && !units[i].part ? SHEET : 0);
  const len = (i, j) => { let n = 0; for (let k = i; k <= j; k++) { const d = units[k].to - units[k].from; n += model.cuts === 'int' ? Math.max(1, Math.ceil(d - 1e-6)) : d; } return n; };
  const buy = (i, j) => {
    if (j > i && (model.cuts === 'none' || j - i + 1 > model.maxShots || units.slice(i + 1, j + 1).some((u) => u.part))) return null;
    return fitDuration(model, len(i, j) + headOf(i)) ?? fitDuration(model, len(i, j));
  };
  const best = [{ cost: 0 }];
  for (let j = 1; j <= units.length; j++) {
    best[j] = { cost: Infinity };
    for (let i = j; i >= 1; i--) {
      const sec = buy(i - 1, j - 1);
      if (sec == null) continue;
      const cost = best[i - 1].cost + sec + JOIN;
      if (cost < best[j].cost - 1e-9) best[j] = { cost, from: i - 1, sec };
    }
  }
  const groups = [];
  for (let j = units.length; j > 0; j = best[j].from) {
    if (best[j].from == null) throw new Error(`${model.name} no puede rodar «${scene.id}»`);
    groups.unshift({ units: units.slice(best[j].from, j), request: best[j].sec, start: best[j].from });
  }

  // 3. Escribir cada toma.
  const takes = groups.map((g, i) => {
    const id = groups.length === 1 ? scene.id : `${scene.id}_${i + 1}`;
    const prevId = i ? `${scene.id}_${i}` : scene.continueFrom;
    const chained = g.units[0].part > 0 || (i === 0 && scene.continueFrom);
    let opening = chained && model.start ? 'continue' : i === 0 && scene.start && model.start ? 'start' : mode;
    if (chained && !model.start) note('encadenar', `${model.name} no acepta un primer fotograma: la continuación puede dar un salto`);
    const text = g.units.map((u) => `${u.action} ${u.lines.map((l) => l.who).join(' ')}`).join(' ').toUpperCase();
    const inside = (e) => e.name && text.includes(e.name.toUpperCase());
    const cast = scene.cast.filter(inside);
    const who = (cast.length ? cast : scene.cast).map((c) => c.key);
    const props = scene.props.filter(inside).map((p) => p.key);
    const take = { id, scene: scene.id, model: model.id, request: g.request, opening, cast: who, props, refs: [], medias: [], after: chained ? [prevId] : [], sound, aspect, resolution };

    // Tiempos dentro de la toma y tramos útiles después de recortar.
    const base = g.units[0].from, head = opening === 'sheet' && g.request >= len(g.start, g.start + g.units.length - 1) + SHEET ? SHEET : 0;
    let t = 0;
    take.shots = g.units.map((u, n) => {
      const d = u.to - u.from, room = model.cuts === 'int' ? Math.max(1, Math.ceil(d - 1e-6)) : d;
      const from = t; t = r2(t + room + (n === 0 ? head : 0));
      return { ...u, of: u.n, n: n + 1, from, to: t, real: d }; // «of» es su número en la escena; «n», en la toma
    });
    take.windows = model.cuts === 'int' ? take.shots.map((s) => [ms(s.from), ms(s.from + s.real)]) : [[0, ms(g.units.at(-1).to - base)]];
    if (model.cuts === 'none') { const slack = g.request - g.units[0].to + base; if (slack > 0.8 && opening !== 'continue') { const off = ms(Math.min(0.3, slack / 4)); take.windows = [[off, take.windows[0][1] + off]]; } }
    if (model.cuts === 'int') { const extra = g.request - t; if (extra > 0) take.shots.at(-1).to = r2(t + extra); } else take.shots.at(-1).to = g.request;
    take.film = { from: ms(base), to: ms(g.units.at(-1).to) };

    // Imágenes de apertura.
    if (opening === 'refs') {
      const wanted = [...designs.filter((e) => who.includes(e.key)), ...designs.filter((e) => e === scene.place), ...designs.filter((e) => props.includes(e.key))];
      const cap = Math.min(model.refs, model.bestRefs ?? model.refs);
      take.refs = wanted.slice(0, cap).map((e, n) => ({ key: e.key, name: e.name, ref: e.ref, tag: model.refTag(n + 1) }));
      take.medias = take.refs.map((r) => ({ role: 'image_references', ref: r.ref }));
      if (wanted.length > cap) note('refs', `${model.name} rinde mejor con ${cap} referencia${cap > 1 ? 's' : ''}: el resto va descrito con palabras`);
    } else if (opening === 'sheet') take.medias = [{ role: 'start_image', ref: scene.sheet || `hoja_${scene.id}` }];
    else if (opening === 'continue') take.medias = [{ role: 'start_image', ref: `ultimo:${prevId}` }];
    else if (opening === 'start') take.medias = [{ role: 'start_image', ref: i === 0 && scene.start ? scene.start : `clave_${id}` }];
    if (opening === 'start' && !(i === 0 && scene.start)) take.keyframe = `clave_${id}`;

    const w = write(take, scene, model);
    Object.assign(take, { prompt: w.prompt, multi: w.multi || null, chars: w.chars, words: w.words, share: w.share, squeezed: w.squeezed });
    if (!w.fits) note('no_cabe', `El prompt de «${id}» supera el límite de ${model.name}: reparte la escena en dos`, 'error');
    if (w.share != null && take.shots.length > 2 && w.share < 0.3) note('poca_accion', `Los planos son solo el ${Math.round(w.share * 100)} % del prompt: cuenta más qué se mueve en cada uno`);
    if (opening === 'start' && take.shots.length > 1) note('solo_inicio', `${model.name} solo ve el diseño del primer fotograma: quien entre después saldrá de su descripción`);
    if (w.squeezed >= 3) note('apretado', 'Para caber se han recortado descripciones: acorta los planos o elige un modelo con más margen');
    take.params = { ...(aspect && model.aspects.length ? { aspect_ratio: aspect } : {}), duration: g.request, ...(resolution ? { [model.resParam || 'resolution']: resolution } : {}), ...model.params({ ...take, scene }) };
    if (model.negative) take.negative = clipWords(['live-action footage', '3D render', 'text', 'subtitles', 'watermark', 'logo', 'extra fingers', 'deformed faces', ...scene.bans], model.limit.negative || 500);
    take.finish = { cutSheet: opening === 'sheet' };
    return take;
  });

  // 4. Consejos honestos sobre lo que se gana y se pierde.
  const billable = takes.reduce((a, x) => a + x.request, 0);
  const short = model.cuts !== 'none' && scene.shots.filter((s) => s.to - s.from < model.minShot - 1e-6);
  if (short?.length) note('planos_cortos', `${model.name} respeta mal los planos de menos de ${String(model.minShot).replace('.', ',')} s (hay ${short.length})`);
  if (model.cuts === 'paced' && takes.some((x) => x.shots.length > 1)) note('a_ojo', `${model.name} sigue el orden de los planos, no el segundo exacto: mide los cortes antes de montar`);
  if (billable > scene.duration * 1.6) note('gasto', `Se pagan ${billable} s para ${r2(scene.duration)} s de película: con menos planos y más largos sale a cuenta`);
  if (takes.length > 1 && mode === 'text') note('identidad', 'Sin diseños aprobados, cada toma inventará a los personajes: dibuja antes su hoja');
  if (!sound && lines.length && !scene.silent) note('voces', `${model.name} no genera sonido: hay ${lines.length} línea${lines.length > 1 ? 's' : ''} que doblar en el montaje`);
  return { scene: scene.id, model: model.id, opening: mode, takes, notes, billable, ms: ms(scene.duration), audio: { native: sound, cues: lines.map((l) => ({ who: l.who, text: l.text, sub: l.sub, thought: l.thought, at: ms(l.at), to: ms(l.to) })) } };
}
const ms = (s) => Math.round(s * 1000);
const clipWords = (items, max) => items.reduce((a, x) => (`${a}, ${x}`.length > max ? a : a ? `${a}, ${x}` : x), '');

function chooseOpening(scene, model, designs, forced, note) {
  const wide = !model.refsAspect || scene.aspect === model.refsAspect;
  if (!wide && designs.length) note('refs_formato', `Con referencias, ${model.name} solo entrega ${model.refsAspect}: se abre desde un fotograma`);
  const can = { refs: model.refs > 0 && designs.length > 0 && wide, sheet: !!model.sheet && (designs.length > 0 || !!scene.sheet), start: model.start && (designs.length > 0 || !!scene.sheet), text: true };
  if (forced) {
    if (can[forced]) return forced;
    note('apertura', `${model.name} no puede abrir así: se usa la mejor alternativa`);
  }
  if (scene.sheet && can.sheet) return 'sheet';
  // Hay modelos que no arrancan sin una imagen, aunque nadie haya aprobado diseños.
  if (model.needs === 'start') return can.refs && model.opening[0] === 'refs' ? 'refs' : 'start';
  if (model.needs === 'refs' && !can.refs) note('exige_refs', `${model.name} necesita al menos una imagen de referencia: da un diseño a algún personaje`, 'error');
  return model.opening.find((o) => can[o]) || 'text';
}

/** Ordena los modelos por lo bien que encajan con una escena. Es una orientación calculada, no una medida de calidad. */
export function compare(scene, models, opt = {}) {
  return models.map((m) => {
    try {
      const p = adapt(scene, m, opt);
      const has = (c) => p.notes.some((n) => n.code === c);
      const waste = p.billable / scene.duration - 1;
      const fit = 100 - Math.min(40, (p.takes.length - 1) * 5) - Math.min(20, Math.max(0, waste) * 15) - (scene.cast.length && !m.refs ? 10 : 0) - (has('voces') ? 12 : 0) - (has('idioma') ? 10 : 0)
        - (has('a_ojo') ? (scene.pace === 'action' ? 10 : 5) : 0) - (has('planos_cortos') ? 6 : 0) - (has('formato') ? 8 : 0) - (has('apretado') ? 8 : 0) - (has('no_cabe') ? 40 : 0) - (m.check === 'guía' ? 0 : 3);
      return { id: m.id, name: m.name, fit: Math.max(0, Math.round(fit)), takes: p.takes.length, billable: p.billable, opening: p.opening, sound: p.audio.native, check: m.check, notes: p.notes };
    } catch (e) { return { id: m.id, name: m.name, fit: 0, error: e.message }; }
  }).sort((a, b) => b.fit - a.fit || a.billable - b.billable);
}
