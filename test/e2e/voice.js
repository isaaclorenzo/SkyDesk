// Transcribe un audio en español con el modelo local, en una ventana oculta. Uso: electron test/e2e/voice.js [modelo]
import { app, BrowserWindow, net, protocol } from 'electron';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { OUT } from './util.js';

const model = process.argv.find((a) => a.startsWith('onnx-community/')) || 'onnx-community/whisper-base';
app.setPath('userData', path.join(os.tmpdir(), 'skydesk-voz'));
protocol.registerSchemesAsPrivileged([{ scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true } }]);
setTimeout(() => { console.log('TIEMPO AGOTADO'); app.exit(1); }, 280000);
app.whenReady().then(async () => {
  const root = path.join(import.meta.dirname, '..', '..');
  const mime = { '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.html': 'text/html' };
  protocol.handle('app', async (q) => {
    const rel = new URL(q.url).pathname.slice(1);
    const file = rel === 'blank.html' ? null : path.join(root, rel.startsWith('vendor/') || rel.startsWith('test/') ? rel : `src/renderer/${rel}`);
    const r = file ? await net.fetch(pathToFileURL(file).href) : new Response('<!doctype html>');
    return new Response(r.body, { headers: { 'Content-Type': mime[path.extname(rel)] || 'application/octet-stream' } });
  });
  const w = new BrowserWindow({ show: false, webPreferences: { sandbox: true, backgroundThrottling: false } });
  w.webContents.on('console-message', (e) => { if (e.level === 'error') console.log('consola:', e.message); });
  await w.loadURL('app://ui/blank.html');
  const r = await w.webContents.executeJavaScript(`(async () => {
    const t0 = performance.now();
    const raw = new Int16Array((await (await fetch('app://ui/test/fixtures/voz-es.wav')).arrayBuffer()).slice(46));
    const pcm = Float32Array.from(raw, (v) => v / 32768);
    const k = new Worker('app://ui/whisper-worker.js', { type: 'module' });
    const out = {};
    return new Promise((ok, ko) => {
      let t;
      k.onerror = (e) => ko(new Error(e.message));
      k.onmessage = ({ data: m }) => {
        if (m.error) ko(new Error(m.error));
        if (m.ready) { out.device = m.device; out.loadMs = Math.round(performance.now() - t0); t = performance.now(); k.postMessage({ id: 1, pcm, language: 'es' }); }
        if (m.id) { out.text = m.text; out.ms = Math.round(performance.now() - t); out.audioMs = Math.round(pcm.length / 16); ok(out); }
      };
      k.postMessage({ load: ${JSON.stringify(model)} });
    });
  })()`);
  console.log(model, r);
  fs.writeFileSync(path.join(OUT, 'voz.json'), JSON.stringify({ model, ...r }, null, 2));
  for (const word of ['navegador', 'vuelos', 'lisboa']) assert.ok(r.text.toLowerCase().includes(word), word);
  app.exit(0);
}).catch((e) => { console.log('FALLO', e.stack); app.exit(1); });
