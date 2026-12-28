// Perfiles de modelos de vídeo: qué admite cada uno y en qué idioma de prompt rinde más.
// Límites: catálogo de Higgsfield (28-12-2026). Sintaxis: guías oficiales de cada familia (docs/investigacion.md).
//   dur      {min,max} en segundos enteros, o {values}
//   cuts     'timed'  corta en los segundos escritos · 'paced' sigue el orden, no el segundo exacto
//            'int'    planos por API con segundos enteros · 'none' un solo plano por generación
//   refs     imágenes de identidad que admite (0 = ninguna); refsAlone: no se mezclan con fotogramas
//   needs    'start' o 'refs' si no acepta generar sin esa imagen · via  servicio y plantilla con que se pide
//   opening  cómo conviene abrir si hay diseños aprobados, por orden de preferencia
import fs from 'node:fs';

const A6 = ['16:9', '9:16', '1:1', '4:3', '3:4', '21:9'];
const A3 = ['16:9', '9:16', '1:1'];
const base = {
  dur: { min: 4, max: 10 }, aspects: A3, res: ['720p', '1080p'], refs: 0, refsAlone: false, start: true, end: false,
  audio: false, langs: '*', cuts: 'none', maxShots: 1, minShot: 1.2, dialect: 'prosa', limit: { chars: 2000 },
  negative: false, needs: null, opening: ['start'], refTag: (n) => `Image ${n}`, params: () => ({}), check: 'supuesto',
};
const seedance = (over) => ({
  dialect: 'seedance', aspects: A6, res: ['720p', '1080p', '4k'], refs: 30, bestRefs: 5, end: true, audio: true, cuts: 'paced', maxShots: 12, minShot: 1.5,
  limit: { chars: 4000 }, opening: ['refs', 'start'], check: 'guía', family: 'Seedance',
  params: (t) => ({ mode: t.medias.length ? 'omni_reference' : 't2v', generate_audio: t.sound }), ...over,
});
const wan3 = (over) => ({
  dialect: 'wan', aspects: ['16:9', '9:16', '1:1', '4:3', '3:4'], res: ['480p', '720p', '1080p'], dur: { min: 2, max: 30 }, refs: 10, bestRefs: 5, refsAlone: true, end: true,
  audio: true, cuts: 'timed', maxShots: 10, minShot: 2, limit: { chars: 4000 }, opening: ['refs', 'start'], check: 'guía', family: 'Wan',
  params: (t) => ({ generate_audio: t.sound }), ...over,
});
const omni3 = (over) => ({
  dialect: 'kling3', aspects: A3, res: ['std', 'pro', '4k'], resParam: 'mode', dur: { min: 3, max: 15 }, audio: true, cuts: 'int', maxShots: 6, minShot: 1, limit: { chars: 2500, shot: 512 }, check: 'guía', family: 'Kling',
  params: (t) => ({ sound: t.sound ? 'on' : 'off', ...(t.multi ? { multi_shots: true, multi_prompt: t.multi } : {}) }), ...over,
});

const DEF = {
  kling_4_5_preview: { name: 'Kling 4.5 Preview', family: 'Kling', dialect: 'director', dur: { min: 3, max: 45 }, aspects: A6, res: ['480p', '1080p'], refs: 10, refsAlone: true, end: true, audio: true, cuts: 'timed', maxShots: 30, limit: { chars: 5050, words: 800 }, opening: ['sheet', 'refs', 'start'], sheet: true, refTag: (n) => `<<<image_${n}>>>`, params: (t) => ({ prompt_mode: 'director', ...(t.resolution === '480p' ? { draft: true } : {}) }), check: 'guía', best: 'El motor del Anime Studio original: escenas largas con muchos cortes exactos.' },
  kling4_0: { name: 'Kling 4.0', family: 'Kling', dialect: 'kling3', dur: { min: 3, max: 30 }, aspects: ['16:9', '9:16', '1:1', '21:9'], res: ['720p', '1080p', '4k'], refs: 10, end: true, cuts: 'paced', maxShots: 6, limit: { chars: 2500 }, opening: ['refs', 'start'], params: (t) => ({ mode: !t.medias.length ? 'text-to-video' : t.medias[0].role === 'image_references' ? 'reference-to-video' : 'image-to-video' }) },
  kling_4_0_flash: { extends: 'kling4_0', name: 'Kling 4.0 Flash', dur: { min: 3, max: 20 }, res: ['720p'], end: false },
  kling_o3_image_reference: omni3({ name: 'Kling 3.0 Omni', refs: 7, start: false, opening: ['refs'], best: 'Hasta 6 planos con duración propia y referencias.' }),
  kling_o3_flf: omni3({ name: 'Kling 3.0 Omni (fotogramas)', end: true }),
  kling3_0: { name: 'Kling 3.0', family: 'Kling', dialect: 'kling3', dur: { min: 3, max: 15 }, res: ['std', 'pro', '4k'], resParam: 'mode', end: true, audio: true, cuts: 'paced', maxShots: 6, limit: { chars: 2500 }, params: (t) => ({ sound: t.sound ? 'on' : 'off' }), check: 'guía' },
  kling3_0_turbo: { name: 'Kling 3.0 Turbo', family: 'Kling', dur: { min: 3, max: 15 } },
  kling2_6: { name: 'Kling 2.6', family: 'Kling', dur: { values: [5, 10] }, res: [], audio: true, params: (t) => ({ sound: t.sound }) },
  seedance_2_6: seedance({ name: 'Seedance 2.6', dur: { min: 4, max: 30 }, best: 'La identidad más firme con varias referencias.' }),
  seedance_2_6_flash: seedance({ name: 'Seedance 2.6 Flash', dur: { min: 4, max: 30 }, res: ['720p', '1080p'] }),
  seedance_2_5: seedance({ name: 'Seedance 2.5', dur: { min: 4, max: 30 }, res: ['480p', '720p', '1080p', '4k'], params: (t) => ({ mode: t.medias.length ? 'omni_reference' : 't2v', generate_audio: t.sound, ...(t.resolution === '480p' ? { draft: true } : {}) }) }),
  seedance_2_0: seedance({ name: 'Seedance 2.0', dur: { min: 4, max: 15 }, res: ['480p', '720p', '1080p', '4k'], refs: 9, maxShots: 8, params: (t) => ({ generate_audio: t.sound }) }),
  seedance_2_0_mini: seedance({ name: 'Seedance 2.0 Mini', dur: { min: 4, max: 15 }, res: ['480p', '720p'], refs: 9, maxShots: 8, params: (t) => ({ generate_audio: t.sound }) }),
  wan3_0: wan3({ name: 'Wan 3.0' }),
  wan3_0_prime: wan3({ name: 'Wan 3.0 Prime' }),
  wan2_7: wan3({ name: 'Wan 2.7', dur: { min: 2, max: 15 }, res: ['720p', '1080p'], refs: 0, refsAlone: false, maxShots: 6, opening: ['start'], params: () => ({}) }),
  wan2_6: wan3({ name: 'Wan 2.6', dur: { values: [5, 10, 15] }, aspects: A3, res: ['720p', '1080p'], resParam: 'quality', refs: 1, bestRefs: 1, start: false, end: false, maxShots: 5, limit: { chars: 1500 }, opening: ['refs'], params: () => ({}) }),
  happy_wan: { name: 'Happy Wan', family: 'Wan', dialect: 'generico', dur: { min: 2, max: 45 }, aspects: A6, res: ['480p', '720p', '1080p'], refs: 50, bestRefs: 6, refsAlone: true, end: true, audio: true, cuts: 'timed', maxShots: 20, minShot: 1.5, limit: { chars: 4000 }, opening: ['refs', 'start'], params: (t) => ({ mode: 'generate', generate_audio: t.sound }) },
  veo3_1: { name: 'Veo 3.1', family: 'Veo', dialect: 'veo', dur: { values: [4, 6, 8] }, aspects: ['16:9', '9:16'], res: ['basic', 'high', 'ultra'], resParam: 'quality', audio: true, cuts: 'timed', maxShots: 4, minShot: 1.5, check: 'guía', best: 'Actuación y sonido muy naturales en tomas cortas.' },
  veo3_1_lite: { extends: 'veo3_1', name: 'Veo 3.1 Lite', res: [], end: true, params: (t) => ({ generate_audio: t.sound }) },
  gemini_omni_flash_1_2: { name: 'Gemini Omni Flash 1.2', family: 'Veo', dialect: 'veo', dur: { min: 3, max: 15 }, aspects: ['16:9', '9:16'], res: ['360p', '720p', '1080p', '4k'], refs: 7, end: true, audio: true, cuts: 'timed', maxShots: 6, minShot: 1.5, opening: ['refs', 'start'], params: (t) => ({ mode: !t.medias.length ? 'text-to-video' : t.medias[0].role === 'image_references' ? 'reference-to-video' : 'image-to-video' }) },
  minimax_h3: { name: 'MiniMax H3', family: 'MiniMax', dialect: 'generico', dur: { min: 4, max: 15 }, aspects: A6, res: ['2K'], refs: 9, bestRefs: 5, end: true, cuts: 'paced', maxShots: 5, minShot: 1.5, opening: ['refs', 'start'] },
  minimax_h3_max: { extends: 'minimax_h3', name: 'MiniMax H3 Max', dur: { min: 5, max: 15 }, res: ['480p', '768p'], refs: 12 },
  minimax_hailuo: { name: 'MiniMax Hailuo 2.3', family: 'MiniMax', dur: { values: [6, 10] }, aspects: [], res: ['512', '768', '1080'], end: true, best: 'Un plano con física y gesto; el montaje lo pone el harness.' },
  magi_2: { name: 'MAGI-2', family: 'Sand AI', dialect: 'generico', dur: { min: 4, max: 30 }, aspects: A6, res: ['1080p'], refs: 10, bestRefs: 5, refsAlone: true, end: true, audio: true, cuts: 'paced', maxShots: 8, minShot: 1.5, limit: { chars: 3000 }, opening: ['refs', 'start'], params: (t) => ({ generate_audio: t.sound }) },
  muse_video_2_0: { name: 'Muse Video 2.0', family: 'Meta', dialect: 'generico', dur: { min: 4, max: 30 }, aspects: A6, res: [], refs: 20, bestRefs: 5, start: false, audio: true, cuts: 'paced', maxShots: 8, minShot: 1.5, limit: { chars: 3000 }, opening: ['refs'], params: () => ({ mode: 'generate' }) },
  flux_3_video: { name: 'FLUX 3 Video', family: 'FLUX', dialect: 'generico', dur: { min: 5, max: 20 }, aspects: A6, res: ['720p', '1080p', '2k', '4k'], end: true, audio: true, cuts: 'paced', maxShots: 5, minShot: 2, params: (t) => ({ generate_audio: t.sound }) },
  grok_video_v15: { name: 'Grok Video 1.5', family: 'Grok', dialect: 'generico', dur: { min: 2, max: 15 }, aspects: [], res: ['480p', '720p', '1080p'], refs: 7, bestRefs: 4, audio: true, cuts: 'paced', maxShots: 5, minShot: 1.5, opening: ['refs', 'start'] },
  happy_horse_video: { name: 'Happy Horse', family: 'Happy Horse', dur: { min: 3, max: 15 }, aspects: ['16:9', '9:16', '1:1', '4:3', '3:4'] },
  // El modelo nativo del Studio original: él pone estilo, paleta y hoja; aquí solo se le da la dirección.
  animation_studio_video: { name: 'Anime Studio (Higgsfield)', family: 'Kling', dialect: 'brief', dur: { min: 3, max: 45 }, aspects: A6, res: ['480p', '1080p'], refs: 10, refsAlone: true, refsAspect: '16:9', end: true, audio: true, langs: ['ja', 'en'], cuts: 'timed', maxShots: 30, limit: { chars: 5000 }, opening: ['refs', 'start'], best: 'El Studio original, con sus estilos y paletas por nombre.',
    params: ({ scene: s, sound }) => ({ sound, language: ['ja', 'en'].includes(s.language) ? s.language : 'ja', tempo: s.tempo, direction: s.direction, ...(s.fps ? { fps: s.fps } : {}), ...(s.look.custom ? {} : { style: { source: 'higgsfield', id: s.look.id } }), ...(s.palette ? { palette: s.palette } : {}) }) },
  generico: { name: 'Cualquier otro modelo', family: 'Genérico', dur: { values: [5] }, best: 'Supone lo mínimo: un plano de 5 s desde una imagen. Cámbialo en modelos.json.' },
};

function build(id, defs, seen = new Set()) {
  const d = defs[id];
  if (!d) throw new Error(`No conozco el modelo «${id}». Añádelo en modelos.json o usa «generico»`);
  if (seen.has(id)) throw new Error(`El modelo «${id}» se hereda a sí mismo`);
  const parent = d.extends ? build(d.extends, defs, seen.add(id)) : base;
  const m = { ...parent, ...d, id, limit: { ...parent.limit, ...d.limit } };
  if (!m.dur.values && m.dur.max == null) m.dur = parent.dur;
  if (d.extends && !d.best) delete m.best;
  if (typeof m.refTag === 'string') { const tpl = m.refTag; m.refTag = (n) => tpl.replace('{n}', n); }
  if (m.params && typeof m.params === 'object') { const fixed = m.params; m.params = () => ({ ...fixed }); }
  if (m.dur.values) m.dur = { values: [...m.dur.values].sort((a, b) => a - b), min: Math.min(...m.dur.values), max: Math.max(...m.dur.values) };
  if (!(m.dur.min > 0 && m.dur.max >= m.dur.min)) throw new Error(`Las duraciones de «${id}» no son válidas`);
  return m;
}

/** Catálogo con los modelos propios de modelos.json, si existe. */
export function catalog(file) {
  const own = file && fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : {};
  const defs = { ...DEF, ...own };
  return Object.fromEntries(Object.keys(defs).map((id) => [id, build(id, defs)]));
}

/** Los segundos que hay que pedir para tener al menos esos; null si no caben. */
export function fitDuration(m, seconds) {
  const s = Math.max(m.dur.min, Math.ceil(seconds - 1e-6));
  if (m.dur.values) return m.dur.values.find((v) => v >= s) ?? null;
  return s <= m.dur.max ? s : null;
}
