// La misma escena, escrita en el idioma que mejor entiende cada familia de modelos.
import { PALETTES } from './gramatica.js';
import { r2, wordCount } from './scene.js';

export const LANG = { ja: 'Japanese', en: 'English', es: 'Spanish', ko: 'Korean', zh: 'Chinese', fr: 'French', pt: 'Portuguese', de: 'German', it: 'Italian' };
const t = (n) => String(r2(n));
const clock = (n) => { const s = Math.max(0, n); return `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(Math.round(s % 60)).padStart(2, '0')}`; };
const cap = (s) => (s ? s[0].toUpperCase() + s.slice(1) : s);
// Frase completa: mayúscula al principio y punto al final.
const dot = (s) => { const x = cap(String(s || '').trim()); return !x || /[.!?…」]$/.test(x) ? x : `${x}.`; };
const tail = (s) => String(s || '').trim().replace(/[.\s]+$/, '');
const join = (...p) => p.flat().filter(Boolean).join(' ');
const paragraphs = (...p) => p.flat().filter(Boolean).join('\n\n');

/** Recorta por frases enteras: antes una idea menos que una idea a medias. */
export function clip(text, max) {
  if (wordCount(text) <= max) return text;
  const parts = String(text).split(/(?<=[,;.])\s+/);
  let out = '';
  for (const p of parts) { if (wordCount(`${out} ${p}`) > max) break; out = `${out} ${p}`.trim(); }
  if (!out) out = String(text).split(/\s+/).slice(0, max).join(' ').replace(/(\s+(a|an|the|of|at|in|on|with|and|to|from|by|for|its|his|her|their|as|that|while))+$/i, '');
  return out.replace(/[,;.\s]+$/, '');
}

// Cuánto se aprieta cada bloque cuando el prompt no cabe. Los planos son lo último que se toca.
const FIT = [
  { look: 60, cast: 30, props: true, hex: true, shot: 999 }, { look: 45, cast: 20, props: true, hex: false, shot: 999 },
  { look: 34, cast: 15, props: true, hex: false, shot: 60 }, { look: 24, cast: 12, props: false, hex: false, shot: 36 },
  { look: 16, cast: 9, props: false, hex: false, shot: 24 }, { look: 10, cast: 7, props: false, hex: false, shot: 15 },
  { look: 8, cast: 5, props: false, hex: false, shot: 10 },
];

function kit(take, scene, model, level) {
  const F = FIT[level], look = scene.look, pal = scene.palette && PALETTES[scene.palette];
  const medium = look.medium || 'hand-drawn 2D anime';
  const tag = (e) => take.refs.find((r) => r.key === e.key)?.tag;
  const bans = [...new Set([...scene.bans, ...(look.fx ? [] : ['glow', 'lens flare', 'flash frames'])])];
  const who = scene.cast.filter((c) => take.cast.includes(c.key));
  return {
    F, medium, bans, tag, who, lang: LANG[scene.language] || scene.language,
    look: clip(look.look, F.look), palette: pal ? `Palette: ${pal.en}${F.hex ? ` (${pal.colors.join(', ')})` : ''}` : '',
    cast: who.map((c) => ({ ...c, look: clip(c.look, F.cast), voice: F.cast >= 12 ? c.voice : '' })),
    props: F.props ? scene.props.filter((p) => take.props.includes(p.key)) : [],
    place: scene.place ? clip(scene.place.look, F.look) : '', light: dot(scene.light),
    action: (s) => dot(clip(s.action, F.shot)), kind: { fight: 'fight', romance: 'romance', family: 'family', thriller: 'thriller' }[scene.direction] || (scene.pace === 'action' ? 'action' : 'drama'),
    frame: (s) => `${s.size}, ${s.move || 'LOCKED'}`,
    // En prosa el encuadre va en minúsculas, pero los nombres propios no se tocan.
    camera: (s) => {
      let x = `${s.size}, ${s.move && s.move !== 'LOCKED' ? s.move : 'locked camera'}`.toLowerCase();
      for (const e of [...scene.cast, ...scene.props]) if (e.name) x = x.replaceAll(e.name.toLowerCase(), e.name);
      return cap(x);
    },
    seen: (s) => { const x = `${s.size} ${s.action} ${s.lines.map((l) => l.who).join(' ')}`.toUpperCase(); return who.filter((c) => x.includes(c.name.toUpperCase())); },
    has: take.shots.some((s) => s.lines.length),
  };
}
const sfxOf = (scene, take) => [scene.sound, ...take.shots.map((s) => s.sfx)].filter(Boolean).map((x) => x.replace(/[.\s]+$/, '')).join(', ');
const quote = (l, lang) => (lang === 'Japanese' ? `「${l.text}」` : `"${l.text}"`);

// ——— Kling 4.5 y Anime Studio: bloques con nombre y planos con segundos exactos.
function director(take, scene, model, level) {
  const k = kit(take, scene, model, level), sheet = take.opening === 'sheet', one = take.shots.length === 1, N = t(take.request);
  const start = take.opening === 'start' || take.opening === 'continue';
  const names = k.cast.map((c) => c.name).join(' and ');
  const head = {
    sheet: `REFERENCE SHEET. Frame one is a production sheet, not film: ${scene.sheetMap ? tail(scene.sheetMap) : `${names ? `${names} drawn from several sides, beside ` : ''}the empty place`}. It is silent. Hard cut at once to the film in full frame; the sheet and its panels never return.${scene.sheetElsewhere ? " The film does not happen in the sheet's setting." : ''}`,
    refs: take.refs.length ? `REFERENCES. ${take.refs.map((r) => `${r.tag} is ${r.name || 'the place'}`).join(', ')}. Keep every design exactly.` : '',
    start: 'START FRAME. The first frame is the opening picture of this shot and it comes alive.',
    continue: 'START FRAME. The first frame is the last frame of the previous shot. The movement goes on without a cut.',
  }[take.opening] || '';
  const thought = take.shots.some((s) => s.lines.some((l) => l.thought));
  const shots = take.shots.map((s, i) => {
    const pre = i === 0 ? (sheet ? 'Hard cut from the sheet straight into ' : start ? 'No cut, the first frame moves: ' : '') : '';
    const say = s.lines.map((l) => `${l.who.toUpperCase()}${l.thought ? ' (thought)' : ''}: ${quote(l, k.lang)}`);
    return join(`${s.n} (${t(s.from)}-${t(s.to)}s) ${pre}${k.frame(s)}: ${k.action(s)}`, s.cut && dot(`Cut on ${s.cut.replace(/^on /i, '')}`), say);
  });
  return paragraphs(
    !take.sound ? 'SOUND. Silent clip.' : `SOUND. No music, score or singing at any moment, only speech, breath and real sounds${sfxOf(scene, take) ? `: ${sfxOf(scene, take)}` : ''}.`,
    head,
    `${N}-second ${k.medium} film, ${k.kind} scene. ${dot(scene.action)}${k.place ? ` Place: ${tail(k.place)}.` : ''}`,
    join('CHARACTERS.', k.cast.map((c) => `${c.name}: ${tail(c.look)}${c.voice ? `, ${tail(c.voice)}` : ''}.`), k.props.map((p) => `${p.name}: ${clip(p.look, 14)}.`), scene.damage && 'Damage stays once done. No blood.', scene.alone && 'Nobody else appears.'),
    one ? `ONE SHOT. One continuous take from 0 to ${N} seconds, no cuts. ${k.light}`
      : `EDITING. ${take.shots.length} shots, hard cuts at the written times. Each cut carries the last movement into a new angle; nothing repeats, fades or goes black. Screen direction holds until a turn is seen. ${k.light}`,
    join(`LOOK. ${cap(k.medium)}${sheet || take.opening === 'refs' ? ', keeping the approved designs' : start ? ', same drawing and colours as the first frame' : ''}: ${tail(k.look)}.`, dot(k.palette), 'No text or subtitles.', k.bans.length && `No ${k.bans.join(', no ')}.`),
    `SHOTS.\n${shots.join('\n')}`,
    k.has ? `TALK. Only the written lines, in ${k.lang}, each from its named character with moving lips${thought ? '; (thought) lines keep the lips closed' : ''}.` : 'TALK. Nobody speaks.',
  );
}

const refsLine = (take, verb = 'is') => take.refs.map((r) => `${r.tag} ${verb} ${r.name || 'the place'}`).join(', ');
const named = (k, who = k.cast) => who.map((c) => `${c.name}${k.tag(c) ? ` (${k.tag(c)})` : ''}: ${tail(c.look)}.`);
const opener = (take) => ({ start: 'Start exactly on the given first frame and bring it to life.', continue: 'Start on the given first frame and continue its movement without a cut.' }[take.opening] || '');

// ——— Seedance: «Shot N» en orden, sin segundos (los sigue mal). {voz} <sonido> (música).
function seedance(take, scene, model, level) {
  const k = kit(take, scene, model, level);
  const beat = (s) => (s.to - s.from <= 1.6 ? 'quick beat' : s.to - s.from >= 4 ? 'held shot' : '');
  const shots = take.shots.map((s, i) => join(`Shot ${s.n}: ${i ? 'Hard cut. ' : ''}${k.camera(s)}${beat(s) ? `, ${beat(s)}` : ''}. ${k.action(s)}`,
    s.lines.map((l) => `${l.who.toUpperCase()} ${l.thought ? 'thinks, lips closed,' : 'says'} in ${k.lang} {${l.text}}`), s.sfx && `<${s.sfx}>`));
  return paragraphs(
    join(`${cap(k.medium)} style, ${k.kind} scene, about ${t(take.request)} seconds.`, dot(k.look), dot(k.palette), opener(take)),
    join(take.refs.length && `${dot(refsLine(take))} Keep faces, hair, clothes and colours exactly as in the images.`, named(k), k.props.map((p) => dot(`${p.name}${k.tag(p) ? ` (${k.tag(p)})` : ''}: ${clip(p.look, 14)}`))),
    join(dot(scene.action), k.place && dot(`Setting${scene.place && k.tag(scene.place) ? ` (${k.tag(scene.place)})` : ''}: ${k.place}`), k.light),
    shots.join('\n'),
    join(take.sound ? `${scene.sound ? `<${scene.sound}>` : ''} Only voices and real sounds, no background music.` : 'No sound.', scene.alone && 'No other characters.', `Keep it subtitle-free, with no text or logo on screen. Avoid ${[...k.bans, 'live-action look'].join(', ')}.`),
  );
}

// ——— Wan: descripción general + número de plano + tiempo + contenido, y lista negativa al final.
function wan(take, scene, model, level) {
  const k = kit(take, scene, model, level), one = take.shots.length === 1;
  const say = (l) => (l.thought ? `Voiceover: "${l.text}"` : `${l.who.toUpperCase()} says in ${k.lang}: "${l.text}" Lip sync.`);
  return paragraphs(
    join(`${cap(k.medium)}, ${k.kind} scene.`, dot(scene.action), k.place && `Setting: ${tail(k.place)}.`, k.light, dot(k.look), dot(k.palette), opener(take)),
    join(take.refs.length && dot(refsLine(take)), named(k), k.props.map((p) => `${p.name}: ${clip(p.look, 14)}.`)),
    one ? join('Generate single shot.', `${k.camera(take.shots[0])}. ${k.action(take.shots[0])}`, take.shots[0].lines.map(say))
      : take.shots.map((s, i) => join(`Shot ${s.n} [${t(s.from)}-${t(s.to)}s] ${i ? 'Hard cut. ' : ''}${k.camera(s)}. ${k.action(s)}`, s.lines.map(say))).join('\n'),
    join(take.sound ? `No BGM, generate only ambient and action sounds${sfxOf(scene, take) ? `: ${sfxOf(scene, take)}` : ''}.` : '', !k.has && 'No dialogue.'),
    `Negative prompt list: no subtitles, no text, no watermark, no live-action footage, no 3D render${scene.alone ? ', no extra characters' : ''}${k.bans.map((b) => `, no ${b}`).join('')}.`,
  );
}

// ——— Kling 3/4: prompt maestro y planos etiquetados con su duración.
function kling3(take, scene, model, level) {
  const k = kit(take, scene, model, level);
  const say = (l) => `[${l.who.toUpperCase()}${l.thought ? ', inner voice, lips closed' : scene.cast.find((c) => c.name.toUpperCase() === l.who.toUpperCase())?.voice ? `, ${scene.cast.find((c) => c.name.toUpperCase() === l.who.toUpperCase()).voice}` : ''}]: "${l.text}"`;
  const body = (s) => join(`${k.camera(s)}. ${k.action(s)}`, s.lines.map(say), s.sfx && dot(cap(s.sfx)));
  const master = join(`${cap(k.medium)}.`, dot(k.look), dot(k.palette), dot(scene.action), k.place && `Setting: ${tail(k.place)}.`, k.light, opener(take), take.refs.length && dot(refsLine(take)), named(k),
    scene.alone && 'Nobody else appears.', take.sound && join('No music, only voices and real sounds.', dot(cap(scene.sound))), k.has && `Dialogue in ${k.lang}.`, `No subtitles, no text, no ${k.bans.join(', no ')}.`);
  if (model.cuts === 'int') {
    // La API recibe cada plano aparte: la identidad y el dibujo se repiten en todos.
    // Si no cabe, primero se acorta el dibujo, luego el reparto (ya va en las imágenes) y la luz; la acción, solo al final.
    const max = model.limit.shot ?? 2000;
    const one = (s) => {
      const line = (look, cast, light, act) => join(`${k.camera(s)}. ${dot(clip(s.action, act))}`, s.lines.map(say), s.sfx && act > 40 && dot(s.sfx),
        k.seen(s).map((c) => `${c.name}${k.tag(c) ? ` (${k.tag(c)})` : ''}${cast ? `: ${clip(c.look, cast)}` : ''}.`), light && dot(clip(scene.light, light)), `${cap(k.medium)}${look ? `, ${clip(scene.look.look, look)}` : ''}.`);
      const tries = [[18, 30, 30, 999], [10, 15, 14, 999], [6, 10, 8, 999], [0, 7, 6, 999], [0, 4, 0, 999], [0, 0, 0, 999], [0, 0, 0, 45], [0, 0, 0, 30], [0, 0, 0, 18]];
      return tries.map((x) => line(...x)).find((x) => x.length <= max) ?? line(...tries.at(-1));
    };
    return { prompt: master, multi: take.shots.length > 1 ? take.shots.map((s) => ({ prompt: one(s), duration: Math.round(s.to - s.from) })) : null };
  }
  return paragraphs(`Master prompt: ${master}`, take.shots.length > 1 ? take.shots.map((s) => `Multi shot prompt ${s.n}: ${body(s)} (Duration: ${t(s.to - s.from)} seconds)`).join('\n') : body(take.shots[0]));
}

// ——— Veo y Gemini Omni: marcas [00:00-00:02], sonido en frases sueltas y todo dicho en positivo.
function veo(take, scene, model, level) {
  const k = kit(take, scene, model, level), one = take.shots.length === 1;
  const say = (l) => (l.thought ? `Voiceover, lips closed, ${l.who.toUpperCase()} thinks in ${k.lang}: "${l.text}"` : `${l.who.toUpperCase()} says in ${k.lang}, "${l.text}"`);
  // Las marcas van en segundos enteros: se ajustan al tramo más parecido sin pisarse.
  let prev = 0;
  const marks = take.shots.map((s, i) => { const from = prev; prev = i === take.shots.length - 1 ? Math.round(take.request) : Math.max(from + 1, Math.round(s.to)); return `[${clock(from)}-${clock(prev)}]`; });
  return paragraphs(
    join(`A ${k.kind} scene in a ${k.medium} style, drawn frame by frame:`, dot(k.look), dot(k.palette)),
    join(take.refs.length && `Using the provided images for ${take.refs.map((r) => r.name || 'the setting').join(', ')}.`, opener(take), named(k), k.place && `Setting: ${tail(k.place)}.`, k.light),
    take.shots.map((s, i) => join(one ? '' : marks[i], `${k.camera(s)}. ${k.action(s)}`, s.lines.map(say), s.sfx && dot(`SFX: ${s.sfx}`))).join('\n'),
    join(take.sound && scene.sound && dot(`Ambient noise: ${scene.sound}`), take.sound && 'The soundtrack is only natural sound and voices.', scene.alone && k.cast.length && `Only ${k.cast.map((c) => c.name).join(' and ')} ${k.cast.length > 1 ? 'are' : 'is'} present.`, 'A clean picture free of lettering, flat hand-painted light.'),
  );
}

// ——— Un solo plano por generación: sujeto, acción por tiempos, cámara, luz y dibujo, en prosa.
function prosa(take, scene, model, level) {
  const k = kit(take, scene, model, level), s = take.shots[0];
  return join(
    `${cap(k.medium)}. ${k.camera(s)}.`, opener(take), k.action(s), take.opening !== 'start' && take.opening !== 'continue' ? named(k) : 'Every character keeps the exact design of the first frame.',
    take.request - (take.windows[0][1] - take.windows[0][0]) / 1000 > 1 && 'The action happens at once in the first seconds; then only hair, cloth and air keep moving.',
    k.place && take.opening === 'text' && `Setting: ${tail(k.place)}.`, k.light, dot(k.look), dot(k.palette), 'One continuous take, no cuts.',
    take.sound && join(s.lines.map((l) => `${l.who.toUpperCase()} says in ${k.lang}: "${l.text}"`), sfxOf(scene, take) && dot(`Sound: ${sfxOf(scene, take)}`), 'No music.'),
    !take.sound && s.lines.length && !s.lines[0].thought && `${s.lines[0].who.toUpperCase()} is speaking, mouth moving naturally.`,
    `No text, no subtitles, no ${k.bans.join(', no ')}.`,
  );
}

// ——— Sin guía propia: planos numerados con tiempo, que es lo que más modelos entienden.
function generico(take, scene, model, level) {
  const k = kit(take, scene, model, level);
  if (take.shots.length === 1) return prosa(take, scene, model, level);
  return paragraphs(
    join(`${cap(k.medium)}, ${k.kind} scene, ${t(take.request)} seconds, ${take.shots.length} shots with hard cuts.`, dot(k.look), dot(k.palette), opener(take)),
    join(take.refs.length && dot(refsLine(take)), named(k), k.props.map((p) => `${p.name}: ${clip(p.look, 14)}.`), k.place && `Setting: ${tail(k.place)}.`, k.light),
    take.shots.map((s) => join(`Shot ${s.n} (${t(s.from)}-${t(s.to)}s), ${k.camera(s)}: ${k.action(s)}`, s.lines.map((l) => `${l.who.toUpperCase()} ${l.thought ? 'thinks' : 'says'} in ${k.lang}: "${l.text}"`))).join('\n'),
    join(take.sound && join('Only voices and real sounds, no music.', dot(cap(sfxOf(scene, take)))), scene.alone && 'Nobody else appears.', `No text, no subtitles, no ${k.bans.join(', no ')}.`),
  );
}

// ——— Anime Studio nativo: estilo y paleta van como parámetros; aquí, solo la dirección.
function brief(take, scene, model, level) {
  const k = kit(take, scene, model, level);
  return paragraphs(
    join(dot(scene.action), k.place && `Place: ${tail(k.place)}.`, k.light, scene.look.custom && dot(`Drawn as: ${k.look}`), opener(take)),
    join(take.refs.length && dot(refsLine(take)), named(k), k.props.map((p) => `${p.name}: ${clip(p.look, 14)}.`), scene.alone && 'Nobody else appears.'),
    take.shots.map((s) => join(`${s.n} (${t(s.from)}-${t(s.to)}s) ${k.frame(s)}: ${k.action(s)}`, s.lines.map((l) => `${l.who.toUpperCase()}${l.thought ? ' (thought)' : ''}: ${quote(l, k.lang)}`))).join('\n'),
    take.sound && sfxOf(scene, take) && dot(`Sounds: ${sfxOf(scene, take)}`),
  );
}

const DIALECTS = { director, brief, seedance, wan, kling3, veo, prosa, generico };

/** Escribe el prompt de una toma y lo aprieta hasta que cabe en el límite del modelo. */
export function write(take, scene, model) {
  const fn = DIALECTS[model.dialect];
  if (!fn) throw new Error(`El dialecto «${model.dialect}» no existe`);
  for (let level = 0; ; level++) {
    const out = fn(take, scene, model, level);
    const r = typeof out === 'string' ? { prompt: out } : out;
    r.prompt = r.prompt.replace(/[ \t]+/g, ' ').replace(/ ([.,;:])/g, '$1').trim();
    const chars = r.prompt.length, words = wordCount(r.prompt);
    const share = model.dialect === 'director' ? r2(wordCount(r.prompt.slice(r.prompt.indexOf('SHOTS.'), r.prompt.indexOf('\n\nTALK.'))) / words) : null;
    const fits = chars <= model.limit.chars && words <= (model.limit.words ?? Infinity) && !(r.multi || []).some((m) => m.prompt.length > (model.limit.shot ?? Infinity));
    if (fits || level === FIT.length - 1) return { ...r, chars, words, share, squeezed: level, fits };
  }
}
