// El Director: de una idea, un guion o una corrección a un proyecto listo para compilar. Lo que escribe se comprueba y se le devuelve para que lo arregle.
import { LOOKS } from './looks.js';
import { SIZES, MOVES, PALETTES, STAGING, TEMPOS, DIRECTIONS } from './gramatica.js';
import { compile } from './episode.js';
import { slug } from './scene.js';
import { writeJson } from './llm.js';

const str = { type: 'string' }, num = { type: 'number' }, bool = { type: 'boolean' };
const obj = (p) => ({ type: 'object', additionalProperties: false, properties: p, required: Object.keys(p) });
const arr = (items) => ({ type: 'array', items });
const one = (keys) => ({ type: 'string', enum: keys });
const who = obj({ key: str, name: str, look: str, voice: str }), fact = arr(obj({ fact: str, value: str }));
export const SCHEMA = obj({
  title: str, brief: str,
  settings: obj({ look: one(LOOKS.map((l) => l.id)), palette: one(['', ...Object.keys(PALETTES)]), tempo: one(Object.keys(TEMPOS)), direction: one(Object.keys(DIRECTIONS)), language: str, aspect: one(['16:9', '9:16', '1:1', '4:3', '3:4', '21:9']) }),
  cast: arr(who), places: arr(obj({ key: str, look: str })), props: arr(obj({ key: str, name: str, look: str })),
  scenes: arr(obj({
    id: str, title: str, action: str, duration: num, place: str, cast: arr(str), props: arr(str), light: str, sound: str, pace: one(['action', 'calm']), transition: one(['cut', 'dissolve']), continue_from: str, entry: fact, exit: fact,
    shots: arr(obj({ from: num, to: num, size: str, move: str, action: str, cut: str, key: bool, sfx: str, lines: arr(obj({ who: str, text: str, sub: str, thought: bool })) })),
  })),
  note: str,
});

export function systemPrompt() {
  const card = (c) => `${c.name} (${c.when}): ${c.en}`;
  return `You are the director of a hand-drawn anime studio. You turn an idea, a script or a correction into a shot list that a video model will film. You answer with one JSON object and nothing else.

LANGUAGE. "title", "brief", scene "title", "sub" and "note" are in the user's language. Everything the video model reads (looks, action, light, sound, sizes, moves, cuts, sfx) is in English. "lines[].text" is in the film language (settings.language, Japanese "ja" unless the user says otherwise); "sub" is its subtitle in the user's language.

STORY. Each scene has one want, one obstacle and one turn that is seen, not explained. Begin with a small thing already moving. End on an image that changes what we knew. Prefer an unexpected place and a specific job or habit over stock settings. Keep what the user fixed exactly; invent only what they left open. Name no artist, studio, film or existing character: describe the technique or design your own.

CAST. "look" is at most 15 words of what tells this person apart at a glance: age, hair, one garment with its colour, one odd detail. State adult ages plainly. "name" is one short upper-case word used the same way in every action. Props that change hands or state go in "props". "key" values are short lower-case ascii identifiers.

SHOTS. Times are seconds inside the scene: first from 0, no gaps, last "to" equal to "duration". Average length by tempo: ${Object.entries(TEMPOS).map(([k, v]) => `${k}${Number.isFinite(v.per) && v.per ? ` ${v.per}s` : v.per ? ' (one shot)' : ''}`).join(', ')}; with auto, action scenes cut every 1.5-2 s and calm ones every 2.5-3.5 s; no shot under 1.2 s. "size" is one of: ${Object.keys(SIZES).join('; ')} (you may add "past NAME" or "on NAME's hands"). "move" is one of: ${MOVES.join('; ')}.
- Neighbouring shots never share a size. At least one bold angle and one moving camera, two of each from five shots up. At most one SIDE-ON, one LOCKED and two very distant shots.
- "action" is 20 to 35 words of visible movement: who, with which part of the body, what it hits or changes, how it ends. Mark one to three shots "key": they are the reason for the scene, stay close or use a bold angle, and may run to 70 words.
- Put people in depth, one near and one far, never side by side in a row. Each movement happens once; the next shot continues from its result. "cut" names the instant the shot ends on, or "".
- In action scenes use quick, hard verbs (snaps, slams, whips, bursts) and no slow ones. After the last blow nobody speaks.
- A line must fit its shot: about 7 Japanese characters or 2.7 words per second plus 0.3 s. One line per shot, on the face of the speaker, never on an opening wide. Many shots need no line at all.
- No fades, black frames, written text, blood or music inside a shot. "sound" lists real sounds of the place; "sfx" one precise noise or "".

CONTINUITY. "light" is one sentence that holds for the whole scene. "entry" and "exit" list the facts that other scenes depend on (who holds what, what is broken, who is hurt) with the same fact names and values throughout. The next scene opens two sizes away from the last shot or on another subject. "transition" is "dissolve" only for memory or a jump in time. "continue_from" is the id of a scene whose last frame this one continues without a cut, or "".

STAGING IDEAS, use when they fit:
${Object.values(STAGING).flat().map(card).join('\n')}

LOOKS. Pick settings.look among these ids: ${LOOKS.map((l) => `${l.id} (${l.name})`).join(', ')}. Pick settings.palette among: ${Object.entries(PALETTES).map(([k, v]) => `${k} (${v.name})`).join(', ')}, or "" for the look's own colours.

"note" tells the user in one or two warm, plain sentences what you decided on your own.`;
}

const facts = (l) => Object.fromEntries((l || []).filter((x) => x.fact).map((x) => [slug(x.fact), x.value]));
/** Del formato en listas del guionista al del proyecto. */
export function toProject(j, base = {}) {
  const map = (l, keep) => Object.fromEntries((l || []).map((x) => { const { key, ...rest } = x, k = slug(key || x.name); return [k, { ...keep?.[k], ...Object.fromEntries(Object.entries(rest).filter(([, v]) => v !== '')) }]; }));
  const settings = { ...base.settings, ...Object.fromEntries(Object.entries(j.settings || {}).filter(([, v]) => v !== '')) };
  if (j.settings?.palette === '') delete settings.palette;
  const prev = new Map((base.scenes || []).map((s) => [s.id, s]));
  return {
    ...base, title: j.title || base.title, brief: j.brief || base.brief, settings,
    cast: map(j.cast, base.cast), places: Object.fromEntries(Object.entries(map(j.places, base.places)).map(([k, v]) => [k, { name: '', ...v }])), props: map((j.props || []).map((p) => ({ ...p, name: p.name?.toUpperCase() })), base.props),
    scenes: (j.scenes || []).map((s) => {
      const id = slug(s.id || s.title), { model, resolution, opening } = prev.get(id) || {};
      return { id, title: s.title, action: s.action, duration: s.duration, place: s.place ? slug(s.place) : undefined, cast: (s.cast || []).map(slug), props: (s.props || []).map(slug), light: s.light, sound: s.sound, pace: s.pace, ...(s.transition === 'dissolve' ? { transition: 'dissolve' } : {}), ...(s.continue_from ? { continue_from: slug(s.continue_from) } : {}), entry: facts(s.entry), exit: facts(s.exit), shots: s.shots, ...(model ? { model } : {}), ...(resolution ? { resolution } : {}), ...(opening ? { opening } : {}) };
    }),
  };
}
/** Del proyecto al formato del guionista, para que corrija sobre lo que hay. */
export function fromProject(p) {
  const list = (m) => Object.entries(m || {}).map(([key, v]) => ({ key, name: v.name || '', look: v.look, voice: v.voice || '' })), pairs = (o) => Object.entries(o || {}).map(([fact, value]) => ({ fact, value: String(value) }));
  const text = (s) => String(s || '').replace(/\{([a-z][a-z0-9_]*)\}/gi, (a, k) => p.shared?.[k] ?? a);
  return { title: p.title || '', brief: p.brief || '', settings: p.settings, cast: list(p.cast), places: list(p.places).map(({ key, look }) => ({ key, look })), props: list(p.props).map(({ key, name, look }) => ({ key, name, look })), scenes: (p.scenes || []).map((s) => ({ ...s, light: text(s.light), action: text(s.action), entry: pairs(s.entry), exit: pairs(s.exit) })) };
}

/** Pide, comprueba y devuelve los fallos hasta tres veces. onStep avisa de cada vuelta. */
export async function direct({ request: ask, project = {}, models, env, signal, seconds, onStep = () => {}, write = writeJson }) {
  const has = project.scenes?.length;
  const want = [ask.trim(), seconds && `Total running time: ${seconds} seconds.`, project.settings?.aspect && !has && `Picture format: ${project.settings.aspect}.`].filter(Boolean).join('\n');
  const messages = [{ role: 'user', content: has ? `CURRENT PROJECT:\n${JSON.stringify(fromProject(project))}\n\nCHANGE REQUESTED BY THE USER:\n${want}\n\nReturn the whole project with that change. Keep every other scene, id, name and design exactly as it is.` : `REQUEST:\n${want}` }];
  let best = null;
  for (let round = 1; round <= 3; round++) {
    onStep({ round, issues: best?.issues.length ?? null });
    const j = await write({ system: systemPrompt(), messages, schema: SCHEMA, env, signal }), next = toProject(j, project);
    const c = compile(next, models), mine = c.issues.filter((i) => !['a_ojo', 'solo_inicio', 'gasto', 'voces', 'planos_cortos', 'formato', 'refs', 'poca_accion', 'idioma', 'refs_formato'].includes(i.code));
    const total = next.scenes.reduce((a, s) => a + (+s.duration || 0), 0);
    if (seconds && Math.abs(total - seconds) > Math.max(1, seconds * 0.05)) mine.push({ level: 'aviso', code: 'duracion', msg: `Las escenas suman ${total} s y se pidieron ${seconds}` });
    const score = mine.reduce((a, i) => a + (i.level === 'error' ? 10 : 1), 0);
    if (!best || score < best.score) best = { project: next, note: j.note || '', issues: mine, score, rounds: round };
    if (!score) break;
    messages.push({ role: 'assistant', content: JSON.stringify(j) }, { role: 'user', content: `The checker found these problems. Fix them and return the whole corrected JSON, leaving the rest as it is:\n${mine.slice(0, 40).map((i) => `- [${i.level}] ${i.scene ? `${i.scene}: ` : ''}${i.msg}`).join('\n')}` });
  }
  return best;
}
