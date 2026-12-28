// Utilidades de las pruebas: proyecto de muestra, carpeta temporal y servidores falsos.
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

export const faro = () => JSON.parse(fs.readFileSync(new URL('../ejemplos/faro.json', import.meta.url)));
export const temp = (t) => { const d = fs.mkdtempSync(path.join(os.tmpdir(), 'anime-prueba-')); t.after(() => fs.rmSync(d, { recursive: true, force: true })); return d; };
/** Servidor falso: guarda lo que recibe y contesta lo que diga la función. */
export async function fake(t, answer) {
  const log = [];
  const s = http.createServer(async (req, res) => {
    const parts = []; for await (const c of req) parts.push(c);
    const raw = Buffer.concat(parts), type = req.headers['content-type'] || '', hit = { method: req.method, url: req.url, headers: req.headers, raw, body: type.includes('json') && raw.length ? JSON.parse(raw) : null };
    log.push(hit);
    const a = await answer(hit, `http://127.0.0.1:${s.address().port}`) ?? { status: 404, body: { detail: 'no existe' } };
    if (Buffer.isBuffer(a)) { res.writeHead(200, { 'content-type': 'application/octet-stream' }); return res.end(a); }
    const { status = 200, body = a } = 'body' in a ? a : { body: a };
    res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(body));
  });
  await new Promise((r) => s.listen(0, '127.0.0.1', r)); t.after(() => { s.closeAllConnections(); s.close(); });
  return { url: `http://127.0.0.1:${s.address().port}`, log };
}
export const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
