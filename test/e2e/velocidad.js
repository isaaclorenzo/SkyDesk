// Cuánto tarda SkyDesk por su cuenta, sin contar el modelo: cada tarea se repite y se da la mediana.
import { app, nativeImage, screen, shell } from 'electron';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import * as win from '../../src/main/desktop/win32.js';
import { Desktop } from '../../src/main/desktop/desktop.js';
import { DEFAULTS } from '../../src/main/settings.js';
import { openFixture, sleep, OUT } from './util.js';

setTimeout(() => { console.log('TIEMPO TOTAL AGOTADO'); app.exit(1); }, 240000);
app.on('window-all-closed', () => {});
app.whenReady().then(async () => {
  const fx = await openFixture();
  const d = new Desktop({
    script: path.join(import.meta.dirname, '../../src/main/desktop/uia-host.js'),
    ownPids: () => [process.pid],
    displays: () => screen.getAllDisplays().map((x) => { const r = screen.dipToScreenRect(null, x.bounds); return { x: r.x, y: r.y, w: r.width, h: r.height }; }),
    encode: (px, width, height) => nativeImage.createFromBitmap(px, { width, height }).toJPEG(72),
    openUrl: (u) => shell.openExternal(u),
    emit: () => {},
    confirm: async () => true,
    settings: () => ({ ...DEFAULTS, autoScreenshot: false }),
  });
  const { signal } = new AbortController();
  const act = (...actions) => d.act({ actions }, signal);
  const id = (n) => [...d.rows.values()].find((x) => x.name === n).id;
  await act({ do: 'focus_window', target: 'SkyDesk Fixture' });
  await d.observe();
  const out = {};
  const bench = async (name, fn, times = 7) => {
    const t = [];
    for (let i = 0; i < times; i++) { const s = performance.now(); await fn(i); t.push(performance.now() - s); await sleep(60); }
    out[name] = Math.round(t.sort((a, b) => a - b)[times >> 1]);
  };
  // De qué se compone mirar y pulsar: así se ve dónde compensa afinar.
  const target = d.currentWindow();
  await bench('· lista de ventanas', () => { win.listWindows(); }, 15);
  await bench('· huella de la ventana', () => { d.pulse(); }, 15);
  await bench('· árbol de la ventana', () => d.uia.call('tree', { hwnds: [target], max: 700 }), 15);
  { const { ms, rows } = await d.uia.call('tree', { hwnds: [target], max: 700 }); console.log(`${rows.length} elementos: pedirlos ${Math.round(ms[0])} ms, leerlos ${Math.round(ms[1])} ms`); }
  await d.observe();
  await bench('· dónde está un botón', () => d.uia.call('act', { id: id('Activar'), action: 'rect' }), 15);
  await bench('· qué tiene el foco', () => d.uia.call('focused'), 15);
  await bench('mirar', () => d.observe());
  await bench('capturar', async () => d.screenshot());
  await bench('un clic', () => act({ do: 'click', id: id('Activar') }));
  await bench('rellenar un campo', (i) => act({ do: 'set_text', id: id('Nombre'), text: `Lucía ${i}` }));
  await bench('clic, escribir 200 letras y Tab', () => act({ do: 'click', id: id('Notas') }, { do: 'type', text: 'x'.repeat(200) }, { do: 'key', keys: 'tab' }));
  await bench('escribir 200 letras en un campo vacío', async () => { await act({ do: 'set_text', id: id('Notas'), text: '' }, { do: 'type', id: id('Notas'), text: 'x'.repeat(200) }); });
  await bench('lote de 6 clics alternos', () => act(...[0, 1, 2, 3, 4, 5].map((i) => ({ do: 'click', id: id(i % 2 ? 'Guardar' : 'Activar') }))));
  for (const [k, v] of Object.entries(out)) console.log(`${String(v).padStart(6)} ms  ${k}`);
  fs.writeFileSync(path.join(OUT, 'velocidad.json'), JSON.stringify(out, null, 2));
  if (process.env.VARIANTES) { // TEMPORAL
    console.log('ventana de prueba', JSON.stringify(await d.uia.call('variants', { hwnd: target }, 60000), null, 1));
    const page = path.join(OUT, 'pagina.html');
    fs.writeFileSync(page, `<!doctype html><title>Pagina grande</title>${Array.from({ length: 40 }, (_, i) => `<p>Texto ${i} <a href="#${i}">enlace ${i}</a> <button>Boton ${i}</button> <input aria-label="Campo ${i}"></p>`).join('')}`);
    spawn('cmd', ['/c', 'start', 'msedge', '--no-first-run', `--user-data-dir=${path.join(os.tmpdir(), 'skydesk-edge')}`, `file:///${page.replace(/\\/g, '/')}`], { stdio: 'ignore' });
    await sleep(9000);
    const e = win.listWindows().find((w) => /Pagina grande/.test(w.title));
    if (e) { await d.uia.call('variants', { hwnd: e.hwnd }, 60000); console.log('Edge', JSON.stringify(await d.uia.call('variants', { hwnd: e.hwnd }, 60000), null, 1)); } else console.log(win.listWindows().map((w) => w.title));
  }
  fx.close();
  d.dispose();
  app.exit(0);
}).catch((e) => { console.log('FALLO', e.stack); app.exit(1); });
