import { spawn, execFileSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

export const OUT = path.join(import.meta.dirname, '..', '..', 'test-results');
fs.mkdirSync(OUT, { recursive: true });
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export async function until(fn, what, ms = 8000) {
  const end = Date.now() + ms;
  for (;;) {
    const v = await fn();
    if (v) return v;
    if (Date.now() > end) throw new Error(`Tiempo agotado: ${what}`);
    await sleep(80);
  }
}
export async function openFixture() {
  const file = path.join(os.tmpdir(), `skydesk-fixture-${process.pid}.json`);
  fs.rmSync(file, { force: true });
  const p = spawn('powershell.exe', ['-NoProfile', '-STA', '-ExecutionPolicy', 'RemoteSigned', '-File', path.join(import.meta.dirname, 'fixture.ps1'), '-State', file], { stdio: 'inherit' });
  await until(() => fs.existsSync(file), 'abrir la ventana de prueba', 30000);
  const state = () => { try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return {}; } };
  return { pid: p.pid, state, is: (k, v) => until(() => state()[k] === v, `${k} = ${JSON.stringify(v)} (es ${JSON.stringify(state()[k])})`), close: () => { try { execFileSync('taskkill', ['/pid', String(p.pid), '/T', '/F'], { stdio: 'ignore' }); } catch { /* ya cerrada */ } } };
}
/** Modelo simulado: lee los números del árbol que le manda SkyDesk, como haría uno real. nextStep devuelve un texto o { name, args(id) }. */
export async function fakeModel(nextStep) {
  const seen = [];
  const server = http.createServer(async (q, r) => {
    let b = '';
    for await (const c of q) b += c;
    if (q.url.endsWith('/models')) { r.end(JSON.stringify({ data: [{ id: 'simulado' }] })); return; }
    const body = JSON.parse(b);
    seen.push(body);
    const text = body.messages.map((m) => (typeof m.content === 'string' ? m.content : (m.content || []).map((p) => p.text || '').join('\n'))).join('\n');
    const id = (n) => Number([...text.matchAll(new RegExp(`\\[(\\d+)\\] \\w+ "${n}"`, 'g'))].at(-1)?.[1]);
    const step = nextStep();
    if (!step) { r.writeHead(500); r.end('sin guion'); return; }
    const delta = typeof step === 'string' ? { content: step } : { tool_calls: [{ index: 0, id: `c${seen.length}`, function: { name: step.name, arguments: JSON.stringify(step.args(id)) } }] };
    r.end(`data: ${JSON.stringify({ choices: [{ delta }] })}\n\ndata: [DONE]\n\n`);
  });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  const baseUrl = `http://127.0.0.1:${server.address().port}/v1`;
  return { seen, close: () => server.close(), settings: { provider: 'openai', speak: false, shortcut: 'Control+Alt+Shift+F9', providers: { openai: { baseUrl, model: 'simulado' } } } };
}
/** Entrada «del usuario»: la envía otro proceso, así que SkyDesk debe tomarla por real. */
export function outsider(script) {
  return spawn('powershell.exe', ['-NoProfile', '-Command', `Add-Type -AssemblyName System.Windows.Forms, System.Drawing; ${script}`], { stdio: 'ignore' });
}
export function runner(name, onFail) {
  const res = [];
  return {
    async test(title, fn) {
      const t = performance.now();
      try { await fn(); res.push([true, title]); console.log(`ok   ${title} (${Math.round(performance.now() - t)} ms)`); } catch (e) { res.push([false, title]); console.log(`FALLO ${title}\n     ${e.stack}`); await onFail?.(); }
    },
    finish() {
      const bad = res.filter((r) => !r[0]).length;
      console.log(`${name}: ${res.length - bad} de ${res.length} correctas`);
      return bad || !res.length ? 1 : 0;
    },
  };
}
