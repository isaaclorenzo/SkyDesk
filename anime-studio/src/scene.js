// La escena neutra: lo que se dirige una vez y luego se adapta a cada modelo. No contiene nada propio de ninguno.
import { getLook } from './looks.js';
import { PALETTES, TEMPOS, DIRECTIONS, shotCount } from './gramatica.js';

const words = (s) => String(s || '').trim().split(/\s+/).filter(Boolean);
export const wordCount = (s) => words(s).length;
export const r2 = (n) => Math.round(n * 100) / 100;
const list = (v) => (v == null ? [] : [].concat(v));
const fail = (m) => { throw new Error(m); };

/** Sustituye {clave} por su texto compartido: las mismas palabras en todas las escenas mantienen el mismo dibujo. */
export function fill(text, shared, where = 'la escena') {
  return String(text ?? '').replace(/\{([a-z][a-z0-9_]*)\}/gi, (_, k) => shared?.[k] ?? fail(`Falta «${k}» en los textos compartidos (${where})`));
}

/** Convierte lo que escribe una persona o una IA en una escena completa y comprobable. */
export function normalize(raw, ctx = {}) {
  const st = { ...ctx.settings, ...raw.settings };
  const pick = (k, d) => raw[k] ?? st[k] ?? d;
  const id = String(raw.id || 'escena');
  if (!/^[a-z][a-z0-9_-]{0,47}$/.test(id)) fail(`El identificador «${id}» debe ir en minúsculas, sin espacios ni acentos`);
  const f = (t) => fill(t, ctx.shared, id);
  // Reparto y lugares de la biblioteca reciben un diseño propio salvo que el proyecto trabaje solo con texto.
  const auto = st.designs !== false;
  const cast = list(raw.cast).map((c) => entity(c, ctx.cast, 'personaje', f, auto));
  const props = list(raw.props).map((c) => entity(c, ctx.props, 'objeto', f));
  const place = raw.place ? entity(raw.place, ctx.places, 'lugar', f, auto, true) : null;
  const shots = list(raw.shots).map((s, i) => ({
    n: i + 1, from: +s.from, to: +s.to, size: String(s.size || '').toUpperCase().trim(), move: String(s.move || '').toUpperCase().trim(),
    action: f(s.action).trim(), cut: f(s.cut || '').trim(), key: !!s.key, sfx: f(s.sfx || '').trim(),
    lines: list(s.lines).map((l) => ({ who: String(l.who || '').trim(), text: String(l.text || '').trim(), thought: !!l.thought, sub: l.sub || '' })),
  }));
  const duration = raw.duration ?? (shots.length ? shots.at(-1).to : null) ?? fail(`«${id}» no dice cuánto dura`);
  const tempo = pick('tempo', 'auto');
  const direction = pick('direction', 'auto');
  if (!TEMPOS[tempo]) fail(`El ritmo «${tempo}» no existe`);
  if (!(direction in DIRECTIONS)) fail(`El género «${direction}» no existe`);
  const palette = pick('palette', null);
  if (palette && !PALETTES[palette]) fail(`La paleta «${palette}» no existe`);
  const pace = raw.pace || (direction === 'fight' ? 'action' : 'calm');
  return {
    id, title: raw.title || '', action: f(raw.action).trim(), duration: r2(+duration), ms: raw.ms ?? Math.round(duration * 1000),
    aspect: pick('aspect', '16:9'), look: getLook(pick('look', 'modern_tv')), palette, tempo, direction, pace, language: pick('language', 'ja'),
    light: f(raw.light || '').trim(), place, cast, props, sound: f(raw.sound || '').trim(), silent: pick('sound_on', true) === false,
    shots, bans: list(raw.bans ?? st.bans).map(String), alone: raw.alone !== false, damage: !!raw.damage,
    start: raw.start || null, continueFrom: raw.continue_from || null, sheet: raw.sheet || null, sheetMap: f(raw.sheet_map || '').trim(), fps: pick('fps', null),
    wanted: shotCount(duration, tempo, pace),
  };
}

function entity(v, lib, kind, f, auto = false, loose = false) {
  if (typeof v !== 'string') return { key: v.key || slug(v.name || kind), name: v.name || '', look: f(v.look).trim(), voice: f(v.voice || '').trim(), ref: v.ref || null };
  if (lib?.[v]) return { key: v, name: lib[v].name ?? v.toUpperCase(), look: f(lib[v].look).trim(), voice: f(lib[v].voice || '').trim(), ref: lib[v].ref ?? (auto ? `diseno_${v}` : null) };
  if (loose) return { key: slug(v), name: '', look: f(v).trim(), voice: '', ref: null };
  return fail(`El ${kind} «${v}» no está en la biblioteca`);
}
export const slug = (s) => String(s).normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 48) || 'x';

/** Reparte una duración entre planos según su peso, en pasos de décima y sin huecos. */
export function layout(duration, weights) {
  const sum = weights.reduce((a, b) => a + b, 0);
  let t = 0, acc = 0;
  return weights.map((w, i) => {
    acc += w;
    const from = t;
    t = i === weights.length - 1 ? duration : Math.round((acc / sum) * duration * 10) / 10;
    return { from, to: t };
  });
}
