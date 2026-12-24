// Conversación en directo con Gemini: el micrófono y la pantalla le llegan de forma continua (API Live, WebSocket).
import { safeModel } from './proc.js';

const HOST = 'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent';
const explain = ({ code, reason }) => {
  const r = String(reason || '').slice(0, 300);
  if (/quota|rate limit|exhausted/i.test(r)) return `has llegado al límite del plan gratuito de Google. Espera un poco. (${r})`;
  if (/api key|permission|unauth/i.test(r)) return `la clave no es válida o no tiene acceso. (${r})`;
  return r || (code === 1006 ? 'no hay conexión' : `se cerró la conexión (${code})`);
};

export class GeminiLive {
  /** @param {{key:string, model:string, system:string, tools:object[], url?:string, on:{tool,text,user,audio,interrupted,turn}}} o */
  constructor(o) {
    Object.assign(this, { url: HOST }, o);
    this.calls = new Map(); // llamadas en curso, para poder cancelarlas
    this.queue = Promise.resolve();
    this.tries = 0;
  }

  open() {
    return new Promise((resolve, reject) => {
      const ws = new WebSocket(`${this.url}?key=${encodeURIComponent(this.key)}`);
      ws.binaryType = 'arraybuffer';
      let ready = false;
      const timer = setTimeout(() => { reject(new Error('Google AI Studio: no contesta')); ws.close(); }, 15000);
      ws.onopen = () => ws.send(JSON.stringify({ setup: {
        model: `models/${safeModel(this.model)}`,
        generationConfig: { responseModalities: ['AUDIO'] },
        systemInstruction: { parts: [{ text: this.system }] },
        // Bloqueantes: si el usuario habla mientras se actúa, el servidor cancela la llamada en curso.
        tools: [{ functionDeclarations: this.tools.map((t) => ({ name: t.name, description: t.description, parameters: t.parameters, behavior: 'BLOCKING' })) }],
        inputAudioTranscription: {},
        outputAudioTranscription: {},
        contextWindowCompression: { slidingWindow: {} },
        sessionResumption: this.handle ? { handle: this.handle } : {},
      } }));
      ws.onmessage = (e) => {
        let m;
        try { m = JSON.parse(typeof e.data === 'string' ? e.data : new TextDecoder().decode(e.data)); } catch { return; }
        if (m.setupComplete) { ready = true; clearTimeout(timer); this.ws = ws; resolve(this); } else if (ws === this.ws) this.handleMessage(m);
      };
      ws.onerror = () => {}; // siempre llega después un cierre con el motivo
      ws.onclose = (e) => {
        clearTimeout(timer);
        if (!ready) reject(new Error(`Google AI Studio: ${explain(e)}`));
        else if (ws === this.ws) this.lost(e);
      };
    });
  }

  /** Google corta cada conexión al cabo de un rato: se retoma la misma conversación donde estaba. */
  async lost(e) {
    this.ws = null;
    for (const c of this.calls.values()) c.abort();
    this.calls.clear();
    if (this.closed) return;
    try {
      if (++this.tries > 3) throw new Error(`Google AI Studio: ${explain(e)}`);
      await this.open();
      if (this.closed) this.ws?.close(); else this.on.reopened?.();
    } catch (err) { this.error = err; this.closed = true; this.on.lost?.(err); }
  }

  handleMessage(m) {
    const u = m.sessionResumptionUpdate;
    if (u?.resumable && u.newHandle) this.handle = u.newHandle;
    if (m.goAway) { this.leaving = true; this.renew(); }
    for (const id of m.toolCallCancellation?.ids || []) { this.calls.get(id)?.abort(); this.calls.delete(id); }
    for (const f of m.toolCall?.functionCalls || []) this.run(f);
    const c = m.serverContent;
    if (!c) return;
    this.tries = 0;
    if (c.interrupted) this.on.interrupted();
    if (c.inputTranscription?.text) this.on.user(c.inputTranscription.text);
    if (c.outputTranscription?.text) this.on.text(c.outputTranscription.text);
    for (const p of c.modelTurn?.parts || []) if (p.inlineData?.mimeType?.startsWith('audio/')) this.on.audio(p.inlineData.data, Number(/rate=(\d+)/.exec(p.inlineData.mimeType)?.[1]) || 24000);
    if (c.generationComplete) this.on.generated?.();
    if (c.turnComplete) { this.on.turn(); this.renew(); }
  }

  run({ id, name, args }) {
    const stop = new AbortController();
    this.calls.set(id, stop);
    this.queue = this.queue.then(async () => {
      if (this.calls.get(id) !== stop) return;
      const r = await this.on.tool(name, args || {}, stop);
      if (this.calls.get(id) !== stop) return; // cancelada: el servidor ya no espera respuesta
      this.calls.delete(id);
      if (r.image) this.video(r.image);
      this.send({ toolResponse: { functionResponses: [{ id, name, response: { [r.isError ? 'error' : 'result']: r.text } }] } });
    }).catch(() => {});
  }

  renew() { if (this.leaving && !this.calls.size) { this.leaving = false; this.ws?.close(1000); } }
  send(m) { if (this.ws?.readyState === 1) this.ws.send(JSON.stringify(m)); }
  audio(pcm) { this.send({ realtimeInput: { audio: { data: Buffer.from(pcm).toString('base64'), mimeType: 'audio/pcm;rate=16000' } } }); }
  video(jpeg) { this.send({ realtimeInput: { video: { data: jpeg.toString('base64'), mimeType: 'image/jpeg' } } }); }
  text(text) { this.send({ realtimeInput: { text } }); }

  close() {
    this.closed = true;
    for (const c of this.calls.values()) c.abort();
    this.calls.clear();
    this.ws?.close(1000);
  }
}
