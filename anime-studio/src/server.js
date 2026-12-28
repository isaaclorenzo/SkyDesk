// El estudio en el navegador, solo para este equipo: escucha en 127.0.0.1 y rechaza páginas ajenas.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { pipeline } from 'node:stream/promises';
import { fileURLToPath } from 'node:url';
import { Project, home } from './project.js';
import { LOOKS } from './looks.js';
import { SIZES, MOVES, TEMPOS, DIRECTIONS, PALETTES, FPS, drawCard } from './gramatica.js';
import { catalog } from './models.js';
import { normalize, slug } from './scene.js';
import { compare } from './adapt.js';
import { direct } from './director.js';
import { pickWriter } from './llm.js';
import { learn, slugOf } from './importar.js';
import { mime } from './backends/http.js';

const WEB = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'web');
const CSP = "default-src 'self'; img-src 'self' data: blob:; media-src 'self' blob:; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'";
const bad = (m, status = 400) => Object.assign(new Error(m), { status });

async function json(req, max = 4e6) {
  let n = 0; const parts = [];
  for await (const c of req) { n += c.length; if (n > max) throw bad('La petición es demasiado grande', 413); parts.push(c); }
  try { return parts.length ? JSON.parse(Buffer.concat(parts)) : {}; } catch { throw bad('No es un JSON válido'); }
}
/** Guarda un archivo que llega en el cuerpo, con límite de tamaño. */
async function save(req, dir, name, types, max = 2e9) {
  const ext = path.extname(name || '').toLowerCase();
  if (!types.includes(ext)) throw bad(`Solo admito ${types.join(', ')}`);
  fs.mkdirSync(dir, { recursive: true });
  const f = path.join(dir, `entrada-${process.pid}-${Math.random().toString(36).slice(2)}${ext}`);
  let n = 0;
  try { await pipeline(req, async function* (s) { for await (const c of s) { n += c.length; if (n > max) throw bad('El archivo es demasiado grande', 413); yield c; } }, fs.createWriteStream(f)); } catch (e) { fs.rmSync(f, { force: true }); throw e; }
  return f;
}
function sendFile(req, res, file) {
  let st; try { st = fs.statSync(file); } catch { throw bad('No existe ese archivo', 404); }
  if (!st.isFile()) throw bad('No existe ese archivo', 404);
  const head = { 'Content-Type': mime(file), 'Cache-Control': 'no-cache', 'Accept-Ranges': 'bytes' }, m = /^bytes=(\d*)-(\d*)$/.exec(req.headers.range || '');
  if (m && (m[1] || m[2])) {
    const from = m[1] ? +m[1] : Math.max(0, st.size - +m[2]), to = m[1] && m[2] ? Math.min(+m[2], st.size - 1) : st.size - 1;
    if (from > to || from >= st.size) { res.writeHead(416, { 'Content-Range': `bytes */${st.size}` }); return res.end(); }
    res.writeHead(206, { ...head, 'Content-Range': `bytes ${from}-${to}/${st.size}`, 'Content-Length': to - from + 1 });
    return fs.createReadStream(file, { start: from, end: to }).pipe(res);
  }
  res.writeHead(200, { ...head, 'Content-Length': st.size });
  return fs.createReadStream(file).pipe(res);
}
const inside = (root, p) => { const r = fs.realpathSync(root), f = path.resolve(r, p); let real; try { real = fs.realpathSync(f); } catch { throw bad('No existe ese archivo', 404); } if (real !== r && !real.startsWith(r + path.sep)) throw bad('Ese archivo está fuera del proyecto', 403); return real; };

export function createStudio({ root = home(), env = process.env, write } = {}) {
  const busy = new Set();
  const open = (id, rehearsal) => { if (!/^[a-z0-9][a-z0-9_-]*$/.test(id)) throw bad('Ese proyecto no existe', 404); const dir = path.join(root, id); if (!fs.existsSync(path.join(dir, 'proyecto.json'))) throw bad('Ese proyecto no existe', 404); return new Project(dir, { rehearsal, env }); };
  const list = () => (fs.existsSync(root) ? fs.readdirSync(root, { withFileTypes: true }) : []).filter((d) => d.isDirectory() && fs.existsSync(path.join(root, d.name, 'proyecto.json'))).map((d) => { const f = path.join(root, d.name, 'proyecto.json'); let j = {}; try { j = JSON.parse(fs.readFileSync(f)); } catch { /* se ve al abrirlo */ } return { id: d.name, title: j.title || d.name, scenes: j.scenes?.length || 0, look: j.settings?.look, at: fs.statSync(f).mtimeMs }; }).sort((a, b) => b.at - a.at);
  const rel = (p, f) => (f ? path.relative(p.dir, f).split(path.sep).join('/') : null);
  const modelInfo = (m) => ({ id: m.id, name: m.name, family: m.family || 'Propio', check: m.check, best: m.best || '', dur: m.dur, aspects: m.aspects, res: m.res, refs: m.refs, audio: m.audio, cuts: m.cuts, maxShots: m.maxShots, backend: m.via?.backend || 'higgsfield' });
  /** Todo lo que la ventana necesita de un proyecto, con rutas relativas y sin direcciones firmadas. */
  function view(p, over) {
    const st = p.state, c = p.compile(over);
    for (const s of c.scenes) s.scene.look = { id: s.scene.look.id, name: s.scene.look.name };
    return {
      data: p.data, compiled: c, models: Object.values(p.models).map(modelInfo), image: p.imageService().backend, rehearsal: p.rehearsal,
      images: Object.fromEntries(Object.entries({ ...p.data.images, ...st.images }).map(([k, v]) => [k, { file: v.file ? rel(p, path.resolve(p.dir, v.file)) : null, id: v.id || null, remote: !!v.url }])),
      takes: Object.fromEntries(Object.entries(st.takes).map(([k, v]) => [k, { status: v.status, version: v.version, model: v.model, backend: v.backend, file: rel(p, v.file), contact: rel(p, v.contact), warn: v.warn || [], error: v.error, cut: v.cut, inspection: v.inspection }])),
      seen: Object.fromEntries(Object.entries(st.scenes || {}).map(([k, v]) => [k, v.observed_exit])), voices: Object.keys(st.voices || {}), backends: Object.fromEntries(c.takes.map((t) => [t.id, p.backendOf(t)])),
    };
  }
  const once = async (key, fn) => { if (busy.has(key)) throw bad('Ya estoy con eso: espera a que termine', 409); busy.add(key); try { return await fn(); } finally { busy.delete(key); } };

  async function api(req, res, url) {
    const parts = url.pathname.split('/').filter(Boolean).slice(1), q = url.searchParams, verb = req.method, ok = (v) => { res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' }); res.end(JSON.stringify(v)); };
    if (parts[0] === 'inicio' && verb === 'GET') return ok({ projects: list(), looks: LOOKS.map(({ id, name, colors, look, medium }) => ({ id, name, colors, look, medium })), palettes: PALETTES, tempos: TEMPOS, directions: DIRECTIONS, fps: FPS, sizes: Object.keys(SIZES), moves: MOVES, writer: pickWriter(env), root });
    if (parts[0] === 'carta' && verb === 'GET') return ok(drawCard());
    if (parts[0] !== 'proyectos') throw bad('No existe', 404);
    if (parts.length === 1 && verb === 'POST') {
      const b = await json(req), start = b.example ? JSON.parse(fs.readFileSync(path.join(WEB, '..', 'ejemplos', 'faro.json'))) : { title: String(b.title || 'Sin título') }, base = slug(start.title);
      let id = base; for (let i = 2; fs.existsSync(path.join(root, id)); i++) id = `${base}_${i}`;
      const made = Project.create(path.join(root, id), start);
      if (LOOKS.some((l) => l.id === b.look)) { const d = made.data; d.settings.look = b.look; made.save(d); }
      return ok({ id });
    }
    const id = parts[1], act = parts[2], p = open(id, q.get('ensayo') === '1');
    if (!act && verb === 'GET') return ok(view(p, { model: q.get('modelo') || undefined }));
    if (!act && verb === 'PUT') { const d = await json(req); if (!d || typeof d !== 'object' || !Array.isArray(d.scenes) && !Array.isArray(d.episodes)) throw bad('Al proyecto le faltan las escenas'); p.save(d); return ok(view(p)); }
    if (act === 'archivo' && verb === 'GET') return sendFile(req, res, inside(p.dir, q.get('ruta') || ''));
    if (act === 'comparar' && verb === 'GET') { const d = p.data, raw = (d.episodes || [{ scenes: d.scenes }]).flatMap((e) => e.scenes).find((s) => s.id === q.get('escena')); if (!raw) throw bad('No existe esa escena', 404); return ok(compare(normalize(raw, d), Object.values(p.models)).map(({ notes, ...x }) => ({ ...x, notes: (notes || []).map((n) => n.msg) }))); }
    if (verb !== 'POST') throw bad('No existe', 404);
    if (act === 'dirigir') {
      const b = await json(req);
      if (!b.request?.trim()) throw bad('Cuéntame qué quieres ver');
      return once(`${id}:dirigir`, async () => {
        res.writeHead(200, { 'Content-Type': 'application/x-ndjson; charset=utf-8', 'Cache-Control': 'no-store' });
        const say = (v) => res.write(`${JSON.stringify(v)}\n`), stop = new AbortController();
        res.on('close', () => { if (!res.writableEnded) stop.abort(); });
        try { const r = await direct({ request: b.request, seconds: +b.seconds || undefined, project: p.data, models: p.models, env, signal: stop.signal, onStep: (s) => say({ step: s }), ...(write ? { write } : {}) }); p.save(r.project); say({ done: true, note: r.note, issues: r.issues.length, rounds: r.rounds }); } catch (e) { say({ error: e.message }); }
        res.end();
      });
    }
    if (act === 'imagen') { const f = await save(req, path.join(p.out, 'Disenos'), q.get('archivo'), ['.png', '.jpg', '.jpeg', '.webp'], 5e7); try { p.setImage(q.get('nombre') || '', { file: f }); } finally { fs.rmSync(f, { force: true }); } return ok(view(p)); }
    if (act === 'recibir') { p.take(q.get('toma')); return once(`${id}:${q.get('toma')}`, async () => { const f = await save(req, path.join(p.out, 'Tomas'), q.get('archivo'), ['.mp4', '.mov', '.webm', '.mkv']); try { await p.receive(q.get('toma'), f); } finally { fs.rmSync(f, { force: true }); } return ok(view(p)); }); }
    const b = await json(req);
    if (act === 'ruta') return ok(p.preview(b.ids));
    if (act === 'dibujar') return once(`${id}:imagen`, async () => ok({ ...await p.sendPictures(b.ids, { yes: b.yes === true }), view: view(p) }));
    if (act === 'rodar') return once(`${id}:rodar`, async () => ok({ ...await p.sendTakes(b.ids, { yes: b.yes === true }), view: view(p) }));
    if (act === 'recoger') return once(`${id}:recoger`, async () => ok({ ...await p.poll(), view: view(p) }));
    if (act === 'limpiar') return once(`${id}:${b.id}`, async () => { await p.clean(b.id, { at: Number.isFinite(b.at) ? b.at : undefined }); return ok(view(p)); });
    if (act === 'aprobar') { p.approve(b.id); return ok(view(p)); }
    if (act === 'repetir') { p.redo(b.id); return ok(view(p)); }
    if (act === 'visto') { p.observe(b.id, b.facts || {}); return ok(view(p)); }
    if (act === 'modelo') { const { profile, notes } = await learn(b.ref || '', env), key = b.id ? slug(b.id) : slugOf(b.ref); p.addModel(key, profile); return ok({ id: key, notes, view: view(p) }); }
    if (act === 'montar') return once(`${id}:montar`, async () => { const r = await p.edit({ partial: b.partial === true, burn: b.burn === true, original: b.original === true }); return ok({ ...r, file: rel(p, r.file), contact: rel(p, r.contact), subtitles: rel(p, r.subtitles) }); });
    throw bad('No existe', 404);
  }

  const server = http.createServer(async (req, res) => {
    res.setHeader('X-Content-Type-Options', 'nosniff'); res.setHeader('Referrer-Policy', 'no-referrer'); res.setHeader('Content-Security-Policy', CSP); res.setHeader('Cross-Origin-Resource-Policy', 'same-origin');
    try {
      // Host y Origin propios: ni otra web ni un dominio que apunte aquí pueden usar el estudio.
      const port = server.address().port, mine = [`127.0.0.1:${port}`, `localhost:${port}`];
      if (!mine.includes(req.headers.host)) throw bad('Dirección no permitida', 403);
      if (req.method !== 'GET' && (!mine.some((h) => req.headers.origin === `http://${h}`) || req.headers['x-anime'] !== '1')) throw bad('Petición no permitida', 403);
      const url = new URL(req.url, `http://${req.headers.host}`);
      if (url.pathname.startsWith('/api/')) return await api(req, res, url);
      if (req.method !== 'GET') throw bad('No existe', 404);
      return sendFile(req, res, inside(WEB, url.pathname === '/' ? 'index.html' : decodeURIComponent(url.pathname).slice(1)));
    } catch (e) {
      if (res.headersSent) return res.end();
      res.writeHead(e.status || 500, { 'Content-Type': 'application/json; charset=utf-8' });
      return res.end(JSON.stringify({ error: e.message }));
    }
  });
  return server;
}
export function serve({ port = 4173, ...o } = {}) {
  const s = createStudio(o);
  return new Promise((ok, no) => { s.once('error', (e) => { if (e.code === 'EADDRINUSE' && port) { s.listen(0, '127.0.0.1', () => ok(s)); } else no(e); }); s.listen(port, '127.0.0.1', () => ok(s)); });
}
