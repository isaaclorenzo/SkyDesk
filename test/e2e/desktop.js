// Prueba el control real de Windows contra una ventana de prueba.
import { app, nativeImage, screen, shell } from 'electron';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { Desktop } from '../../src/main/desktop/desktop.js';
import * as win from '../../src/main/desktop/win32.js';
import { DEFAULTS } from '../../src/main/settings.js';
import { openFixture, outsider, runner, sleep, OUT } from './util.js';

setTimeout(() => { console.log('TIEMPO TOTAL AGOTADO'); app.exit(1); }, 150000);
app.on('window-all-closed', () => {});
// Electron no llega a «ready» mientras el módulo principal siga esperando: todo va en una función.
app.whenReady().then(async () => {
const run = runner('Escritorio', async () => { console.log((await d.observe().catch((e) => ({ text: e.stack }))).text); });
const { finish } = run;
// Cada prueba empieza con la ventana delante y recién leída, para que un fallo no arrastre a las demás.
const test = (title, fn) => run.test(title, async () => { await focus(); await fn(fx.state()); });
const fx = await openFixture();
const settings = { ...DEFAULTS, excluded: [...DEFAULTS.excluded] };
let answer = false;
const asked = [];
let terminal = 0;
const d = new Desktop({
  script: path.join(import.meta.dirname, '../../src/main/desktop/uia-host.js'),
  ownPids: () => [process.pid],
  displays: () => screen.getAllDisplays().map((x) => { const r = screen.dipToScreenRect(null, x.bounds); return { x: r.x, y: r.y, w: r.width, h: r.height }; }),
  encode: (px, width, height) => nativeImage.createFromBitmap(px, { width, height }).toJPEG(80),
  openUrl: (u) => shell.openExternal(u),
  emit: () => {},
  // La ventana de prueba pertenece a powershell.exe: SkyDesk pregunta antes de escribir en ella, y aquí se le permite.
  confirm: async (q) => { if (q.why.includes('terminal')) { terminal++; return true; } asked.push(q.why); return answer; },
  settings: () => settings,
});
const signal = () => new AbortController().signal;
const id = (name, type) => { const r = [...d.rows.values()].find((x) => x.name === name && (!type || x.type === type)); assert.ok(r, `no veo ${name}`); return r.id; };
const act = async (...actions) => { d.watch(true); try { const r = await d.act({ actions }, signal()); console.log(r.text.split('<pantalla>')[0].trim().replace(/^/gm, '     ')); return r; } finally { d.watch(false); } };
const focus = async () => { const { text } = await d.act({ actions: [{ do: 'focus_window', target: 'SkyDesk Fixture' }] }, signal()); assert.ok(text.includes(': ok'), text); };

await test('ve la ventana y sus controles', async () => {
  const { text } = await d.observe();
  console.log(text);
  for (const n of ['Nombre', 'Notas', 'Guardar', 'Enviar', 'Activar', 'Lista']) assert.ok(text.includes(`"${n}"`), n);
  assert.match(text, /"Clave" \(contraseña\)/);
  assert.ok(!text.includes('hunter2'));
});
await test('ids estables entre lecturas', async () => { const a = id('Guardar'); await d.observe(); assert.equal(id('Guardar'), a); });
await test('clic', async (s) => { await act({ do: 'click', id: id('Guardar') }); await fx.is('saved', s.saved + 1); });
await test('lote: rellenar, escribir con acentos y emoji, marcar y guardar', async (s) => {
  const r = await act({ do: 'set_text', id: id('Nombre'), text: 'Begoña' }, { do: 'type', id: id('Notas'), text: '¿Qué tal, Íñigo? 🚀\nSegunda línea' }, { do: 'click', id: id('Activar') }, { do: 'click', id: id('Guardar') });
  assert.ok(!r.text.includes('ERROR'), r.text);
  await fx.is('name', 'Begoña');
  await fx.is('notes', '¿Qué tal, Íñigo? 🚀\r\nSegunda línea');
  await fx.is('check', true);
  assert.equal(terminal, 2);
  await fx.is('saved', s.saved + 1);
});
await test('teclas: seleccionar todo y sustituir', async () => {
  await act({ do: 'click', id: id('Nombre') }, { do: 'key', keys: 'ctrl+a' }, { do: 'type', text: 'Otro' });
  await fx.is('name', 'Otro');
});
await test('doble clic y clic derecho', async () => {
  await act({ do: 'double_click', id: id('Zona') }, { do: 'wait', amount: 600 }, { do: 'right_click', id: id('Zona') });
  await fx.is('double', 1); await fx.is('context', 1);
});
await test('lee textos completos y la selección, nunca la contraseña', async () => {
  const value = async (n) => (await d.uia.call('act', { id: id(n), action: 'text' })).text;
  assert.match(await value('Notas'), /Íñigo\? 🚀\r?\n?\r?Segunda línea/);
  assert.equal(await value('Clave'), '');
  await act({ do: 'click', id: id('Nombre') }, { do: 'key', keys: 'ctrl+a' });
  assert.equal((await d.uia.call('selection')).text, 'Otro');
  await d.noteContext();
  await d.observe();
  const c = d.takeContext();
  console.log(c);
  assert.match(c, /texto seleccionado: «Otro»\nbajo el ratón: \[\d+\] "Nombre"/);
  assert.equal(d.takeContext(), '');
  assert.match(await d.read({ id: id('Notas') }), /Segunda línea/);
  assert.ok((await d.read()).length > 3);
});
await test('espera a que aparezca o desaparezca un texto', async () => {
  const t = performance.now();
  const r = await act({ do: 'click', id: id('Cargar') }, { do: 'wait_for', text: 'DESCARGA terminada', amount: 6000 }, { do: 'wait_for', text: 'en espera', gone: true });
  assert.ok(!r.text.includes('ERROR'), r.text);
  assert.ok(performance.now() - t > 1100);
  assert.match((await act({ do: 'wait_for', text: 'esto no existe', amount: 600 })).text, /ERROR «esto no existe» no ha aparecido/);
});
await test('se entera de que el usuario ha hecho el paso', async () => {
  const w = d.waitChange(signal(), undefined, 6000);
  await sleep(500);
  const p = outsider("[System.Windows.Forms.SendKeys]::SendWait('%{F1}'); [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point 428, 203; $s='[DllImport(\"user32.dll\")] public static extern void mouse_event(int f,int x,int y,int d,int e);'; Add-Type -MemberDefinition $s -Name M -Namespace W; [W.M]::mouse_event(2,0,0,0,0); [W.M]::mouse_event(4,0,0,0,0)");
  assert.equal(await w, true);
  p.kill();
  assert.equal(await d.waitChange(signal(), undefined, 1200), false);
});
await test('clic por coordenadas de la vista', async (s) => {
  const r = d.rows.get(id('Guardar'));
  const p = d.toView(r.x + r.w / 2, r.y + r.h / 2);
  await act({ do: 'click', ...p });
  await fx.is('saved', s.saved + 1);
});
await test('clic por coordenadas 0-1000 (Gemini)', async (s) => {
  d.norm = true;
  await d.observe();
  const r = d.rows.get(id('Guardar'));
  await act({ do: 'click', ...d.toView(r.x + r.w / 2, r.y + r.h / 2) });
  d.norm = false;
  await fx.is('saved', s.saved + 1);
});
await test('lleva a la vista un elemento fuera de la lista y desplaza con la rueda', async () => {
  const r = await act({ do: 'scroll', id: id('Elemento 3'), direction: 'down', amount: 30 });
  assert.ok(!r.text.includes('ERROR'), r.text);
  assert.ok(r.text.includes('Elemento 60'), 'la lista no llegó al final');
  await act({ do: 'click', id: id('Elemento 60') });
  await fx.is('tail', 60);
});
await test('no escribe contraseñas', async () => {
  const r = await act({ do: 'type', id: id('Clave'), text: 'abc' });
  assert.match(r.text, /ERROR Es un campo de contraseña/);
  assert.equal(fx.state().password, 'hunter2');
});
await test('enviar pide permiso, y sin permiso no envía', async (s) => {
  answer = false;
  const r = await act({ do: 'click', id: id('Enviar') }, { do: 'click', id: id('Guardar') });
  assert.match(r.text, /no ha dado permiso/);
  assert.match(r.text, /1 acciones siguientes sin ejecutar/);
  await sleep(300);
  assert.equal(fx.state().sent, 0);
  assert.equal(fx.state().saved, s.saved);
  assert.deepEqual(asked, ['enviar algo']);
});
await test('por coordenadas también pide permiso', async () => {
  const r = d.rows.get(id('Enviar'));
  await act({ do: 'click', ...d.toView(r.x + r.w / 2, r.y + r.h / 2) });
  await sleep(200);
  assert.equal(fx.state().sent, 0);
  assert.equal(asked.length, 2);
});
await test('con permiso, envía una vez', async () => { answer = true; await act({ do: 'click', id: id('Enviar') }); await fx.is('sent', 1); });
await test('un diálogo modal se ve y se cierra', async () => {
  const r = await act({ do: 'click', id: id('Aviso') });
  assert.match(r.text, /Aviso modal/);
  const r2 = await act({ do: 'key', keys: 'enter' });
  assert.match(r2.text, /ventana activa: "SkyDesk Fixture"/);
});
await test('si la ventana se atasca al leerla, vuelve a mirar', async () => {
  const real = d.uia.call;
  let limit;
  d.uia.call = function call(cmd, args, ms) {
    if (cmd !== 'tree' || limit) return real.call(this, cmd, args, ms);
    limit = ms;
    this.stop(); // como al agotarse el tiempo
    return Promise.reject(new Error('La ventana no responde a la lectura de interfaz'));
  };
  try {
    const o = await d.observe({ settle: true, signal: signal() });
    assert.match(o.text, /"Guardar"/);
    assert.doesNotMatch(o.text, /no responde/);
    assert.ok(limit < 4000, `esperaría ${limit} ms`);
  } finally { d.uia.call = real; }
});
await test('encadena pasos por el nombre, también dentro de una ventana que aún no existe', async (s) => {
  const r = await act({ do: 'click', target: 'Notice|Aviso' }, { do: 'click', target: 'Aceptar|OK' }, { do: 'set_text', target: 'Nombre', text: 'Por nombre' }, { do: 'click', target: 'guardar' });
  assert.ok(!r.text.includes('ERROR'), r.text);
  await fx.is('name', 'Por nombre');
  await fx.is('saved', s.saved + 1);
  const t = performance.now();
  assert.match((await act({ do: 'click', target: 'Botón imaginario' })).text, /No veo nada que se llame «Botón imaginario»/);
  assert.ok(performance.now() - t < 4000);
});
await test('por el nombre valen las mismas reglas: ni contraseñas ni envíos sin permiso', async (s) => {
  answer = false;
  const n = asked.length;
  assert.match((await act({ do: 'click', target: 'Enviar' })).text, /no ha dado permiso/);
  assert.equal(asked.length, n + 1);
  assert.match((await act({ do: 'type', target: 'Clave', text: 'abc' })).text, /ERROR/);
  assert.equal(fx.state().password, 'hunter2');
  assert.equal(fx.state().sent, s.sent);
});
await test('un texto largo entra entero, en su sitio y sin pisar lo que había', async () => {
  const long = 'Línea con acentos y ñ. '.repeat(9);
  await act({ do: 'set_text', id: id('Notas'), text: '' }, { do: 'type', id: id('Notas'), text: long }, { do: 'type', text: 'Fin' });
  await fx.is('notes', `${long}Fin`);
  await act({ do: 'set_text', id: id('Notas'), text: 'Antes. ' }, { do: 'click', id: id('Notas') }, { do: 'key', keys: 'ctrl+end' }, { do: 'type', text: long });
  await fx.is('notes', `Antes. ${long}`);
  // Sin decir el campo: va al que tiene el foco.
  await act({ do: 'set_text', id: id('Notas'), text: '' }, { do: 'click', id: id('Notas') }, { do: 'type', text: long }, { do: 'type', text: 'Otro fin' });
  await fx.is('notes', `${long}Otro fin`);
});
await test('la pantalla que devuelve ya trae el efecto de lo que hizo', async () => {
  for (let i = 0; i < 6; i++) {
    const was = fx.state().check;
    await act({ do: 'click', id: id('Activar') });
    await fx.is('check', !was);
    assert.match(d.sent.text, was ? /"Activar" sin marcar/ : /"Activar" marcado/);
  }
});
await test('id inexistente falla sin tocar nada', async () => { assert.match((await act({ do: 'click', id: 99999 })).text, /ya no está en pantalla/); });
await test('no sustituye texto sin saber en qué campo', async () => {
  const before = fx.state().name;
  assert.match((await act({ do: 'set_text', text: 'borrado' })).text, /necesita id/);
  assert.equal(fx.state().name, before);
});
await test('captura con la contraseña tapada', async () => {
  await d.observe();
  const t = performance.now();
  const jpg = d.screenshot();
  console.log(`     captura: ${Math.round(performance.now() - t)} ms, ${jpg.length} bytes, ${d.view.iw}x${d.view.ih}`);
  fs.writeFileSync(path.join(OUT, 'captura.jpg'), jpg);
  const img = nativeImage.createFromBuffer(jpg);
  const bmp = img.toBitmap();
  const r = d.rows.get(id('Clave'));
  const c = { x: Math.round(((r.x + r.w / 2 - d.view.x) / d.view.w) * d.view.iw), y: Math.round(((r.y + r.h / 2 - d.view.y) / d.view.h) * d.view.ih) };
  const o = (c.y * img.getSize().width + c.x) * 4;
  assert.ok(bmp[o] < 24 && bmp[o + 1] < 24 && bmp[o + 2] < 24, `no está en negro: ${bmp.subarray(o, o + 3).join()}`);
});
await test('app excluida: ni se ve ni se toca', async (s) => {
  const g = id('Guardar');
  settings.excluded.push('powershell.exe');
  try {
  const o = await d.observe();
  assert.ok(!o.text.includes('Guardar') && !o.image);
  assert.match((await act({ do: 'click', id: g })).text, /ERROR/);
  await sleep(200);
  assert.equal(fx.state().saved, s.saved);
  } finally { settings.excluded.pop(); }
});
await test('cede el control si el usuario mueve el ratón', async (s) => {
  const p = outsider("Start-Sleep -Milliseconds 300; [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point 900, 600; $s='[DllImport(\"user32.dll\")] public static extern void mouse_event(int f,int x,int y,int d,int e);'; Add-Type -MemberDefinition $s -Name M -Namespace W; [W.M]::mouse_event(1,40,0,0,0)");
  const r = await act({ do: 'wait', amount: 5000 }, { do: 'wait', amount: 5000 }, { do: 'click', id: id('Guardar') });
  p.kill();
  assert.match(r.text, /interrumpido, el usuario/);
  assert.equal(fx.state().saved, s.saved);
});
await test('Esc dos veces detiene', async () => {
  const c = new AbortController();
  d.onDoubleEsc = () => c.abort();
  d.watch(true);
  const p = outsider("$s='[DllImport(\"user32.dll\")] public static extern void keybd_event(byte v,byte s,int f,int e);'; Add-Type -MemberDefinition $s -Name K -Namespace W; 1..2 | % { [W.K]::keybd_event(27,0,0,0); Start-Sleep -Milliseconds 90; [W.K]::keybd_event(27,0,2,0); Start-Sleep -Milliseconds 120 }");
  const t = performance.now();
  await assert.rejects((async () => { for (let i = 0; i < 6; i++) await d.act({ actions: [{ do: 'wait', amount: 3000 }] }, c.signal); })(), /Detenido/);
  console.log(`     detenido a los ${Math.round(performance.now() - t)} ms`);
  d.watch(false);
  p.kill();
});
await test('abre una app del menú Inicio', async () => {
  const apps = await d.apps();
  console.log(`     ${apps.length} apps`);
  const name = ['Notepad', 'Bloc de notas', 'WordPad', 'Paint'].find((n) => apps.some((a) => a.Name === n));
  assert.ok(name, apps.map((a) => a.Name).join(', '));
  const r = await act({ do: 'open_app', target: name });
  assert.ok(!r.text.includes('ERROR'), r.text);
  console.log(r.text.split('\n').slice(1, 30).join('\n'));
  assert.ok(d.rows.size > 3, 'no se lee la app abierta');
});
await test('abrir una app que ya está delante no hace esperar', async () => {
  const app = (await d.apps()).find((a) => /^(Settings|Configuración|Calculator|Calculadora)$/.test(a.Name))?.Name;
  assert.ok(app, 'no hay ninguna app de ventana única');
  assert.ok(!(await act({ do: 'open_app', target: app })).text.includes('ERROR'));
  await sleep(1500);
  const t = performance.now();
  assert.ok(!(await act({ do: 'open_app', target: app })).text.includes('ERROR'));
  const ms = Math.round(performance.now() - t);
  console.log(`     ${app}: ${ms} ms`);
  assert.ok(ms < 5000, `${ms} ms`);
  await act({ do: 'key', keys: 'alt+f4' });
});
await test('abre una carpeta del usuario', async () => {
  const r = await act({ do: 'open_app', target: 'Descargas' });
  assert.ok(!r.text.includes('ERROR'), r.text);
  assert.match(win.windowInfo(d.currentWindow()).process, /explorer\.exe/i);
  await act({ do: 'key', keys: 'alt+f4' });
});
await test('velocidad de lectura', async () => {
  const ts = [];
  for (let i = 0; i < 8; i++) { const t = performance.now(); await d.readRows(); ts.push(Math.round(performance.now() - t)); }
  console.log(`     lecturas: ${ts.join(', ')} ms`);
  assert.ok(ts.sort((a, b) => a - b)[4] < 700);
});
fx.close();
d.dispose();
app.exit(finish());
}).catch((e) => { console.log(e.stack); app.exit(1); });
