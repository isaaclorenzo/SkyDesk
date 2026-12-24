// Arranca SkyDesk completo con un modelo simulado y maneja la ventana de prueba de principio a fin.
import { app, BrowserWindow } from 'electron';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fakeModel, openFixture, runner, until, sleep, OUT } from './util.js';

setTimeout(() => { console.log('TIEMPO TOTAL AGOTADO'); app.exit(1); }, 120000);
let diagnose;
const { test, finish } = runner('App completa', () => diagnose());
const report = async (log, sky, idle) => {
  console.log(`--- panel\n${await log()}\n--- último mensaje al modelo\n${JSON.stringify(seen.at(-1)?.messages.at(-1), (k, v) => (typeof v === 'string' ? v.slice(0, 3000) : v), 1).replaceAll('\\n', '\n')}`);
  await sky('stop');
  await idle();
};
const data = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-'));

let script = [];
const model = await fakeModel(() => script.shift());
const { seen } = model;
fs.writeFileSync(path.join(data, 'settings.json'), JSON.stringify(model.settings));
process.env.SKYDESK_DATA = data;

const fx = await openFixture();
await import('../../src/main/main.js');
(async () => {
const find = (part) => BrowserWindow.getAllWindows().find((w) => w.webContents.getURL().includes(part));
const panel = await until(() => { const w = find('panel.html'); return w?.isVisible() && !w.webContents.isLoading() && w; }, 'panel visible', 25000);
const js = (code, w = panel) => w.webContents.executeJavaScript(code);
const errors = [];
panel.webContents.on('console-message', (e) => { if (e.level === 'error') errors.push(e.message); });
const shot = async (w, name) => {
  await sleep(250); // el panel aún puede estar cambiando de tamaño
  fs.writeFileSync(path.join(OUT, `${name}.png`), (await w.webContents.capturePage()).toPNG());
};
const asked = () => js("document.querySelectorAll('.msg.user').length");
const ask = async (t) => {
  const n = await asked();
  await js(`{const i=document.getElementById('input');i.value=${JSON.stringify(t)};i.dispatchEvent(new Event('input'));document.getElementById('bar').requestSubmit()}`);
  await until(async () => (await asked()) > n, 'recibir la petición');
};
const state = () => js("document.getElementById('card').dataset.state");
const log = () => js("document.getElementById('log').innerText");
const idle = () => until(async () => (await state()) === 'idle', 'terminar', 30000);
diagnose = () => report(log, (c) => js(`sky.invoke('${c}')`), idle);
const allow = async (why) => {
  await until(() => js("!document.getElementById('confirm').hidden && !document.getElementById('allow').disabled"), `permiso para ${why}`, 15000);
  assert.ok((await js("document.getElementById('confirm').innerText")).includes(why));
  await js("document.getElementById('allow').click()");
};
await sleep(600);
await shot(panel, 'panel-vacio');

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
  assert.equal(seen[0].tools.length, 5);
  await shot(panel, 'panel-hecho');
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
  await ask('¿Sigues ahí?');
  await idle();
  assert.match(await log(), /Todo bien/);
});
await test('ajustes: carga, muestra el proveedor y guarda', async () => {
  await js("document.getElementById('gear').click()");
  const w = await until(() => { const x = find('settings.html'); return x && !x.webContents.isLoading() && x; }, 'ajustes');
  await until(() => js("document.querySelector('.state.ok')?.textContent", w), 'estado del proveedor');
  await shot(w, 'ajustes');
  await js("{const c=document.querySelector('[data-key=confirmAll]');c.click()}", w);
  await until(() => JSON.parse(fs.readFileSync(path.join(data, 'settings.json'))).confirmAll === true, 'guardar');
  await js("sky.invoke('key','gemini','clave-de-prueba')", w);
  assert.ok(!fs.readFileSync(path.join(data, 'secrets.json'), 'utf8').includes('clave-de-prueba'));
});
const errorLog = () => { try { return fs.readFileSync(path.join(data, 'errores.log'), 'utf8'); } catch { return ''; } };
await test('sin errores en la consola', () => { assert.deepEqual(errors, []); assert.equal(errorLog(), ''); });
fx.close();
model.close();
const code = finish();
// Sale por la misma vía que «Salir» en el menú: no debe colgarse ni dejar errores.
setTimeout(() => { console.log('FALLO no se cierra'); process.exit(1); }, 10000);
app.once('quit', () => { const e = errorLog(); if (e) console.log(`FALLO errores al salir\n${e}`); process.exit(e ? 1 : code); });
setTimeout(() => app.quit(), 900);
})().catch((e) => { console.log(e.stack); app.exit(1); });
