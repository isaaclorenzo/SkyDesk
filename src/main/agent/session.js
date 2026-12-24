// Une al usuario, el modelo y el escritorio. Un turno = una petición del usuario hasta que el modelo termina.
import { randomBytes } from 'node:crypto';
import { TOOLS } from './tools.js';
import { systemPrompt } from './prompt.js';

const MAX_CALLS = 80;

export class Session {
  /** @param {{desktop, settings:()=>object, createProvider:(id:string, opts:object)=>Promise<object>, emit:(e)=>void, annotate:(a)=>void, saveMemory:(n:string)=>Promise<void>, confirm:(q)=>Promise<boolean>}} o */
  constructor(o) {
    Object.assign(this, o);
    this.steer = [];
    this.running = false;
    this.nonce = randomBytes(6).toString('hex');
  }

  async submit(text) {
    const t = String(text || '').trim();
    if (!t) return;
    if (this.running) {
      this.steer.push(t);
      this.emit({ type: 'user', text: t, steer: true });
      return;
    }
    this.emit({ type: 'user', text: t });
    this.running = true;
    this.abort = new AbortController();
    const { signal } = this.abort;
    this.calls = 0;
    const t0 = performance.now();
    this.emit({ type: 'state', state: 'thinking' });
    this.desktop.onDoubleEsc = () => this.stop();
    this.desktop.watch(true);
    try {
      const provider = await this.getProvider();
      let next = t;
      while (next) {
        const first = await this.desktop.observe({ signal });
        const image = provider.vision ? first.image : undefined;
        await provider.run({ text: `<<usuario:${this.nonce}>> ${next}\n\n${this.desktop.takeContext()}${first.text}`, image }, {
          signal,
          onText: (delta) => { if (!signal.aborted) this.emit({ type: 'text', delta }); },
          callTool: (name, args) => this.callTool(name, args, signal, provider),
        });
        if (signal.aborted) break;
        next = this.steer.splice(0).join('\n'); // lo que llegó cuando el modelo ya cerraba
        if (next) this.emit({ type: 'text-break' });
      }
      this.emit({ type: 'done', stopped: signal.aborted, ms: Math.round(performance.now() - t0), calls: this.calls });
    } catch (e) {
      if (signal.aborted) this.emit({ type: 'done', stopped: true, ms: Math.round(performance.now() - t0), calls: this.calls });
      else {
        this.emit({ type: 'error', message: e.message || String(e) });
        await this.reset();
      }
    } finally {
      this.desktop.watch(false);
      this.running = false;
      this.steer = [];
      this.emit({ type: 'state', state: 'idle' });
    }
  }

  async callTool(name, args, signal, provider = this.provider) {
    if (!this.running || signal?.aborted) return { text: 'Detenido por el usuario.', isError: true };
    if (++this.calls > MAX_CALLS) return { text: `Se alcanzó el límite de ${MAX_CALLS} llamadas en esta petición. No uses más herramientas: resume lo hecho y lo que falta.`, isError: true };
    this.emit({ type: 'state', state: 'acting' });
    let r;
    try {
      r = await this.dispatch(name, args || {}, signal);
    } catch (e) {
      r = { text: e.code === 'STOPPED' ? 'Detenido por el usuario.' : `ERROR: ${e.message}`, isError: true };
    }
    if (!signal?.aborted) this.emit({ type: 'state', state: 'thinking' });
    if (r.image && !provider?.vision) {
      delete r.image;
      r.text += '\n(Este modelo no acepta imágenes: trabaja solo con la lista de elementos.)';
    }
    if (this.steer.length) r.text += `\n\n<<usuario:${this.nonce}>> ${this.steer.splice(0).join('\n')}`;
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

  async getProvider() {
    const s = this.settings();
    const cfg = s.providers[s.provider] || {};
    const key = JSON.stringify([s.provider, cfg.model, cfg.effort, cfg.fast, cfg.baseUrl, s.custom, s.memory]);
    if (this.provider && this.key === key && !this.provider.dead) return this.provider;
    await this.reset();
    const p = await this.createProvider(s.provider, { tools: TOOLS, cfg });
    this.desktop.norm = p.coords === 'norm';
    p.system = systemPrompt({ nonce: this.nonce, coords: p.coords, custom: s.custom, memory: s.memory });
    this.provider = p;
    this.key = key;
    return p;
  }

  stop() {
    if (!this.running) return;
    this.abort.abort();
    this.emit({ type: 'state', state: 'stopping' });
  }

  async reset() {
    const p = this.provider;
    this.provider = null;
    this.key = null;
    await p?.dispose?.();
  }
}
