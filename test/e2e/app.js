// Arranca SkyDesk completo con un modelo simulado y maneja la ventana de prueba de principio a fin.
import * as win from '../../src/main/desktop/win32.js';
import { app, BrowserWindow, screen } from 'electron';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fakeModel, openFixture, outsider, runner, until, sleep, OUT } from './util.js';
import { wsServer } from '../ws.js';

setTimeout(() => { console.log('TIEMPO TOTAL AGOTADO'); app.exit(1); }, 120000);
let diagnose;
const run = runner('App completa', () => diagnose());
const { finish } = run;
// Con --escala solo se prueba la barra: el resto usa posiciones pensadas para el 100 %.
const scale = /--escala=([\d.]+)/.exec(process.argv.join(' '))?.[1];
if (scale) app.commandLine.appendSwitch('force-device-scale-factor', scale);
const test = (title, fn) => (scale && !/escrib|consola/.test(title) ? null : run.test(title, fn));
const report = async (log, sky, idle) => {
  console.log(`--- panel\n${await log()}\n--- último mensaje al modelo\n${JSON.stringify(seen.at(-1)?.messages.at(-1), (k, v) => (typeof v === 'string' ? v.slice(0, 3000) : v), 1)?.replaceAll('\\n', '\n')}`);
  await sky('stop');
  await idle();
};
const data = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-'));

let script = [];
const model = await fakeModel(() => script.shift());
const { seen } = model;
fs.writeFileSync(path.join(data, 'settings.json'), JSON.stringify(model.settings));
process.env.SKYDESK_DATA = data;
// En el servidor no hay micrófono: Chromium pone uno de mentira que pita.
app.commandLine.appendSwitch('use-fake-device-for-media-stream');
const google = { seen: [], onMessage: () => {} };
const live = await wsServer((m, c) => { google.seen.push(m); google.onMessage(m, c); });
process.env.SKYDESK_LIVE_URL = live.url;

const fx = await openFixture();
// Otra app ocupa el atajo de SkyDesk antes de que arranque, y avisa cuando ya es suyo.
const taken = path.join(data, 'atajo-ocupado.txt');
const busyKey = outsider(`$s='[DllImport("user32.dll")] public static extern bool RegisterHotKey(System.IntPtr h,int i,uint m,uint v);'; Add-Type -MemberDefinition $s -Name H -Namespace W; [W.H]::RegisterHotKey([IntPtr]::Zero,1,7,0x78) | Out-File -Encoding ascii '${taken}'; Start-Sleep 110`);
await until(() => fs.existsSync(taken) && /True|False/.test(fs.readFileSync(taken, 'utf8')), 'ocupar el atajo', 40000);
assert.match(fs.readFileSync(taken, 'utf8'), /True/);
await import('../../src/main/main.js');
(async () => {
const find = (part) => BrowserWindow.getAllWindows().find((w) => w.webContents.getURL().includes(part));
const panel = await until(() => { const w = find('panel.html'); return w?.isVisible() && !w.webContents.isLoading() && w; }, 'panel visible', 25000);
const js = (code, w = panel) => w.webContents.executeJavaScript(code);
const errors = [];
panel.webContents.on('console-message', (e) => { if (e.level === 'error') errors.push(e.message); });
const shot = async (w, name) => {
  await sleep(500); // el panel aún puede estar cambiando de tamaño
  fs.writeFileSync(path.join(OUT, `${name}.png`), (await w.webContents.capturePage()).toPNG());
};
const asked = () => js("document.querySelectorAll('.msg.user').length");
const ask = async (t) => {
  const n = await asked();
  await js(`{const i=document.getElementById('input');i.value=${JSON.stringify(t)};i.dispatchEvent(new Event('input'));document.getElementById('bar').requestSubmit()}`);
  await until(async () => (await asked()) > n, 'recibir la petición');
};
const state = () => js("document.getElementById('card').dataset.state");
const mode = () => js("document.getElementById('card').dataset.mode");
const log = () => js("[...document.getElementById('log').children].map((n) => n.textContent).join('\\n')");
/** Como elegir una opción del menú de los tres puntos. */
const pick = (what) => panel.webContents.send('sky:event', { type: 'menu', pick: what });
const settingsOpen = () => until(() => { const x = find('settings.html'); return x && !x.webContents.isLoading() && x; }, 'ajustes');
const idle = () => until(async () => (await state()) === 'idle', 'terminar', 30000);
diagnose = () => report(log, (c) => js(`sky.invoke('${c}')`), idle);
/** Un usuario de verdad: otro proceso pulsa en el centro de un elemento de la barra, espera y teclea. */
const hand = async (el, text, pause = 300) => {
  if (!el) { const k = outsider(`Start-Sleep -Milliseconds 150; [System.Windows.Forms.SendKeys]::SendWait('${text}')`); await new Promise((ok) => k.once('exit', ok)); await sleep(200); return; }
  const c = await js(`(()=>{const r=document.getElementById('${el}').getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})()`);
  const b = panel.getBounds();
  const { x, y } = screen.dipToScreenPoint({ x: Math.round(b.x + c[0]), y: Math.round(b.y + c[1]) });
  const p = outsider(`$s='[DllImport("user32.dll")] public static extern void mouse_event(int f,int x,int y,int d,int e);'; Add-Type -MemberDefinition $s -Name M -Namespace W; [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point ${x}, ${y}; [W.M]::mouse_event(1,1,0,0,0); [W.M]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 40; [W.M]::mouse_event(4,0,0,0,0); Start-Sleep -Milliseconds ${pause}; [System.Windows.Forms.SendKeys]::SendWait('${text}')`);
  await new Promise((ok) => p.once('exit', ok));
  await sleep(200);
};
const typed = () => js("document.getElementById('input').value");
const wipe = () => js("{const i=document.getElementById('input');i.value='';i.dispatchEvent(new Event('input'))}");
const allow = async (why) => {
  await until(() => js("!document.getElementById('confirm').hidden && !document.getElementById('allow').disabled"), `permiso para ${why}`, 15000);
  assert.ok((await js("document.getElementById('confirm').innerText")).includes(why));
  await js("document.getElementById('allow').click()");
};
await sleep(600);
await shot(panel, 'panel-vacio');

await test('si otra app usa el atajo, elige uno libre y lo dice', async () => {
  const f = path.join(data, 'settings.json');
  await until(() => JSON.parse(fs.readFileSync(f, 'utf8')).shortcut !== 'Control+Alt+Shift+F9', 'cambiar el atajo');
  assert.match(await log(), /Otra app ya usa .*Para abrir SkyDesk pulsa Ctrl/);
  busyKey.kill();
  pick('new');
  await until(async () => !(await log()), 'vaciar la conversación');
});
await test('sale arriba en el centro, como una sola línea', async () => {
  const b = panel.getBounds();
  const { workArea: a } = screen.getDisplayMatching(b);
  assert.ok(Math.abs(b.x + b.width / 2 - a.x - a.width / 2) < 3, `centro en ${b.x + b.width / 2}`);
  assert.equal(b.y, a.y);
  assert.ok(b.height < 90, `mide ${b.height}`);
});
await test('se escribe nada más abrir, sin pulsar en el campo', async () => {
  panel.focus();
  await hand(null, 'hola');
  assert.equal(await typed(), 'hola');
  await wipe();
});
await test('se escribe al volver de Ajustes, sin pulsar en el campo', async () => {
  await hand('more', 'a', 700); // menú de los tres puntos > Ajustes
  const w = await settingsOpen();
  await sleep(500);
  w.close();
  await sleep(300);
  panel.focus();
  await hand(null, 'hola');
  assert.equal(await typed(), 'hola');
  await wipe();
});
await test('se escribe aunque el foco esté en un botón', async () => {
  await js("document.getElementById('mic').focus()");
  await hand(null, 'hola');
  assert.equal(await typed(), 'hola');
  await wipe();
});
await test('se escribe en la barra recién abierta', async () => {
  await hand('input', 'hola');
  assert.equal(await typed(), 'hola');
  await wipe();
});
await test('se escribe en la barra con Ajustes abierto', async () => {
  await js("sky.invoke('openSettings')");
  const w = await settingsOpen();
  await sleep(800);
  w.setBounds({ x: 0, y: 0, width: 600, height: 500 });
  let lag = 0;
  let t = Date.now();
  const beat = setInterval(() => { lag = Math.max(lag, Date.now() - t - 20); t = Date.now(); }, 20);
  // Si Ajustes se queda con el foco, la barra se recoge: se pulsa lo que se ve, la caja o el orbe.
  const seenAs = await mode();
  await hand(seenAs === 'full' ? 'input' : 'orb', 'hola', 700);
  clearInterval(beat);
  const got = await typed();
  if (got !== 'hola') console.log(`     se veía: ${seenAs}, delante: «${win.title(win.foreground())}», barra activa: ${panel.isFocused()}, ajustes activo: ${w.isFocused()}, barra en ${JSON.stringify(panel.getBounds())}, ajustes en ${JSON.stringify(w.getBounds())}, mayor atasco ${lag} ms`);
  w.close(); // antes de comprobar: si falla, que no estorbe a las siguientes
  await wipe();
  assert.equal(got, 'hola');
});
await test('se escribe tras activar el micrófono y abrir la insignia', async () => {
  await js("sky.invoke('update', { stt: 'gemini' })");
  await hand('mic', '');
  await until(async () => (await mode()) === 'mini', 'plegarse al escuchar');
  await sleep(500);
  await hand('orb', 'hola', 700);
  assert.equal(await typed(), 'hola');
  await wipe();
  await js("document.getElementById('mic').click()");
  await until(async () => (await mode()) === 'full', 'volver al panel');
  await js("sky.invoke('update', { stt: 'local' }); sky.invoke('newChat')");
  pick('new');
});
await test('completa lo que se escribe, y la flecha arriba trae lo anterior', async () => {
  panel.focus();
  await js("document.getElementById('input').focus()");
  await hand(null, 'sube el v{TAB}');
  assert.equal(await typed(), 'sube el volumen');
  await wipe();
  await js("sky.invoke('update', { routines: ['modo cine = sube el volumen; baja el volumen'] })");
  await sleep(200);
  const calls = seen.length;
  await hand(null, 'modo c{TAB}{ENTER}');
  await until(async () => /modo cine/.test(await log()), 'iniciar la rutina');
  await idle();
  assert.equal(seen.length, calls); // las dos órdenes se cumplen sin modelo
  panel.focus();
  await hand(null, '{UP}');
  assert.equal(await typed(), 'modo cine');
  await wipe();
  pick('new');
  await until(async () => !(await log()), 'vaciar la conversación');
});
await test('órdenes sencillas: se cumplen al instante, sin preguntar al modelo', async () => {
  const calls = seen.length;
  const t = Date.now();
  await ask('abre la calculadora');
  await until(async () => /Aquí tienes Calc/.test(await log()), 'abrir la calculadora', 15000);
  await idle();
  console.log(`     de pedirlo a verla abierta: ${Date.now() - t} ms`);
  assert.equal(seen.length, calls);
  await new Promise((ok) => outsider("Stop-Process -Name CalculatorApp,Calculator,win32calc -Force -ErrorAction SilentlyContinue").once('exit', ok));
});
await test('petición completa: rellena, guarda y contesta', async () => {
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'set_text', id: id('Nombre'), text: 'Lucía' }, { do: 'click', id: id('Guardar') }] }) }, 'He rellenado el nombre y lo he guardado.'];
  await ask('Pon Lucía como nombre y guarda');
  await allow('terminal'); // la ventana de prueba pertenece a powershell.exe
  await fx.is('name', 'Lucía');
  await fx.is('saved', 1);
  await idle();
  assert.match(await log(), /He rellenado el nombre/);
  assert.match(await log(), /2 acciones/);
  assert.match(seen[0].messages[1].content, /<<usuario:[0-9a-f]{12}>> Pon Lucía/);
  assert.match(seen[0].messages[1].content, /Antes de esto pidió «abre la calculadora»/);
  assert.equal(seen[0].tools.length, 5);
  await shot(panel, 'panel-hecho');
});
await test('una petición sencilla se resuelve en una sola vuelta', async () => {
  const [before, calls] = [fx.state().saved, seen.length];
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'click', id: id('Guardar') }], final: 'Listo, guardado.' }) }, 'Esto sobra.'];
  const t = Date.now();
  await ask('Guarda');
  await fx.is('saved', before + 1);
  await idle();
  console.log(`     de pedirlo a terminar: ${Date.now() - t} ms`);
  assert.equal(seen.length, calls + 1);
  assert.match(await log(), /Listo, guardado\./);
  assert.doesNotMatch(await log(), /Esto sobra/);
});
await test('permiso: aparece la tarjeta, «No permitir» frena', async () => {
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'click', id: id('Enviar') }] }) }, 'No lo he enviado.'];
  await ask('Envíalo');
  await until(() => js("!document.getElementById('confirm').hidden"), 'tarjeta de permiso', 15000);
  assert.match(await js("document.getElementById('confirm').innerText"), /permiso para enviar algo[\s\S]*«Enviar»/);
  await sleep(200);
  await shot(panel, 'panel-permiso');
  await js("document.getElementById('deny').click()");
  await idle();
  assert.equal(fx.state().sent, 0);
});
await test('permiso concedido: envía', async () => {
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'click', id: id('Enviar') }] }) }, 'Enviado.'];
  await ask('Ahora sí, envíalo');
  await allow('enviar algo');
  await fx.is('sent', 1);
  await idle();
});
await test('corrección a mitad de tarea', async () => {
  script = [{ name: 'act', args: () => ({ actions: [{ do: 'wait', amount: 1500 }] }) }, 'Cambio hecho.'];
  await ask('Espera un momento');
  await until(async () => (await state()) === 'acting', 'actuar');
  await js("sky.invoke('submit','mejor usa el otro')");
  await idle();
  assert.match(seen.at(-1).messages.at(-1).content, /<<usuario:[0-9a-f]{12}>> mejor usa el otro/);
});
await test('al actuar se pliega en la insignia; al pulsarla se abre y se corrige sin esperar', async () => {
  const before = fx.state().saved;
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'hover', id: id('Guardar') }, { do: 'wait', amount: 5000 }, { do: 'click', id: id('Guardar') }] }) }, 'Vale, no guardo.'];
  await ask('Espera y guarda');
  await until(async () => (await mode()) === 'mini', 'plegarse');
  await until(() => js("document.getElementById('glass').hidden"), 'acabar de plegarse');
  await until(() => panel.getBounds().width < 340, 'encoger la ventana');
  await shot(panel, 'insignia');
  await until(() => js("document.getElementById('ring').classList.contains('on')", find('overlay.html')), 'ver el cursor de SkyDesk');
  await shot(find('overlay.html'), 'en-marcha');
  await js("document.getElementById('orb').click()");
  await until(async () => (await mode()) === 'full' && !(await js("document.getElementById('glass').hidden")), 'desplegarse');
  const t = Date.now();
  await ask('no, no guardes');
  await idle();
  assert.ok(Date.now() - t < 2500, `tardó ${Date.now() - t} ms`);
  assert.match(seen.at(-1).messages.at(-1).content, /interrumpido[\s\S]*1 acciones siguientes sin ejecutar[\s\S]*>> no, no guardes/);
  assert.equal(fx.state().saved, before);
});
await test('mientras trabaja se puede abrir la insignia y escribir sin prisa', async () => {
  // Como un modelo real: muchas tandas cortas, y cada una vuelve a poner delante la ventana en la que trabaja.
  script = [...Array.from({ length: 14 }, () => ({ name: 'act', args: (id) => ({ actions: [{ do: 'click', id: id('Activar') }, { do: 'wait', amount: 400 }] }) })), 'Vale.'];
  await ask('Trabaja un rato');
  await until(async () => (await mode()) === 'mini', 'plegarse');
  await sleep(400);
  const name = fx.state().name;
  await hand('orb', 'mejor otra cosa', 2600);
  console.log(`     estado ${await state()}, escrito «${await typed()}», foco en la barra: ${panel.isFocused()}`);
  assert.equal(await typed(), 'mejor otra cosa');
  assert.equal(fx.state().name, name);
  script = ['Vale.'];
  await js("document.getElementById('bar').requestSubmit()");
  await idle();
  assert.match(seen.at(-1).messages.at(-1).content, />> mejor otra cosa/);
});
await test('la barra se aparta si tapa el sitio donde hay que pulsar, y vuelve', async () => {
  const before = fx.state().saved;
  const home = panel.getBounds();
  // «Guardar» está en 428,126: la barra se pone justo encima.
  await js(`sky.invoke('move', ${428 - Math.round(home.x + home.width / 2)}, ${100 - home.y})`);
  const over = panel.getBounds();
  script = [{ name: 'act', args: (id) => ({ actions: [{ do: 'click', id: id('Guardar') }] }) }, 'Guardado.'];
  await ask('Guarda');
  await fx.is('saved', before + 1);
  await idle();
  await until(() => Math.abs(panel.getBounds().y - over.y) < 3, 'volver a su sitio');
  const b = panel.getBounds();
  await js(`sky.invoke('move', ${Math.round(home.x + home.width / 2 - b.x - b.width / 2)}, ${home.y - b.y})`);
});
await test('Detener corta en seco', async () => {
  script = [{ name: 'act', args: () => ({ actions: [{ do: 'wait', amount: 5000 }] }) }, 'x'];
  await ask('Espera mucho');
  await until(async () => (await state()) === 'acting', 'actuar');
  const t = Date.now();
  await js("sky.invoke('stop')");
  await idle();
  assert.ok(Date.now() - t < 1500);
  assert.match(await log(), /Detenido/);
});
await test('anotaciones sobre la pantalla', async () => {
  script = [{ name: 'annotate', args: (id) => ({ items: [{ kind: 'box', id: id('Guardar'), text: 'Pulsa aquí para guardar' }, { kind: 'arrow', id: id('Activar'), text: 'Y activa esto' }] }) }, 'Te lo he señalado.'];
  await ask('Enséñame dónde se guarda');
  await idle();
  const o = find('overlay.html');
  await until(async () => (await js("document.querySelectorAll('.box, svg.mark').length", o)) === 2, 'ver las dos anotaciones');
  await shot(o, 'superposicion');
});
await test('textos grandes, trazos y colores a petición', async () => {
  const o = find('overlay.html');
  await js("sky.invoke('clearAnnotations')");
  script = [{ name: 'annotate', args: () => ({ style: { text: '#ffe066', background: '#1b1464', size: 'large' }, items: [{ kind: 'text', x: 520, y: 330, text: 'Así se ve un texto grande' }, { kind: 'line', points: '560,120 600,60 640,120 690,130 650,165 660,215 600,190', fill: true, color: '#39d98a' }, { kind: 'circle', x: 280, y: 100, w: 160, h: 30 }] }) }, 'Dibujado.'];
  await ask('Dibuja y escribe en amarillo');
  await idle();
  await until(async () => (await js("document.querySelectorAll('.caption, svg.mark, .circle').length", o)) === 3, 'ver el dibujo');
  assert.equal(await js("getComputedStyle(document.querySelector('.caption')).color", o), 'rgb(255, 224, 102)');
  assert.equal(JSON.parse(fs.readFileSync(path.join(data, 'settings.json'))).captionSize, 'large');
  await sleep(500);
  await shot(o, 'dibujo');
  await js("sky.invoke('clearAnnotations')");
});
await test('guía paso a paso y lectura de textos', async () => {
  script = [{ name: 'annotate', args: (id) => ({ wait: true, items: [{ kind: 'box', id: id('Guardar'), text: 'Pulsa Guardar' }] }) }, { name: 'read', args: (id) => ({ id: id('Nombre') }) }, 'Muy bien.'];
  await ask('Enséñame a guardar');
  await until(async () => (await state()) === 'waiting', 'esperar al usuario');
  await shot(panel, 'panel-guia');
  await js("sky.invoke('submit','ya está')");
  await idle();
  const said = seen.at(-1).messages.map((m) => m.content || '').join('\n');
  assert.match(said, /El usuario ha respondido/);
  assert.match(said, /<<usuario:[0-9a-f]{12}>> ya está/);
  assert.match(said, /<texto>\nLucía\n<\/texto>/);
  assert.equal(await js("document.querySelectorAll('.box').length", find('overlay.html')), 0);
});
await test('error del servidor: se explica y se puede seguir', async () => {
  script = [];
  await ask('Falla');
  await idle();
  assert.match(await log(), /Servidor: sin guion/);
  script = ['Todo bien.'];
  const n = await asked();
  await js("document.querySelector('#log .fix').click()"); // «Reintentar»
  await until(async () => (await asked()) > n, 'volver a intentarlo');
  assert.match(await log(), /Falla[\s\S]*Falla/);
  await idle();
  assert.match(await log(), /Todo bien/);
});
await test('ajustes: carga, muestra el proveedor y guarda', async () => {
  await js("sky.invoke('openSettings')");
  const w = await settingsOpen();
  await until(() => js("document.querySelector('.state.ok')?.textContent", w), 'estado del proveedor');
  await shot(w, 'ajustes');
  await js("{const c=document.querySelector('[data-key=confirmAll]');c.click()}", w);
  await until(() => JSON.parse(fs.readFileSync(path.join(data, 'settings.json'))).confirmAll === true, 'guardar');
  await js("sky.invoke('key','gemini','clave-de-prueba')", w);
  assert.ok(!fs.readFileSync(path.join(data, 'secrets.json'), 'utf8').includes('clave-de-prueba'));
});
await test('si Google está saturado al transcribir, prueba con otro modelo', async () => {
  const real = globalThis.fetch;
  const used = [];
  const model = (name) => ({ name: `models/${name}`, displayName: name, supportedGenerationMethods: ['generateContent'] });
  globalThis.fetch = async (u, o) => {
    if (!String(u).includes('generativelanguage')) return real(u, o);
    if (String(u).includes('/models?')) return Response.json({ models: [model('gemini-3.8-flash'), model('gemini-otro-flash')] });
    used.push(/models\/([^:]+)/.exec(u)[1]);
    return used.at(-1) === 'gemini-otro-flash' ? Response.json({ candidates: [{ content: { parts: [{ text: 'hola' }] } }] }) : Response.json({ error: { message: 'high demand' } }, { status: 503 });
  };
  try {
    assert.equal(await js("sky.invoke('transcribe', new Uint8Array([1, 2, 3]))"), 'hola');
    assert.deepEqual(used, ['gemini-3.1-flash-lite', 'gemini-3.5-flash-lite', 'gemini-3.8-flash', 'gemini-otro-flash']);
  } finally { globalThis.fetch = real; }
});
await test('en directo: oye, ve, actúa, contesta y se detiene', async () => {
  const before = fx.state().saved;
  await js("sky.invoke('update', { confirmAll: false, voiceMode: 'live' })");
  const num = (m, name) => Number(new RegExp(`\\[(\\d+)\\] \\w+ "${name}"`).exec(JSON.stringify(m).replaceAll('\\\\"', '"').replaceAll('\\"', '"'))?.[1]);
  let started = false;
  google.onMessage = (m, c) => {
    if (m.setup) c.send({ setupComplete: {} });
    if (m.realtimeInput?.video && !started) { started = true; c.send({ serverContent: { inputTranscription: { text: 'Guarda ' } } }); c.send({ serverContent: { inputTranscription: { text: 'esto' } } }); c.send({ toolCall: { functionCalls: [{ id: 'l1', name: 'look', args: {} }] } }); }
    const r = m.toolResponse?.functionResponses[0];
    if (r?.id === 'l1') c.send({ toolCall: { functionCalls: [{ id: 'l2', name: 'act', args: { actions: [{ do: 'click', id: num(r, 'Guardar') }] } }] } });
    if (r?.id === 'l2') c.send({ serverContent: { outputTranscription: { text: 'Ya está guardado.' }, modelTurn: { parts: [{ inlineData: { mimeType: 'audio/pcm;rate=24000', data: Buffer.alloc(4800).toString('base64') } }] }, turnComplete: true } });
  };
  await js("document.getElementById('mic').click()");
  await fx.is('saved', before + 1);
  await until(async () => /Ya está guardado/.test(await js("document.getElementById('bubble').textContent")), 'ver la respuesta');
  await until(() => google.seen.some((m) => m.realtimeInput?.audio), 'oír el micrófono');
  assert.match(google.seen[0].setup.systemInstruction.parts[0].text, /# En directo/);
  assert.equal(await mode(), 'mini');
  assert.match(await log(), /Guarda esto/);
  await until(async () => (await state()) === 'listening', 'seguir escuchando');
  await shot(panel, 'directo');
  await js("document.getElementById('halt').click()");
  await idle();
  await until(() => js("document.getElementById('card').hasAttribute('data-rest') || document.getElementById('card').dataset.mode === 'full'"), 'quedarse en reposo', 12000);
  await shot(panel, 'reposo');
  await js("sky.invoke('update', { voiceMode: 'turns' })");
});
const errorLog = () => { try { return fs.readFileSync(path.join(data, 'errores.log'), 'utf8'); } catch { return ''; } };
await test('sin errores en la consola', () => { assert.deepEqual(errors, []); assert.equal(errorLog(), ''); });
fx.close();
model.close();
live.close();
const code = finish();
// Sale por la misma vía que «Salir» en el menú: no debe colgarse ni dejar errores.
setTimeout(() => { console.log('FALLO no se cierra'); process.exit(1); }, 10000);
app.once('quit', () => { const e = errorLog(); if (e) console.log(`FALLO errores al salir\n${e}`); process.exit(e ? 1 : code); });
setTimeout(() => app.quit(), 900);
})().catch((e) => { console.log(e.stack); app.exit(1); });
