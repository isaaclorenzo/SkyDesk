// Aprender un modelo nuevo leyendo su esquema de entrada (OpenAPI): fal lo publica sin clave; Replicate, con ella.
// El resultado es un perfil en JSON, sin código, que se guarda en modelos.json y se puede retocar a mano.
import { request } from './backends/http.js';

const START = ['start_image_url', 'first_frame_url', 'first_frame_image_url', 'image_url', 'start_image', 'first_frame_image', 'first_frame', 'image', 'input_image', 'init_image'];
const END = ['end_image_url', 'last_frame_url', 'last_frame_image_url', 'tail_image_url', 'end_image', 'last_frame_image', 'last_frame', 'last_image', 'image_end'];
const REFS = ['image_urls', 'reference_image_urls', 'reference_images', 'ref_image_urls', 'reference_image', 'images', 'input_images'];
const AUDIO = ['generate_audio', 'audio', 'enable_audio', 'with_audio', 'sound'];
const uniq = (a) => [...new Set(a)];

/** Una propiedad puede venir como anyOf con null, o con allOf y $ref a un enum aparte. */
function flat(p, all) {
  const parts = [p, ...(p.anyOf || []), ...(p.allOf || []), ...(p.oneOf || [])].flatMap((x) => (x.$ref ? [all[x.$ref.split('/').pop()] || {}] : [x])).filter((x) => x.type !== 'null');
  const get = (k) => parts.find((x) => x[k] !== undefined)?.[k];
  return { type: get('type'), enum: get('enum'), min: get('minimum'), max: get('maximum'), maxLength: get('maxLength'), maxItems: get('maxItems'), items: get('items'), default: p.default ?? get('default'), text: p.description || '', examples: JSON.stringify(p.examples || get('examples') || '') };
}

function family(id) {
  if (/seedance.*(2[._-]?\d|v2)/i.test(id)) return 'seedance_2_0';
  if (/kling.*(o3|v3|3[._-]0|v4)/i.test(id)) return 'kling3_0';
  if (/wan.*(2[._-][67]|v?3)/i.test(id)) return 'wan2_7';
  if (/veo/i.test(id)) return 'veo3_1';
  if (/gemini.*omni/i.test(id)) return 'gemini_omni_flash_1_2';
  return null;
}

export function fromSchema({ id, provider, input, schemas = {} }) {
  const P = Object.fromEntries(Object.entries(input.properties || {}).map(([k, v]) => [k, flat(v, schemas)])), notes = [];
  const pick = (names, ok = () => true) => names.find((n) => P[n] && ok(P[n]));
  const array = (p) => p.type === 'array' || !!p.items;
  const body = {}, m = { name: id.split('/').slice(-3).join(' · '), check: 'supuesto', via: { backend: provider, endpoint: id, input: body } };
  const parent = family(id);
  if (parent) m.extends = parent;

  const prompt = pick(['prompt', 'text_prompt', 'text']);
  if (!prompt) throw new Error(`«${id}» no recibe ningún prompt: no parece un modelo de vídeo por texto`);
  body[prompt] = '{prompt}';
  const chars = P[prompt].maxLength || +(P[prompt].text.match(/max(?:imum)?\s+(\d{3,5})\s+char/i)?.[1] || 0);
  if (chars) m.limit = { chars: Math.min(chars, 5050) };

  // Imágenes
  const start = pick(START, (p) => !array(p)), end = pick(END, (p) => !array(p)), refs = pick(REFS, array);
  m.start = !!start; m.end = !!end;
  if (start) body[start] = '{start}';
  if (end) body[end] = '{end}';
  if (refs) {
    m.refs = P[refs].maxItems || +(P[refs].text.match(/(?:up to|max(?:imum)?(?: of)?)\s+(\d{1,2})/i)?.[1] || 4);
    m.bestRefs = Math.min(5, m.refs);
    body[refs] = '{refs}';
    const tag = `${P[refs].text} ${P[prompt].text}`.match(/(@?\[?image[ _]?)1(\]?)/i);
    if (tag) m.refTag = `${tag[1]}{n}${tag[2]}`;
  } else m.refs = 0;
  const required = input.required || [];
  if (start && required.includes(start)) m.needs = 'start';
  if (refs && required.includes(refs)) m.needs = 'refs';
  m.opening = [refs && 'refs', start && 'start'].filter(Boolean);
  if (!m.opening.length) m.opening = ['text'];

  // Duración: segundos sueltos, texto («8s») o número de fotogramas.
  const dur = pick(['duration', 'duration_seconds', 'seconds', 'video_length', 'length']), frames = pick(['num_frames', 'frames', 'frame_count']);
  if (dur) {
    const p = P[dur], nums = (p.enum || []).map((v) => parseFloat(v)).filter((n) => n >= 1), textual = p.type === 'string' || typeof p.enum?.find((v) => /\d/.test(v)) === 'string';
    if (nums.length) {
      const s = uniq(nums).sort((a, b) => a - b), run = s.every((v, i) => !i || v === s[i - 1] + 1);
      m.dur = run && s.length > 2 ? { min: s[0], max: s.at(-1) } : { values: s };
    } else {
      const t = p.text.match(/(\d+)\s*(?:to|-|–)\s*(\d+)\s*s/i);
      m.dur = { min: Math.max(1, Math.ceil(p.min ?? +(t?.[1] || 4))), max: Math.floor(p.max ?? +(t?.[2] || p.default || 5)) };
    }
    body[dur] = textual ? ((p.enum || [p.default]).some((v) => /\ds$/.test(v)) ? '{duration}s' : '{duration|texto}') : '{duration}';
  } else if (frames) {
    const p = P[frames], rate = pick(['frames_per_second', 'fps', 'frame_rate']), fps = +(P[rate]?.default || p.text.match(/(\d{2})\s*(?:fps|frames per second)/i)?.[1] || 16);
    m.via.fps = fps;
    m.dur = { min: Math.max(1, Math.ceil((p.min ?? fps * 2) / fps)), max: Math.max(1, Math.floor(((p.max ?? p.default ?? fps * 5) - 1) / fps)) };
    body[frames] = '{frames}';
  } else { m.dur = { values: [5] }; notes.push('No deja elegir la duración: he supuesto 5 s. Corrígelo en modelos.json si entrega otra'); }
  const longest = m.dur.max ?? Math.max(...m.dur.values);

  // Formato, resolución y sonido
  const aspect = pick(['aspect_ratio', 'ratio']);
  m.aspects = (P[aspect]?.enum || []).filter((a) => /^\d+:\d+$/.test(a));
  if (m.aspects.length) body[aspect] = '{aspect}';
  const res = pick(['resolution', 'quality', 'size'], (p) => p.enum?.some((v) => /\d{3}|\dk/i.test(v)));
  m.res = (P[res]?.enum || []).filter((v) => /\d{3}|\dk/i.test(v)).map(String);
  if (m.res.length) body[res] = '{resolution}';
  const audio = pick(AUDIO, (p) => p.type === 'boolean');
  if (audio) { m.audio = true; body[audio] = '{sound}'; } else if (parent !== 'wan2_7') m.audio = false;
  if (P.negative_prompt) { m.negative = true; body.negative_prompt = '{negative}'; if (P.negative_prompt.maxLength) m.limit = { ...m.limit, negative: P.negative_prompt.maxLength }; }

  // Varios planos en una toma
  if (P.multi_prompt && array(P.multi_prompt)) {
    const el = flat(P.multi_prompt.items || {}, schemas), one = schemas[P.multi_prompt.items?.$ref?.split('/').pop()] || el;
    Object.assign(m, { cuts: 'int', dialect: 'kling3', maxShots: 6, minShot: 1 });
    m.limit = { ...m.limit, shot: one.properties?.prompt?.maxLength || 512 };
    body[prompt] = '{prompt_solo}';
    body.multi_prompt = one.properties?.duration?.type === 'string' ? '{multi|texto}' : '{multi}';
  } else if (P.multi_shots?.type === 'boolean') {
    // En estos modelos los cortes solo funcionan si además se deja reescribir el prompt.
    body.multi_shots = '{many}';
    if (P.enable_prompt_expansion) body.enable_prompt_expansion = '{many}';
  } else if (!parent) {
    // Solo se le piden varios planos si su propia ficha habla de ello; si no, un plano por toma y el corte lo pone el montaje.
    const knows = longest >= 8 && /\bshot ?[1-9]|multi-?shot|several shots|multiple shots|(?:hard|smash) cut|cut to/i.test(`${P[prompt].text} ${P[prompt].examples}`);
    Object.assign(m, knows ? { dialect: 'generico', cuts: 'paced', maxShots: 4, minShot: 2 } : { dialect: 'prosa', cuts: 'none', maxShots: 1 });
    if (!knows && longest >= 8) notes.push('Su ficha no dice que sepa cortar dentro de un vídeo: se rodará un plano por toma. Si sabe, pon "cuts": "paced", "maxShots": 4 y "dialect": "generico" en modelos.json');
  }
  // Que nadie reescriba la dirección ya cuidada.
  for (const k of ['prompt_optimizer', 'enable_prompt_expansion', 'prompt_enhancer', 'enhance_prompt']) if (P[k]?.type === 'boolean' && !(k in body)) body[k] = false;
  if (P.style?.enum?.includes('anime')) body.style = 'anime';
  if (P.seed) body.seed = '{seed}';
  for (const k of required) if (!(k in body) && P[k].default === undefined) notes.push(`Pide «${k}» y no sé qué poner: añádelo en modelos.json`);
  return { profile: m, notes };
}

/** «fal:proveedor/modelo» o «replicate:dueño/modelo». */
export async function learn(ref, env = process.env) {
  const [provider, id] = ref.includes(':') ? [ref.slice(0, ref.indexOf(':')), ref.slice(ref.indexOf(':') + 1).replace(/^\/+|\/+$/g, '')] : ['fal', ref.replace(/^\/+|\/+$/g, '')];
  if (!/^[\w.-]+(\/[\w.-]+)+$/.test(id)) throw new Error(`«${id}» no es un identificador de modelo`);
  if (provider === 'fal') {
    const j = await (await request(`https://fal.ai/api/openapi/queue/openapi.json?endpoint_id=${encodeURIComponent(id)}`, {}, 'fal')).json();
    const post = Object.values(j.paths || {}).find((p) => p.post)?.post, ref0 = post?.requestBody?.content?.['application/json']?.schema;
    const input = ref0?.$ref ? j.components.schemas[ref0.$ref.split('/').pop()] : ref0;
    if (!input) throw new Error(`fal no publica la entrada de «${id}»`);
    return fromSchema({ id, provider, input, schemas: j.components?.schemas });
  }
  if (provider === 'replicate') {
    if (!env.REPLICATE_API_TOKEN) throw new Error('Replicate solo enseña sus modelos con clave: define REPLICATE_API_TOKEN');
    const j = await (await request(`https://api.replicate.com/v1/models/${id}`, { headers: { Authorization: `Bearer ${env.REPLICATE_API_TOKEN}` } }, 'Replicate')).json();
    const schemas = j.latest_version?.openapi_schema?.components?.schemas;
    if (!schemas?.Input) throw new Error(`Replicate no publica la entrada de «${id}»`);
    return fromSchema({ id, provider, input: schemas.Input, schemas });
  }
  throw new Error(`No sé leer modelos de «${provider}». Vale «fal:…» o «replicate:…»`);
}
export const slugOf = (ref) => ref.replace(/^\w+:/, '').replace(/^fal-ai\//, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '');
