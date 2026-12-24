// Cliente del proceso de UI Automation.
import { spawn } from 'node:child_process';
import readline from 'node:readline';
import path from 'node:path';

const POWERSHELL = path.join(process.env.SystemRoot || 'C:\\Windows', 'System32\\WindowsPowerShell\\v1.0\\powershell.exe');

export const FLAG = { enabled: 1, password: 2, invoke: 4, value: 8, toggle: 16, expand: 32, select: 64, scroll: 128, focus: 512, readOnly: 1024 };

export class Uia {
  constructor(script) {
    this.script = script;
    this.pending = new Map();
    this.next = 1;
  }

  start() {
    if (this.ready) return this.ready;
    const p = spawn(POWERSHELL, ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'RemoteSigned', '-File', this.script], { windowsHide: true, stdio: ['pipe', 'pipe', 'pipe'] });
    this.proc = p;
    let err = '';
    p.stderr.on('data', (d) => { err = (err + d).slice(-2000); });
    p.stdin.on('error', () => {});
    this.ready = new Promise((resolve, reject) => {
      const fail = (e) => {
        if (this.proc === p) { this.proc = null; this.ready = null; }
        reject(e);
        for (const [rid, w] of this.pending) if (w.proc === p) { this.pending.delete(rid); clearTimeout(w.timer); w.reject(e); }
      };
      p.on('error', fail);
      p.on('exit', () => fail(new Error(`El lector de pantalla se cerró. ${err}`.trim())));
      readline.createInterface({ input: p.stdout }).on('line', (line) => {
        let m;
        try { m = JSON.parse(line); } catch { return; }
        if (m.ready) return resolve();
        const w = this.pending.get(m.rid);
        if (!w) return;
        this.pending.delete(m.rid);
        clearTimeout(w.timer);
        if (m.ok) w.resolve(m.res); else w.reject(new Error(m.error === 'stale' ? 'Ese elemento ya no está en pantalla' : m.error));
      });
    });
    this.ready.catch(() => {});
    return this.ready;
  }

  async call(cmd, args = {}, timeout = 4000) {
    await this.start();
    const rid = this.next++;
    const proc = this.proc;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        // Una ventana colgada (o un diálogo modal abierto por Invoke) bloquea el proceso: se reinicia.
        this.pending.delete(rid);
        this.stop();
        const e = new Error('La ventana no responde a la lectura de interfaz');
        e.code = 'TIMEOUT';
        reject(e);
      }, timeout);
      this.pending.set(rid, { resolve, reject, timer, proc });
      proc.stdin.write(`${JSON.stringify({ rid, cmd, ...args })}\n`);
    });
  }

  stop() {
    const p = this.proc;
    this.proc = null;
    this.ready = null;
    p?.kill();
  }
}
