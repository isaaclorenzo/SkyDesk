// Gemini por conexión permanente (API Live) para las peticiones normales, escritas o dictadas. No hay que abrir una conexión
// ni reenviar la conversación en cada paso, y por eso contesta mucho antes que la API de siempre.
import { GeminiLive } from './gemini-live.js';

export const isLive = (id) => /(^|-)live(-|$)/.test(id || '');
const IDLE = 4 * 60e3; // sin uso, se cuelga; al abrir la barra se vuelve a llamar

export function createTurbo({ cfg, key, tools, url }) {
  let conn;
  let opening;
  let idle;
  let turn;
  let handle; // con esto Google retoma la misma conversación en otra conexión
  // Cada mensaje enviado acaba siempre en un turnComplete, también si otro lo interrumpe. Con uno solo pendiente, lo que
  // llega es la respuesta al último mensaje; con más, son restos de respuestas que ya no interesan.
  let owed = 0;
  let unstick;
  const drop = () => {
    clearTimeout(idle);
    handle = conn?.handle || handle;
    conn?.close();
    clearTimeout(unstick);
    conn = opening = null;
    owed = 0;
  };
  const send = (text) => { clearTimeout(unstick); owed++; conn.text(text); };
  const heard = () => { clearTimeout(unstick); return turn && owed === 1; };
  const quiet = () => { if (heard() && !turn.tools && !conn?.calls.size) turn.resolve(); };
  const end = () => {
    if (owed === 1) quiet();
    owed = Math.max(0, owed - 1);
    // Dos mensajes muy seguidos pueden recibir una sola respuesta: no se espera a la otra para siempre.
    clearTimeout(unstick);
    if (owed && turn) unstick = setTimeout(() => { owed = 0; turn?.resolve(); }, 5000);
  };
  const rest = () => { clearTimeout(idle); idle = setTimeout(drop, IDLE); idle.unref?.(); };
  const api = {
    coords: 'norm',
    vision: true,
    dead: false,
    warm() {
      if (conn?.closed) drop();
      rest();
      return (opening ??= (async () => {
        const on = {
          tool: async (name, args, stop) => {
            const mine = turn;
            if (!heard()) return { text: 'Detenido por el usuario.', isError: true };
            mine.tools++;
            try {
              const r = await mine.callTool(name, args, AbortSignal.any([mine.signal, stop.signal]));
              if (r.final) mine.resolve();
              return r;
            } finally { mine.tools--; }
          },
          text: (t) => { if (heard()) turn.onText(t); },
          user() {},
          audio() {},
          interrupted() {},
          generated: quiet,
          turn: end,
          reopened: () => { owed = 0; turn?.reject(new Error('Se cortó la conexión con Google. Vuelve a pedirlo.')); },
          lost: (e) => { api.dead = true; turn?.reject(e); },
        };
        const c = new GeminiLive({ key, model: cfg.model, system: api.system, tools, on, handle, ...(url ? { url } : {}) });
        try { await c.open(); } catch (e) {
          if (!handle) throw e;
          handle = c.handle = null; // esa conversación ya no existe: se empieza otra
          await c.open();
        }
        conn = c;
      })().catch((e) => { opening = null; throw e; }));
    },
    async run({ text, image }, h) {
      await api.warm();
      clearTimeout(idle);
      if (h.signal.aborted) return;
      const done = new Promise((resolve, reject) => { turn = { ...h, tools: 0, resolve, reject }; });
      done.catch(() => {});
      // Al detener se cuelga: así no llega nada más de lo que estaba diciendo. La conversación se retoma en la siguiente.
      const abort = () => { turn?.resolve(); drop(); };
      h.signal.addEventListener('abort', abort, { once: true });
      try {
        if (image) conn.video(image);
        send(text);
        await done;
      } finally {
        turn = null;
        h.signal.removeEventListener('abort', abort);
        if (conn) rest();
      }
    },
    /** Una corrección interrumpe al modelo en el acto, como en una conversación. */
    async steer(text) {
      if (!turn || !conn) return false;
      send(text);
      return true;
    },
    finish() { turn?.resolve(); },
    dispose: drop,
  };
  return api;
}
