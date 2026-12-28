// Peticiones con errores legibles y reintentos solo donde repetir es seguro.
import fs from 'node:fs';
import path from 'node:path';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';

export const MIME = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.gif': 'image/gif', '.mp4': 'video/mp4', '.mov': 'video/quicktime', '.webm': 'video/webm', '.mkv': 'video/x-matroska', '.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.m4a': 'audio/mp4', '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.svg': 'image/svg+xml', '.json': 'application/json; charset=utf-8', '.srt': 'text/plain; charset=utf-8', '.md': 'text/plain; charset=utf-8' };
export const mime = (f) => MIME[path.extname(f).toLowerCase()] || 'application/octet-stream';
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

export async function request(url, { method, headers, body, raw, signal, timeout = 60000 } = {}, name = 'El servicio') {
  const verb = method || (body || raw ? 'POST' : 'GET');
  for (let i = 0; ; i++) {
    let r;
    try {
      r = await fetch(url, { method: verb, headers: { ...(body ? { 'Content-Type': 'application/json' } : {}), ...headers }, body: raw ?? (body && JSON.stringify(body)), signal: signal || AbortSignal.timeout(timeout) });
    } catch (e) {
      // Un envío que se corta puede haberse aceptado: repetirlo pagaría dos veces.
      if (verb === 'GET' && i < 2) { await wait(600 * (i + 1)); continue; }
      throw new Error(`${name} no responde (${e.cause?.code || e.name}). ${verb === 'GET' ? '' : 'Mira en su web si la petición entró antes de repetirla.'}`.trim());
    }
    if (r.ok) return r;
    if (i < 3 && (r.status === 429 || (verb === 'GET' && r.status >= 500))) { await wait(Math.min(15000, (+r.headers.get('retry-after') || i + 1) * 1000)); continue; }
    const t = await r.text();
    let msg = t.slice(0, 300);
    try { const j = JSON.parse(t), d = j.detail ?? j.error ?? j.message; msg = (Array.isArray(d) ? d.map((x) => `${(x.loc || []).slice(1).join('.')}: ${x.msg}`).join(' · ') : typeof d === 'object' ? d.message || JSON.stringify(d) : d || msg).slice(0, 500); } catch { /* texto suelto */ }
    if (r.status === 401 || r.status === 403) msg = `la clave no es válida o no tiene acceso (${msg})`;
    if (r.status === 404) msg = `no lo encuentra (${msg && msg !== 'null' ? msg : '404'})`;
    throw Object.assign(new Error(`${name}: ${msg}`), { status: r.status });
  }
}

export async function download(url, file, headers = {}, name = 'La descarga') {
  if (!/^https?:\/\//i.test(url)) throw new Error('Solo descargo direcciones http o https');
  const r = await request(url, { headers, timeout: 600000 }, name), tmp = `${file}.parte`;
  await pipeline(Readable.fromWeb(r.body), fs.createWriteStream(tmp));
  if (!fs.statSync(tmp).size) { fs.rmSync(tmp); throw new Error(`${name} ha llegado vacía`); }
  fs.renameSync(tmp, file);
  return file;
}
