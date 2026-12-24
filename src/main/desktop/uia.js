// Cliente del proceso que lee la interfaz (uia-host.js).
export const FLAG = { enabled: 1, password: 2, invoke: 4, value: 8, toggle: 16, expand: 32, select: 64, scroll: 128, focus: 512, readOnly: 1024, text: 2048 };

export class Uia {
  constructor(script) {
    this.script = script;
    this.pending = new Map();
    this.next = 1;
  }

  start() { return (this.ready ??= this.launch()); }

  async launch() {
    const { utilityProcess } = await import('electron');
    const p = utilityProcess.fork(this.script, [], { serviceName: 'SkyDesk: lector de interfaz', stdio: 'pipe' });
    this.proc = p;
    let err = '';
    p.stderr?.on('data', (d) => { err = (err + d).slice(-2000); });
    await new Promise((resolve, reject) => {
      p.on('exit', (code) => {
        const e = new Error(`El lector de pantalla se cerró (${code}). ${err}`.trim());
        if (this.proc === p) { this.proc = null; this.ready = null; }
        reject(e);
        for (const [rid, w] of this.pending) if (w.proc === p) { this.pending.delete(rid); clearTimeout(w.timer); w.reject(e); }
      });
      p.on('message', (m) => {
        if (m.ready) { resolve(); return; }
        const w = this.pending.get(m.rid);
        if (!w) return;
        this.pending.delete(m.rid);
        clearTimeout(w.timer);
        if (m.ok) w.resolve(m.res); else w.reject(new Error(m.error === 'stale' ? 'Ese elemento ya no está en pantalla' : m.error));
      });
    });
  }

  async call(cmd, args = {}, timeout = 4000) {
    await this.start();
    const rid = this.next++;
    const proc = this.proc;
    if (!proc) throw new Error('El lector de pantalla se está reiniciando');
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        // Una ventana colgada (o un diálogo modal abierto al pulsar) bloquea el proceso: se reinicia.
        this.pending.delete(rid);
        this.stop();
        const e = new Error('La ventana no responde a la lectura de interfaz');
        e.code = 'TIMEOUT';
        reject(e);
      }, timeout);
      this.pending.set(rid, { resolve, reject, timer, proc });
      proc.postMessage({ rid, cmd, ...args });
    });
  }

  stop() {
    const p = this.proc;
    this.proc = null;
    this.ready = null;
    p?.kill();
  }
}
