// API de Google AI Studio (nivel gratuito incluido).
import { sse, request, KEEP_IMAGES } from './http.js';
import { safeModel } from './proc.js';

const BASE = 'https://generativelanguage.googleapis.com/v1beta';
const SKIP = /(embedding|tts|image|live|audio|transcribe|aqa|robotics|deep-research|veo|imagen|lyria|computer-use)/;

export async function status({ key }) {
  if (!key) return { ok: false, detail: 'Falta la clave. Créala gratis en aistudio.google.com/apikey' };
  const r = await (await request(`${BASE}/models?pageSize=1000`, { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000) }, 'Google AI Studio')).json();
  const models = (r.models || []).filter((m) => m.supportedGenerationMethods?.includes('generateContent') && !SKIP.test(m.name))
    .map((m) => ({ id: m.name.replace('models/', ''), name: m.displayName, vision: !/gemma/.test(m.name) || /gemma-[4-9]/.test(m.name), efforts: [] }));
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
  return {
    coords: 'norm',
    vision: cfg.vision !== false,
    async run({ text, image }, h) {
      const mark = contents.length;
      contents.push({ role: 'user', parts: [{ text }, ...(image ? [img(image)] : [])] });
      try {
        for (;;) {
          prune();
          const res = await request(`${BASE}/models/${safeModel(cfg.model)}:streamGenerateContent?alt=sse`, {
            signal: h.signal,
            headers: { 'x-goog-api-key': key },
            body: { systemInstruction: { parts: [{ text: this.system }] }, contents, tools: [{ functionDeclarations: tools.map((t) => ({ name: t.name, description: t.description, parameters: t.parameters })) }] },
          }, 'Google AI Studio');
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
          for (const { functionCall: f } of calls) {
            const r = await h.callTool(f.name, f.args);
            reply.push({ functionResponse: { ...(f.id ? { id: f.id } : {}), name: f.name, response: { [r.isError ? 'error' : 'result']: r.text } } });
            if (r.image) images.push(img(r.image));
          }
          contents.push({ role: 'user', parts: [...reply, ...images] });
          if (h.signal.aborted) return;
        }
      } catch (e) {
        contents.length = mark; // un turno a medias dejaría el historial inválido
        throw e;
      }
    },
  };
}
