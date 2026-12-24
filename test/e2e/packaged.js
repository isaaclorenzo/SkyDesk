// Maneja la aplicación ya instalada, desde fuera y con un modelo simulado.
// Uso: node test/e2e/packaged.js ruta\SkyDesk.exe [familia del paquete MSIX]
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fakeModel, openFixture, runner, until } from './util.js';

setTimeout(() => { console.log('TIEMPO TOTAL AGOTADO'); process.exit(1); }, 150000);
const PORT = 9333;
const data = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-'));
let script = [];
const model = await fakeModel(() => script.shift());
fs.writeFileSync(path.join(data, 'settings.json'), JSON.stringify(model.settings));
const fx = await openFixture();
const t0 = Date.now();
const [, , exe, family] = process.argv;
const p = family
  ? spawn('powershell.exe', ['-NoProfile', '-Command', `Invoke-CommandInDesktopPackage -PackageFamilyName '${family}' -AppId 'SkyDesk' -PreventBreakaway -Command 'cmd.exe' -Args '/c set "SKYDESK_DATA=${data}"&& "${exe}" --remote-debugging-port=${PORT}'`], { stdio: 'inherit' })
  : spawn(exe, [`--remote-debugging-port=${PORT}`], { env: { ...process.env, SKYDESK_DATA: data }, stdio: 'inherit' });
const target = await until(async () => {
  try { return (await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json()).find((t) => t.url.includes('panel.html')); } catch { return null; }
}, 'abrir SkyDesk', 45000);
console.log(`Abierto en ${Date.now() - t0} ms`);
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((ok, ko) => { ws.onopen = ok; ws.onerror = ko; });
const waiting = new Map();
let n = 0;
ws.onmessage = ({ data: d }) => { const m = JSON.parse(d); waiting.get(m.id)?.(m); waiting.delete(m.id); };
const js = async (expression) => {
  const m = await new Promise((ok) => { waiting.set(++n, ok); ws.send(JSON.stringify({ id: n, method: 'Runtime.evaluate', params: { expression, awaitPromise: true, returnByValue: true } })); });
  if (m.result?.exceptionDetails) throw new Error(m.result.exceptionDetails.exception?.description);
  return m.result?.result?.value;
};
const log = () => js("document.getElementById('log').innerText");
const idle = () => until(async () => (await js("document.getElementById('card').dataset.state")) === 'idle', 'terminar', 30000);
const allow = async (why) => {
  await until(() => js("!document.getElementById('confirm').hidden && !document.getElementById('allow').disabled"), `permiso para ${why}`, 20000);
  assert.ok((await js("document.getElementById('confirm').innerText")).includes(why));
  await js("document.getElementById('allow').click()");
};
const { test, finish } = runner('Programa instalado', async () => console.log(await log(), JSON.stringify(model.seen.at(-1)?.messages.at(-1))?.slice(0, 3000)));

await test('arranca y muestra el panel', async () => {
  await until(() => js("typeof sky === 'object' && !!document.getElementById('input')"), 'panel');
  const s = await js("sky.invoke('settings')");
  assert.equal(s.provider, 'openai');
  assert.equal(s.store, !!family);
  console.log(`     versión ${s.version}${s.store ? ', como paquete de Microsoft Store' : ''}`);
});
await test('rellena un campo, guarda y contesta', async () => {
  script = [{ name: 'act', args: () => ({ actions: [{ do: 'focus_window', target: 'SkyDesk Fixture' }] }) }, { name: 'act', args: (id) => ({ actions: [{ do: 'set_text', id: id('Nombre'), text: 'Lucía' }, { do: 'click', id: id('Guardar') }] }) }, 'Hecho.'];
  await js("sky.invoke('submit', 'Pon Lucía como nombre y guarda'); 1");
  await allow('terminal'); // la ventana de prueba pertenece a powershell.exe
  await fx.is('name', 'Lucía');
  await fx.is('saved', 1);
  await idle();
  assert.match(await log(), /Hecho/);
});
await test('la voz local se puede cargar', async () => {
  const r = await js("Promise.all(['whisper-worker.js', 'mic-worklet.js', 'vendor/transformers.min.js'].map(async (f) => (await fetch(f)).status))");
  assert.deepEqual(r, [200, 200, 200]);
});
fx.close();
model.close();
try { execFileSync('taskkill', family ? ['/im', 'SkyDesk.exe', '/T', '/F'] : ['/pid', String(p.pid), '/T', '/F'], { stdio: 'ignore' }); } catch { /* ya cerrado */ }
process.exit(finish());
