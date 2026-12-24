// Cualquier API compatible con OpenAI: Ollama y LM Studio en local, OpenRouter, etc.
import { sse, request, KEEP_IMAGES } from './http.js';
import { safeModel } from './proc.js';

const root = (cfg) => {
  let u;
  try { u = new URL(cfg.baseUrl); } catch { throw new Error('La dirección del servidor no es válida'); }
  const local = /^(localhost|127\.0\.0\.1|\[::1\])$/.test(u.hostname);
  if (u.protocol !== 'https:' && !local) throw new Error('El servidor debe usar https (salvo en este mismo PC)');
  return u.href.replace(/\/+$/, '');
};
const auth = (key) => (key ? { Authorization: `Bearer ${key}` } : {});

export async function status({ cfg, key }) {
  const r = await (await request(`${root(cfg)}/models`, { headers: auth(key), signal: AbortSignal.timeout(15000) }, 'Servidor')).json();
  const models = (r.data || []).filter((m) => !m.supported_parameters || m.supported_parameters.includes('tools'))
    .map((m) => ({ id: m.id, name: m.name || m.id, vision: m.architecture ? (m.architecture.input_modalities || []).includes('image') : /(vl|vision|llava|gemma-?[34]|qwen3\.|minicpm)/i.test(m.id), free: /:free$/.test(m.id), efforts: m.reasoning?.supported_efforts || [] }))
    .sort((a, b) => b.free - a.free || a.id.localeCompare(b.id));
  return { ok: true, detail: models.length === 1 ? '1 modelo' : `${models.length} modelos`, models };
}

export async function create({ cfg, key, tools }) {
  const url = `${root(cfg)}/chat/completions`;
  const { hostname, port, origin } = new URL(url);
  const ollama = port === '11434';
  // Cada servidor pide a su manera que el modelo piense poco. Al que no lo entienda se le deja de pedir.
  let extra = {};
  if (/(^|\.)openrouter\.ai$/.test(hostname)) {
    const effort = cfg.quick ? 'low' : cfg.effort;
    extra = { ...(effort ? { reasoning: { effort } } : {}), ...(cfg.quick ? { provider: { sort: 'latency' } } : {}) };
  } else if (ollama && cfg.quick) extra = { reasoning_effort: 'none' };
  const messages = [];
  const img = (b) => ({ type: 'image_url', image_url: { url: `data:image/jpeg;base64,${b.toString('base64')}` } });
  const prune = () => {
    let n = 0;
    for (let i = messages.length - 1; i >= 0; i--) {
      const m = messages[i];
      if (Array.isArray(m.content)) m.content = m.content.map((p) => (p.type === 'image_url' && ++n > KEEP_IMAGES ? { type: 'text', text: '(captura antigua omitida)' } : p));
    }
  };
  return {
    coords: 'px',
    vision: !!cfg.vision,
    /** Ollama carga el modelo en memoria con una petición vacía, y así no espera la primera orden. */
    async warm() {
      if (ollama && cfg.model) await request(`${origin}/api/generate`, { body: { model: safeModel(cfg.model), keep_alive: '30m' }, retries: 0, signal: AbortSignal.timeout(120000) }, 'Ollama');
    },
    async run({ text, image }, h) {
      const mark = messages.length;
      let acts = 0;
      messages.push({ role: 'user', content: image ? [{ type: 'text', text }, img(image)] : text });
      try {
        for (;;) {
          prune();
          const ask = () => request(url, {
            signal: h.signal,
            headers: auth(key),
            body: { model: safeModel(cfg.model), stream: true, messages: [{ role: 'system', content: this.system }, ...messages], tools: tools.map((t) => ({ type: 'function', function: t })), ...extra },
          }, 'Servidor');
          const res = await ask().catch((e) => {
            if (e.status !== 400 || !Object.keys(extra).length) throw e;
            extra = {};
            return ask();
          });
          let content = '';
          const calls = [];
          for await (const ev of sse(res)) {
            if (ev.error) throw new Error(ev.error.message || 'El servidor devolvió un error');
            const d = ev.choices?.[0]?.delta;
            if (d?.content) { content += d.content; h.onText(d.content); }
            for (const c of d?.tool_calls || []) {
              const i = c.index ?? calls.length;
              calls[i] ??= { id: c.id || `call_${messages.length}_${i}`, type: 'function', function: { name: '', arguments: '' } };
              if (c.function?.name) calls[i].function.name = c.function.name;
              if (c.function?.arguments) {
                calls[i].function.arguments += c.function.arguments;
                if (i === 0 && calls[0].function.name === 'act') h.onAct?.(acts + 1, c.function.arguments);
              }
            }
          }
          const list = calls.filter(Boolean);
          messages.push({ role: 'assistant', content: content || null, ...(list.length ? { tool_calls: list } : {}) });
          if (!list.length) return;
          const images = [];
          let final;
          acts += list.filter((c) => c.function.name === 'act').length;
          for (const c of list) {
            let r;
            try { r = await h.callTool(c.function.name, JSON.parse(c.function.arguments || '{}')); } catch { r = { text: 'ERROR: los argumentos no son JSON válido' }; }
            messages.push({ role: 'tool', tool_call_id: c.id, content: r.text });
            if (r.image) images.push(img(r.image));
            final ||= r.final;
          }
          if (final) { messages.push({ role: 'assistant', content: final }); return; }
          if (images.length) messages.push({ role: 'user', content: [{ type: 'text', text: 'Captura solicitada:' }, ...images] });
          if (h.signal.aborted) return;
        }
      } catch (e) {
        messages.length = mark;
        throw e;
      }
    },
  };
}
