// API de Google AI Studio (nivel gratuito incluido).
import { sse, request, KEEP_IMAGES } from './http.js';
import { safeModel } from './proc.js';
import { createTurbo, isLive } from './gemini-turbo.js';

const BASE = 'https://generativelanguage.googleapis.com/v1beta';
const SKIP = /(embedding|tts|image|audio|transcribe|aqa|robotics|deep-research|veo|imagen|lyria|computer-use|omni|banana|antigravity|translate|duplex|genie|decision)/;

// Modelos de relevo: los que antes contestan y casi nunca están saturados. Cada uno tiene su propia cuota gratuita.
export const QUICK = ['gemini-3.1-flash-lite', 'gemini-3.5-flash-lite'];
const TURBO = 'gemini-3.8-live';
const BUSY = new Set([404, 429, 500, 503]);
const SLOW = 3500; // si no ha empezado a contestar, se le pregunta a la vez a otro
const NEAR_OFF = /3\.6-flash|3\.5-flash-lite|3\.1-flash-lite|3-flash-preview|helium/;
const levels = (id) => (!/^gemini-/.test(id) || /^gemini-[12]\./.test(id) || isLive(id) ? [] : [...(NEAR_OFF.test(id) ? ['minimal'] : []), 'low', 'medium', 'high']);
/** Cuánto piensa antes de actuar. Sin decirlo, gemini-3.8-flash piensa con esfuerzo medio en cada paso. */
export function thinking(cfg, id) {
  if (/^gemini-2\.5-flash/.test(id)) return cfg.quick ? { thinkingBudget: 0 } : null;
  const all = levels(id);
  const level = cfg.quick ? all[0] : all.includes(cfg.effort) ? cfg.effort : null;
  return level ? { thinkingLevel: level } : null;
}

export async function status({ key }) {
  if (!key) return { ok: false, detail: 'Falta la clave. Créala gratis en aistudio.google.com/apikey' };
  const r = await (await request(`${BASE}/models?pageSize=1000`, { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000) }, 'Google AI Studio')).json();
  const models = (r.models || []).filter((m) => (m.supportedGenerationMethods || []).some((x) => x === 'generateContent' || (x === 'bidiGenerateContent' && isLive(m.name))) && !SKIP.test(m.name))
    .map((m) => ({ id: m.name.replace('models/', ''), name: m.displayName, vision: !/gemma/.test(m.name) || /gemma-[4-9]/.test(m.name) }))
    .map((m) => ({ ...m, name: m.id === TURBO ? `${m.name} (el más rápido)` : m.name, efforts: levels(m.id) }))
    .sort((a, b) => (b.id === TURBO) - (a.id === TURBO));
  return { ok: true, detail: `${models.length} modelos`, models };
}

export async function create(o) {
  if (!o.key) throw new Error('Falta la clave de Google AI Studio. Añádela en Ajustes.');
  if (!isLive(o.cfg.model)) return createHttp(o);
  const turbo = createTurbo(o);
  let spare; // si la conexión directa no puede (cuota, red), sigue la API de siempre
  const swap = async (e, h) => {
    spare = await createHttp({ ...o, cfg: { ...o.cfg, model: QUICK[0] } });
    spare.system = api.system;
    h?.onNotice?.(`La conexión directa con Gemini no está disponible: sigo con ${QUICK[0]}. (${e.message})`);
    return spare;
  };
  const api = {
    coords: 'norm',
    vision: true,
    get dead() { return !spare && turbo.dead; },
    async warm() { turbo.system = api.system; if (spare) await spare.warm(); else await turbo.warm(); },
    async run(q, h) {
      if (!spare) {
        turbo.system = api.system;
        // Solo se cambia si aún no ha empezado: a medias, la acción ya hecha se repetiría.
        try { await turbo.warm(); } catch (e) { if (h.signal.aborted) return; await swap(e, h); }
      }
      if (spare) { await spare.run(q, h); return; }
      let started = false;
      const watch = { ...h, onText: (t) => { started = true; h.onText(t); }, callTool: (...a) => { started = true; return h.callTool(...a); } };
      try { await turbo.run(q, watch); } catch (e) {
        if (started || h.signal.aborted) throw e;
        await (await swap(e, h)).run(q, h);
      }
    },
    steer: async (t) => (spare ? false : turbo.steer(t)),
    finish: () => { if (!spare) turbo.finish(); },
    dispose: () => turbo.dispose(),
  };
  return api;
}

function createHttp({ cfg, key, tools }) {
  const contents = [];
  const prune = () => {
    let n = 0;
    for (let i = contents.length - 1; i >= 0; i--) {
      if (contents[i].role !== 'user') continue;
      contents[i].parts = contents[i].parts.map((p) => (p.inlineData && ++n > KEEP_IMAGES ? { text: '(captura antigua omitida)' } : p));
    }
  };
  const img = (b) => ({ inlineData: { mimeType: 'image/jpeg', data: b.toString('base64') } });
  const plain = new Set(); // modelos que no aceptan el nivel de razonamiento
  let told = false;
  const tired = new Map(); // modelos saturados o sin cuota, y hasta cuándo no se les pregunta
  const ask = async (id, system, signal) => {
    const t = plain.has(id) ? null : thinking(cfg, id);
    // Las firmas de razonamiento son de cada modelo. Si contesta otro, Google admite este valor en su lugar.
    const history = contents.map((c) => (c.role === 'model' && c.by && c.by !== id ? { role: c.role, parts: c.parts.map((p) => (p.thoughtSignature ? { ...p, thoughtSignature: 'skip_thought_signature_validator' } : p)) } : { role: c.role, parts: c.parts }));
    try {
      return await request(`${BASE}/models/${safeModel(id)}:streamGenerateContent?alt=sse`, {
        signal,
        retries: 0,
        headers: { 'x-goog-api-key': key },
        body: { systemInstruction: { parts: [{ text: system }] }, contents: history, tools: [{ functionDeclarations: tools.map((x) => ({ name: x.name, description: x.description, parameters: x.parameters })) }], ...(t ? { generationConfig: { thinkingConfig: t } } : {}) },
      }, 'Google AI Studio');
    } catch (e) {
      if (!t || e.status !== 400 || !/think/i.test(e.message)) throw e;
      plain.add(id);
      return ask(id, system, signal);
    }
  };
  /** Pregunta al modelo elegido y, si falla por saturación o cuota o tarda demasiado, también a los de relevo. Vale la primera respuesta. */
  const race = (system, h) => new Promise((resolve, reject) => {
    const now = Date.now();
    const all = [...new Set([cfg.model, ...QUICK])];
    const line = [...all.filter((id) => !(tired.get(id) > now)), ...all.filter((id) => tired.get(id) > now)];
    const running = new Map();
    let first;
    let timer;
    let over = false;
    const next = () => {
      clearTimeout(timer);
      const id = line.shift();
      if (!id) { if (!running.size) { over = true; reject(first); } return; }
      const stop = new AbortController();
      running.set(id, stop);
      if (cfg.quick && line.length) timer = setTimeout(next, SLOW);
      ask(id, system, AbortSignal.any([h.signal, stop.signal])).then((res) => {
        if (over) return;
        over = true;
        clearTimeout(timer);
        for (const [k, c] of running) if (k !== id) c.abort();
        if (id !== cfg.model && first && !told) { told = true; h.onNotice?.(`${cfg.model} no está disponible ahora. Contesta ${id}.`); }
        resolve({ id, res });
      }, (e) => {
        running.delete(id);
        if (over) return;
        if (h.signal.aborted || !BUSY.has(e.status)) { over = true; clearTimeout(timer); for (const c of running.values()) c.abort(); reject(e); return; }
        first ||= e;
        tired.set(id, Date.now() + (e.status === 429 ? 60e3 : 20e3));
        if (!running.size) next();
      });
    };
    next();
  });
  return {
    coords: 'norm',
    vision: cfg.vision !== false,
    /** Deja abierta la conexión segura para que la primera petición no la espere. */
    async warm() { await request(`${BASE}/models/${safeModel(cfg.model)}`, { headers: { 'x-goog-api-key': key }, retries: 0, signal: AbortSignal.timeout(8000) }, 'Google AI Studio').then((r) => r.arrayBuffer()); },
    async run({ text, image }, h) {
      const mark = contents.length;
      contents.push({ role: 'user', parts: [{ text }, ...(image ? [img(image)] : [])] });
      try {
        for (;;) {
          prune();
          const { id, res } = await race(this.system, h);
          const parts = []; // se devuelven tal cual: incluyen las firmas de razonamiento que Gemini exige
          let finish;
          for await (const ev of sse(res)) {
            if (ev.promptFeedback?.blockReason) throw new Error(`Google bloqueó la petición (${ev.promptFeedback.blockReason})`);
            const c = ev.candidates?.[0];
            finish = c?.finishReason || finish;
            for (const p of c?.content?.parts || []) {
              parts.push(p);
              if (p.text && !p.thought) h.onText(p.text);
            }
          }
          if (!parts.length) throw new Error(`Gemini no devolvió respuesta (${finish || 'vacía'})`);
          contents.push({ role: 'model', parts, by: id });
          const calls = parts.filter((p) => p.functionCall);
          if (!calls.length) return;
          const reply = [];
          const images = [];
          let final;
          for (const { functionCall: f } of calls) {
            const r = await h.callTool(f.name, f.args);
            reply.push({ functionResponse: { ...(f.id ? { id: f.id } : {}), name: f.name, response: { [r.isError ? 'error' : 'result']: r.text } } });
            if (r.image) images.push(img(r.image));
            final ||= r.final;
          }
          contents.push({ role: 'user', parts: [...reply, ...images] });
          if (final) { contents.push({ role: 'model', parts: [{ text: final }] }); return; }
          if (h.signal.aborted) return;
        }
      } catch (e) {
        contents.length = mark; // un turno a medias dejaría el historial inválido
        throw e;
      }
    },
  };
}
