// API de Google AI Studio (nivel gratuito incluido).
import { sse, request, KEEP_IMAGES } from './http.js';
import { safeModel } from './proc.js';

const BASE = 'https://generativelanguage.googleapis.com/v1beta';
const SKIP = /(embedding|tts|image|live|audio|transcribe|aqa|robotics|deep-research|veo|imagen|lyria|computer-use)/;

// Saturados casi nunca, y los que antes contestan.
export const QUICK = ['gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];
const NEAR_OFF = /3\.6-flash|3\.5-flash-lite|3\.1-flash-lite|3-flash-preview|helium/;
const levels = (id) => (!/^gemini-/.test(id) || /^gemini-[12]\./.test(id) ? [] : [...(NEAR_OFF.test(id) ? ['minimal'] : []), 'low', 'medium', 'high']);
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
  const models = (r.models || []).filter((m) => m.supportedGenerationMethods?.includes('generateContent') && !SKIP.test(m.name))
    .map((m) => ({ id: m.name.replace('models/', ''), name: m.displayName, vision: !/gemma/.test(m.name) || /gemma-[4-9]/.test(m.name) })).map((m) => ({ ...m, efforts: levels(m.id) }));
  return { ok: true, detail: `${models.length} modelos`, models };
}

export async function create({ cfg, key, tools }) {
  if (!key) throw new Error('Falta la clave de Google AI Studio. Añádela en Ajustes.');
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
  const ask = async (id, system, h) => {
    const t = plain.has(id) ? null : thinking(cfg, id);
    try {
      return await request(`${BASE}/models/${safeModel(id)}:streamGenerateContent?alt=sse`, {
        signal: h.signal,
        retries: 1,
        headers: { 'x-goog-api-key': key },
        body: { systemInstruction: { parts: [{ text: system }] }, contents, tools: [{ functionDeclarations: tools.map((x) => ({ name: x.name, description: x.description, parameters: x.parameters })) }], ...(t ? { generationConfig: { thinkingConfig: t } } : {}) },
      }, 'Google AI Studio');
    } catch (e) {
      if (!t || e.status !== 400 || !/think/i.test(e.message)) throw e;
      plain.add(id);
      return ask(id, system, h);
    }
  };
  return {
    coords: 'norm',
    vision: cfg.vision !== false,
    async run({ text, image }, h) {
      const mark = contents.length;
      let id = cfg.model;
      contents.push({ role: 'user', parts: [{ text }, ...(image ? [img(image)] : [])] });
      try {
        for (;;) {
          prune();
          let res;
          try { res = await ask(id, this.system, h); } catch (e) {
            // Saturado antes de empezar: este turno lo hace otro modelo. A medias no se cambia, porque el historial lleva firmas del primero.
            const spare = QUICK.find((x) => x !== id);
            if (e.status !== 503 || contents.length > mark + 1 || h.signal.aborted) throw e;
            res = await ask(spare, this.system, h).catch(() => { throw e; });
            h.onNotice?.(`${id} está saturado. Esta vez contesta ${spare}.`);
            id = spare;
          }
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
          contents.push({ role: 'model', parts });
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
