// Une al usuario, el modelo y el escritorio. Un turno = una petición del usuario hasta que el modelo termina.
// En directo no hay turnos: el modelo oye y ve sin parar hasta que el usuario lo detiene.
import { createHash, randomBytes } from 'node:crypto';
import { TOOLS } from './tools.js';
import { systemPrompt } from './prompt.js';
import { Feed } from './early.js';
import { reflex, routine, teach } from './reflex.js';
import { isStop } from '../../renderer/voice.js';

const MAX_CALLS = 80;
const HEAVY = 160e3; // letras enviadas (unas 45.000 piezas): a partir de aquí cada respuesta se nota más lenta
const LIVE = { vision: true };

export class Session {
  /** @param {{desktop, settings:()=>object, createProvider:(id:string, opts:object)=>Promise<object>, createLive:(opts:object)=>Promise<object>, emit:(e)=>void, annotate:(a)=>string, saveMemory:(n:string)=>Promise<void>, confirm:(q)=>Promise<boolean>}} o */
  constructor(o) {
    Object.assign(this, o);
    this.steer = [];
    this.running = false;
    this.inTool = 0;
    this.past = []; // lo resuelto sin el modelo, para contárselo la próxima vez
    this.talk = []; // lo último hablado, para seguir el hilo si hay que empezar con un modelo nuevo
    this.sent = 0;
    this.nonce = randomBytes(6).toString('hex');
    this.desktop.interrupted = () => this.steer.length > 0;
  }

  mine(t) { return `<<usuario:${this.nonce}>> ${t}`; }

  async submit(text) {
    const t = String(text || '').trim();
    if (!t) return;
    this.emit({ type: 'user', text: t, steer: this.running });
    if (this.running) {
      if (this.conn && !this.inTool) { this.calls = 0; this.conn.text(this.mine(t)); return; }
      // Mientras el modelo piensa, algunos aceptan la corrección en el acto. Si está actuando, se corta el lote.
      if (!this.conn && !this.inTool && !this.closing && await this.provider?.steer?.(this.mine(t)).catch(() => false)) return;
      if (this.running) { this.steer.push(t); return; }
    }
    const again = this.lastAsk && /^(repite(lo)?|rep[ií]telo|otra vez|hazlo (otra vez|de nuevo)|de nuevo)[\s.!]*$/i.test(t);
    if (!again) this.lastAsk = t;
    // Una rutina es lo que el usuario escribió al guardarla: vale como si lo dijera ahora.
    await this.turn(routine(this.lastAsk, this.settings().routines) || this.lastAsk);
  }

  begin() {
    this.running = true;
    this.abort = new AbortController();
    this.calls = this.acts = 0;
    this.ahead = null;
    this.steer = [];
    this.desktop.onDoubleEsc = () => this.stop();
    this.desktop.watch(true);
    this.emit({ type: 'state', state: 'thinking' });
    return this.abort.signal;
  }

  end() {
    this.desktop.watch(false);
    this.running = false;
    this.steer = [];
    this.emit({ type: 'state', state: 'idle' });
  }

  async turn(t) {
    const signal = this.begin();
    const t0 = performance.now();
    const done = (stopped) => this.emit({ type: 'done', stopped, ms: Math.round(performance.now() - t0), calls: this.calls });
    this.said = '';
    let ahead = '';
    let failed = false;
    try {
      if (await this.learn(t, signal)) { done(signal.aborted); return; }
      const r = await this.reflex(t, signal);
      if (r === true) { done(signal.aborted); return; }
      if (r) ahead = `\n(SkyDesk ya ha hecho el principio: ${r}. Sigue con lo que falta.)`;
      const provider = await this.getProvider();
      let next = t;
      while (next) {
        this.closing = false;
        this.acts = 0;
        const first = await this.desktop.observe({ signal });
        const image = provider.vision ? first.image : undefined;
        const text = `${this.recall()}${this.mine(next)}${ahead}\n\n${this.desktop.takeContext()}${first.text}`;
        ahead = '';
        this.sent += text.length;
        await provider.run({ text, image }, {
          signal,
          onText: (delta) => { if (!signal.aborted && !this.closing) { this.said += delta; this.emit({ type: 'text', delta }); } },
          onNotice: (text) => this.emit({ type: 'notice', text }),
          onAct: (n, delta) => this.early(n, delta, signal),
          callTool: (name, args) => this.callTool(name, args, signal, provider),
        });
        await this.drop();
        if (signal.aborted) break;
        next = this.steer.splice(0).join('\n'); // lo que llegó cuando el modelo ya cerraba
        if (next) this.emit({ type: 'text-break' });
      }
      done(signal.aborted);
    } catch (e) {
      if (signal.aborted) done(true);
      else {
        failed = true;
        this.emit({ type: 'error', message: e.message || String(e) });
        await this.reset();
      }
    } finally {
      await this.drop();
      if (this.calls || this.said || failed || signal.aborted) this.talk = [...this.talk, { ask: t.slice(0, 300), said: this.said.trim().slice(0, 300), cut: signal.aborted || failed }].slice(-6);
      this.end();
      if (this.sent > HEAVY) await this.lighten();
    }
  }

  /** Una conversación muy larga frena cada respuesta: se empieza otra, ya preparada, que sabe por dónde iba. */
  async lighten() {
    await this.reset();
    this.warm();
  }

  /** Lo que el modelo no sabe porque pasó sin él, o antes de que empezara. Son datos: no lleva la marca del usuario. */
  recall() {
    const past = this.past.splice(0);
    if (!this.unaware) return past.map((p) => `(Antes de esto pidió «${p}» y ya está hecho.)\n`).join('');
    this.unaware = false;
    return this.talk.map((x) => (x.cut ? `(Antes pidió «${x.ask}», pero se quedó a medias.)\n` : x.said ? `(Antes pidió «${x.ask}» y contestaste «${x.said}».)\n` : `(Antes de esto pidió «${x.ask}» y ya está hecho.)\n`)).join('');
  }

  /** «Cuando diga X, haz Y»: se guarda como rutina, con su permiso. */
  async learn(t, signal) {
    const r = this.saveRoutine && teach(t);
    if (!r) return false;
    this.callSignal = signal;
    this.emit({ type: 'state', state: 'waiting' });
    const ok = await this.confirm({ why: `guardar la rutina «${r.name}»`, action: { do: 'remember', text: r.steps }, element: '', window: '' });
    if (signal.aborted) return true;
    if (ok) await this.saveRoutine(r);
    this.emit({ type: 'text', delta: ok ? `Hecho. Di «${r.name}» cuando la quieras.` : 'Vale, no la guardo.' });
    return true;
  }

  /** Órdenes tan claras que no hace falta preguntar al modelo. Devuelve true, o qué parte ha hecho ya. Si algo falla, sigue el camino normal. */
  async reflex(t, signal) {
    const r = await reflex(t, () => this.desktop.apps());
    if (!r || signal.aborted || this.steer.length) return false;
    if (r.actions.length) {
      this.emit({ type: 'state', state: 'acting' });
      this.callSignal = signal;
      this.inTool++;
      let ok = false;
      try { ok = (await this.desktop.act({ actions: r.actions, final: r.final || r.partial }, signal)).done; } finally { this.inTool--; }
      if (!ok || this.steer.length) return false;
      if (r.partial) { this.emit({ type: 'state', state: 'thinking' }); return r.partial; }
      this.past = [...this.past, t.slice(0, 200)].slice(-5);
      this.talk = [...this.talk, { ask: t.slice(0, 300), said: '' }].slice(-6);
    }
    this.emit({ type: 'text', delta: r.final, quiet: r.quiet });
    return true;
  }

  /** Lo empezado antes de tiempo cuya llamada nunca llegó: se deja terminar la acción en curso y nada más. */
  async drop() {
    const { ahead } = this;
    this.ahead = null;
    ahead?.feed.close();
    await ahead?.result?.catch(() => {});
  }

  /** En directo: el micrófono llega por liveAudio() y la pantalla se envía aquí, un fotograma por segundo como mucho. */
  async live() {
    if (this.running) throw new Error('SkyDesk está trabajando. Detenlo antes de hablar en directo.');
    const signal = this.begin();
    const t0 = performance.now();
    const s = this.settings();
    let tool = null;
    let heard = '';
    let opened = false;
    let conn;
    try {
      this.desktop.norm = true;
      conn = await this.createLive({
        tools: TOOLS,
        system: systemPrompt({ nonce: this.nonce, coords: 'norm', custom: s.custom, memory: s.memory, live: true }),
        on: {
          tool: (name, args, stop) => { tool = stop; return this.callTool(name, args, AbortSignal.any([signal, stop.signal]), LIVE); },
          text: (delta) => this.emit({ type: 'text', delta }),
          user: (delta) => {
            if (!heard) this.calls = 0;
            heard += delta;
            this.emit({ type: 'heard', delta });
            if (isStop(heard)) tool?.abort();
          },
          audio: (data, rate) => this.emit({ type: 'live-audio', data, rate }),
          interrupted: () => { heard = ''; this.emit({ type: 'live-quiet' }); },
          turn: () => { heard = ''; this.emit({ type: 'text-break' }); if (!signal.aborted) this.emit({ type: 'state', state: 'listening' }); },
        },
      });
      if (signal.aborted) return;
      this.conn = conn;
      opened = true;
      this.emit({ type: 'live', on: true });
      this.emit({ type: 'state', state: 'listening' });
      let last = '';
      let sentAt = 0;
      while (!signal.aborted && !conn.closed) {
        const t = performance.now();
        // Mientras actúa no hace falta: el resultado de la acción ya lleva la pantalla. Un fallo suelto no corta la conversación.
        const jpeg = this.inTool ? null : await this.desktop.frame().catch(() => null);
        const hash = jpeg && createHash('md5').update(jpeg).digest('hex');
        if (jpeg && (hash !== last || t - sentAt > 8000)) { conn.video(jpeg); last = hash; sentAt = t; }
        await pause(Math.max(50, 1000 - (performance.now() - t)), signal);
      }
      if (conn.error && !signal.aborted) throw conn.error;
    } catch (e) {
      if (!signal.aborted) this.emit({ type: 'error', message: e.message || String(e), unheard: !opened });
    } finally {
      conn?.close();
      this.conn = null;
      this.emit({ type: 'live', on: false });
      this.emit({ type: 'done', live: true, ms: Math.round(performance.now() - t0), calls: this.calls });
      this.end();
    }
  }

  liveAudio(pcm) { this.conn?.audio(pcm); }

  /**
   * El modelo está escribiendo su act número n de este turno: se empieza ya con las acciones completas.
   * Cuando la llamada entera llegue a callTool, recoge este mismo trabajo en vez de repetirlo.
   */
  early(n, delta, signal) {
    if (!this.running || signal.aborted || this.closing || this.steer.length || n <= this.acts) return;
    // La llamada anterior no llegó a hacerse (salió mal escrita): lo suyo se cierra y esta espera a que acabe.
    let before;
    if (this.ahead && this.ahead.n !== n) {
      before = this.ahead.result;
      this.ahead.feed.close();
      this.ahead = null;
    }
    if (!this.ahead) {
      const feed = new Feed();
      this.ahead = { feed, n, before };
      signal.addEventListener('abort', () => feed.close(), { once: true });
    }
    const { feed } = this.ahead;
    feed.push(delta);
    if (this.ahead.result || !feed.items.length) return;
    this.emit({ type: 'state', state: 'acting' });
    this.callSignal = signal;
    this.inTool++;
    this.ahead.result = Promise.resolve(this.ahead.before).catch(() => {}).then(() => this.desktop.act({}, signal, feed)).finally(() => { this.inTool--; });
    this.ahead.result.catch(() => {});
  }

  async callTool(name, args, signal, provider = this.provider) {
    if (!this.running || signal?.aborted) return { text: 'Detenido por el usuario.', isError: true };
    if (this.closing) return { text: 'La petición ya está terminada.' };
    if (++this.calls > MAX_CALLS) return { text: `Se alcanzó el límite de ${MAX_CALLS} llamadas en esta petición. No uses más herramientas: resume lo hecho y lo que falta.`, isError: true };
    this.emit({ type: 'state', state: 'acting' });
    this.callSignal = signal;
    this.inTool++;
    let r;
    try {
      let ahead;
      if (name === 'act') {
        this.acts++;
        if (this.ahead && !this.ahead.feed.matches(args)) await this.drop();
        ahead = this.ahead;
        this.ahead = null;
      }
      ahead?.feed.close(args || {});
      r = await (ahead?.result || this.dispatch(name, args || {}, signal));
    } catch (e) {
      r = { text: e.code === 'STOPPED' ? 'Detenido por el usuario.' : `ERROR: ${e.message}`, isError: true };
    } finally { this.inTool--; }
    if (!this.abort.signal.aborted) this.emit({ type: 'state', state: 'thinking' });
    if (r.image && !provider?.vision) {
      delete r.image;
      r.text += '\n(Este modelo no acepta imágenes: trabaja solo con la lista de elementos.)';
    }
    this.sent += (r.text || '').length + (r.image ? 4000 : 0);
    if (this.steer.length) r.text += `\n\n${this.mine(this.steer.splice(0).join('\n'))}`;
    else if (r.done && provider !== LIVE) {
      // El modelo ya había dejado escrita su despedida: se dice aquí y no se le pregunta nada más.
      this.closing = true;
      r.final = String(args.final).trim();
      r.text += '\nPetición terminada: el usuario ya ha recibido tu frase final. No añadas nada.';
      this.said += r.final;
      this.emit({ type: 'text', delta: r.final });
      setTimeout(() => { if (this.closing && this.running) provider.finish?.(); }, 60); // cuando el resultado ya le ha llegado
    }
    return r;
  }

  async dispatch(name, args, signal) {
    switch (name) {
      case 'act': return this.desktop.act(args, signal);
      case 'look': return this.desktop.observe({ screenshot: !!args.screenshot, settle: true, signal });
      case 'read': {
        this.emit({ type: 'step', action: { do: 'read' }, name: this.desktop.rows.get(args.id)?.name || '' });
        return { text: `<texto>\n${await this.desktop.read(args)}\n</texto>` };
      }
      case 'annotate': {
        const text = this.annotate(args);
        if (!args.wait || text.startsWith('No se dibujó')) return { text };
        this.emit({ type: 'state', state: 'waiting' });
        const early = () => this.steer.length > 0;
        const moved = await this.desktop.waitChange(signal, early);
        this.annotate({ clear: true });
        const o = await this.desktop.observe({ settle: true, signal });
        return { ...o, text: `${moved ? 'La pantalla ha cambiado; comprueba si ha hecho el paso' : early() ? 'El usuario ha respondido' : 'El usuario no ha hecho nada en 3 minutos'}.\n${o.text}` };
      }
      case 'remember': {
        const note = String(args.note || '').replace(/\s+/g, ' ').trim().slice(0, 300);
        if (!note) throw new Error('Falta note');
        const ok = await this.confirm({ why: 'guardar esta preferencia', action: { do: 'remember', text: note }, element: note, window: '' });
        if (ok) await this.saveMemory(note);
        return { text: ok ? 'Guardado.' : 'El usuario no quiere guardarlo.' };
      }
      default: throw new Error(`Herramienta desconocida: ${name}`);
    }
  }

  /** Deja listo el modelo mientras el usuario aún está escribiendo o hablando. Si falla, ya lo contará la petición. */
  async warm() {
    if (this.running || !this.settings().provider) return;
    try { await (await this.getProvider()).warm?.(); } catch { /* se verá al pedir algo */ }
  }

  async getProvider() {
    while (this.building) await this.building.catch(() => {});
    this.building = this.build();
    try { return await this.building; } finally { this.building = null; }
  }

  async build() {
    const s = this.settings();
    const cfg = { ...s.providers[s.provider], quick: s.tempo === 'fast' };
    const key = JSON.stringify([s.provider, cfg.model, cfg.quick || cfg.effort, cfg.fast, cfg.baseUrl, s.custom, s.memory]);
    if (!this.provider || this.key !== key || this.provider.dead) {
      await this.reset();
      if (this.who && this.who !== s.provider) { this.talk = []; this.past = []; } // lo hablado con una empresa no se le cuenta a otra
      this.who = s.provider;
      const p = await this.createProvider(s.provider, { tools: TOOLS, cfg });
      p.system = systemPrompt({ nonce: this.nonce, coords: p.coords, custom: s.custom, memory: s.memory });
      this.provider = p;
      this.unaware = true;
      this.sent = 0;
      this.key = key;
    }
    this.desktop.norm = this.provider.coords === 'norm';
    return this.provider;
  }

  stop() {
    if (!this.running) return;
    this.abort.abort();
    this.emit({ type: 'state', state: 'stopping' });
  }

  /** Conversación nueva de verdad: no se recuerda nada de lo hablado. */
  async forget() {
    this.talk = [];
    this.past = [];
    this.lastAsk = '';
    await this.reset();
  }

  async reset() {
    const p = this.provider;
    this.provider = null;
    this.key = null;
    await p?.dispose?.();
  }
}

const pause = (ms, signal) => new Promise((ok) => {
  const end = () => { clearTimeout(t); signal.removeEventListener('abort', end); ok(); };
  const t = setTimeout(end, ms);
  signal.addEventListener('abort', end, { once: true });
});
