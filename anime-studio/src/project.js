// Un proyecto en disco: la obra en proyecto.json (se edita) y lo que ha pasado en estado.json (lo lleva el programa).
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { catalog } from './models.js';
import { compile } from './episode.js';
import { slug } from './scene.js';
import { editPlan } from './montage.js';
import { fill, values } from './backends/plantilla.js';
import { download } from './backends/http.js';
import * as fal from './backends/fal.js';
import * as replicate from './backends/replicate.js';
import * as comfy from './backends/comfy.js';
import * as simulado from './backends/simulado.js';
import { videoRequests, imageRequests } from './backends/higgsfield.js';
import { finish, inspect, lastFrame } from './media/finish.js';
import { contact } from './media/contact.js';
import { assemble } from './media/edit.js';
import { probe } from './media/ff.js';

const BACK = { fal, replicate, comfy };
const read = (f, d) => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch (e) { if (e.code === 'ENOENT') return d; throw new Error(`${path.basename(f)} no es un JSON válido: ${e.message}`); } };
const write = (f, v) => { const t = `${f}.${process.pid}.parte`; fs.writeFileSync(t, `${JSON.stringify(v, null, 2)}\n`); fs.renameSync(t, f); };
export const home = () => process.env.ANIME_DIR || path.join(os.homedir(), 'Anime Studio');
const NAME = /^[a-z0-9][a-z0-9_-]{0,63}$/i;

export class Project {
  /** rehearsal: ensayo gratis con tomas simuladas, en su propia carpeta para no mezclarse con lo real. */
  constructor(dir, { rehearsal = false, env = process.env } = {}) {
    this.dir = path.resolve(dir); this.env = env; this.rehearsal = rehearsal;
    if (!fs.existsSync(this.at('proyecto.json'))) throw new Error(`No hay ningún proyecto en ${this.dir}`);
    this.out = rehearsal ? this.at('Ensayo') : this.dir;
    this.stateFile = path.join(this.out, 'estado.json');
  }
  static create(dir, data = {}) {
    const file = path.join(dir, 'proyecto.json');
    if (fs.existsSync(file)) throw new Error(`Ya hay un proyecto en ${dir}`);
    fs.mkdirSync(dir, { recursive: true });
    write(file, { title: 'Sin título', brief: '', settings: { model: 'kling_4_5_preview', resolution: '1080p', aspect: '16:9', language: 'ja', look: 'modern_tv' }, shared: {}, cast: {}, places: {}, props: {}, scenes: [], ...data });
    return new Project(dir);
  }
  at(...p) { return path.join(this.dir, ...p); }
  folder(...p) { const d = path.join(this.out, ...p); fs.mkdirSync(d, { recursive: true }); return d; }
  get data() { return read(this.at('proyecto.json')); }
  save(data) { fs.mkdirSync(this.at('Copias'), { recursive: true }); fs.copyFileSync(this.at('proyecto.json'), this.at('Copias', `proyecto-${new Date().toISOString().replace(/[:.]/g, '-')}.json`)); const old = fs.readdirSync(this.at('Copias')).sort(); old.slice(0, -30).forEach((f) => fs.rmSync(this.at('Copias', f))); write(this.at('proyecto.json'), data); }
  get state() { return read(this.stateFile, { images: {}, takes: {}, scenes: {}, voices: {} }); }
  /** Todo cambio de estado relee el archivo: la ventana y la consola pueden trabajar a la vez. */
  mutate(fn) { fs.mkdirSync(this.out, { recursive: true }); const s = this.state; for (const k of ['images', 'takes', 'scenes', 'voices']) s[k] ??= {}; const r = fn(s); write(this.stateFile, s); return r; }
  get models() { return catalog(this.at('modelos.json')); }
  addModel(id, profile) { const f = this.at('modelos.json'), all = read(f, {}); all[id] = profile; const probeAll = `${f}.prueba`; write(probeAll, all); try { catalog(probeAll); } finally { fs.rmSync(probeAll, { force: true }); } write(f, all); }

  compile(over = {}) {
    const data = this.data;
    if (over.model) { data.settings = { ...data.settings, model: over.model }; for (const s of [...(data.scenes || []), ...(data.episodes || []).flatMap((e) => e.scenes)]) delete s.model; }
    return compile(data, this.models, this.state);
  }
  backendOf(take) { return this.rehearsal ? 'simulado' : this.models[take.model]?.via?.backend || this.data.settings?.backend || 'higgsfield'; }
  take(id, c = this.compile()) { const t = c.takes.find((x) => x.id === id); if (!t) throw new Error(`No existe la toma «${id}»`); return t; }

  // ——— Imágenes
  setImage(name, value) {
    if (!NAME.test(name)) throw new Error('El nombre de la imagen solo admite letras, números, guion y guion bajo');
    const v = {};
    if (value.id) v.id = String(value.id);
    if (value.url) { if (!/^https:\/\//.test(value.url)) throw new Error('La dirección de la imagen debe ser https'); v.url = value.url; }
    if (value.file) {
      const src = path.resolve(this.dir, value.file), ext = path.extname(src).toLowerCase();
      if (!['.png', '.jpg', '.jpeg', '.webp'].includes(ext)) throw new Error('La imagen debe ser PNG, JPG o WebP');
      const dst = path.join(this.folder('Disenos'), `${name}${ext}`);
      if (src !== dst) fs.copyFileSync(src, dst);
      v.file = dst;
    }
    if (!Object.keys(v).length) throw new Error('Falta el archivo, la dirección o el identificador de la imagen');
    return this.mutate((s) => (s.images[name] = { ...(value.file ? {} : s.images[name]), ...v }));
  }
  async media(ref, backend) {
    const s = this.state, tail = ref.startsWith('ultimo:');
    const img = tail ? this.tail(ref.slice(7)) : s.images[ref] || this.data.images?.[ref];
    if (!img) throw new Error(`Falta la imagen «${ref}»`);
    if (img.url && backend !== 'comfy') return img.url;
    const file = img.file && path.resolve(this.dir, img.file);
    if (!file || !fs.existsSync(file)) throw new Error(`No encuentro el archivo de «${ref}»`);
    const stamp = fs.statSync(file).mtimeMs, hosted = s.hosted?.[`${backend}:${ref}`];
    if (hosted?.stamp === stamp && Date.now() - hosted.at < 6 * 3600e3) return hosted.url;
    const url = await BACK[backend].upload(file, this.env);
    if (!url.startsWith('data:')) this.mutate((x) => { (x.hosted ??= {})[`${backend}:${ref}`] = { url, stamp, at: Date.now() }; });
    return url;
  }
  tail(id) { const c = this.compile(), s = c.scenes.find((x) => x.id === id), t = this.state.takes[s ? s.plan.takes.at(-1).id : id]; return t?.last ? { file: t.last } : null; }

  /** Servicio de imagen: fal con Nano Banana Pro de serie; cualquier otro, con su plantilla en settings.images. */
  imageService() {
    const own = this.data.settings?.images || {};
    if (this.rehearsal) return { backend: 'simulado' };
    if (own.backend === 'fal' && !own.endpoint) return { backend: 'fal', endpoint: 'fal-ai/nano-banana-pro', edit: 'fal-ai/nano-banana-pro/edit', input: { prompt: '{prompt}', image_urls: '{refs}', aspect_ratio: '{aspect}', resolution: '2K', output_format: 'png' } };
    return { backend: 'higgsfield', ...own };
  }

  // ——— Pedir
  /** Lo que se pediría ahora, sin pedir nada. */
  preview(ids) {
    const c = this.compile(), all = new Map(c.takes.map((t) => [t.id, t])), chosen = (ids?.length ? ids : c.ready.map((r) => r.id)).map((id) => this.take(id, c));
    const blocked = chosen.filter((t) => !c.ready.some((r) => r.id === t.id)).map((t) => ({ id: t.id, why: c.waiting.find((w) => w.id === t.id)?.why || [`ya está ${t.status}`] }));
    const takes = chosen.filter((t) => !blocked.some((b) => b.id === t.id));
    return { takes: takes.map((t) => ({ id: t.id, model: t.model, backend: this.backendOf(t), seconds: t.request, resolution: t.resolution })), seconds: takes.reduce((a, t) => a + t.request, 0), blocked, total: all.size };
  }
  /** Envía tomas. Con un servicio de pago exige confirmación expresa: nada gasta por descuido. */
  async sendTakes(ids, { yes = false, folder } = {}) {
    const p = this.preview(ids), c = this.compile(), models = this.models, done = [], relay = [];
    if (!p.takes.length) return { sent: [], blocked: p.blocked };
    const paid = p.takes.some((t) => t.backend !== 'simulado' && BACK[t.backend]?.paid);
    if (paid && !yes) return { confirm: true, ...p };
    for (const x of p.takes) {
      const take = this.take(x.id, c), model = models[take.model];
      if (x.backend === 'higgsfield' || x.backend === 'manual') { relay.push(take); continue; }
      const version = (this.state.takes[take.id]?.version || 0) + 1;
      if (x.backend === 'simulado') { const file = path.join(this.folder('Tomas', take.id), `v${version}_original.mp4`); await simulado.renderTake(take, file); await this.receive(take.id, file, { backend: 'simulado' }); done.push(take.id); continue; }
      const back = BACK[x.backend];
      if (!back) throw new Error(`No conozco el servicio «${x.backend}»`);
      const media = {};
      for (const m of take.medias) media[m.ref] = await this.media(m.ref, x.backend);
      const tpl = x.backend === 'comfy' ? read(path.resolve(this.dir, model.via.workflow)) : model.via.input, input = fill(tpl, values({ ...take, seed: Math.floor(Math.random() * 2 ** 31) }, model, media));
      // Se apunta antes de enviar: si el programa se corta justo aquí, no se repetirá un envío que quizá ya se cobró.
      this.mutate((s) => { s.takes[take.id] = { ...s.takes[take.id], status: 'enviada', backend: x.backend, model: take.model, sent: new Date().toISOString(), job: null, error: null }; });
      try {
        const job = await back.send(model.via.endpoint, input, this.env);
        this.mutate((s) => { s.takes[take.id].job = job; });
        done.push(take.id);
      } catch (e) { this.mutate((s) => { s.takes[take.id].status = e.status ? 'fallida' : 'dudosa'; s.takes[take.id].error = e.message; }); throw e; }
    }
    const file = relay.length ? this.relay('video', videoRequests(relay, this.state, folder)) : null;
    return { sent: done, blocked: p.blocked, relay: file };
  }
  relay(kind, r) { const f = path.join(this.folder('Peticiones'), `${kind}-${new Date().toISOString().slice(0, 19).replace(/[:T]/g, '-')}.json`); write(f, r); return { file: f, ...r }; }

  async sendPictures(names, { yes = false, folder } = {}) {
    const c = this.compile(), svc = this.imageService(), all = c.pictures.filter((p) => (names?.length ? names.includes(p.id) : !p.done));
    const go = all.filter((p) => !p.waits.length), blocked = all.filter((p) => p.waits.length).map((p) => ({ id: p.id, why: [`necesita antes ${p.waits.join(', ')}`] }));
    if (!go.length) return { sent: [], blocked };
    if (svc.backend === 'higgsfield' || svc.backend === 'manual') return { sent: [], blocked, relay: this.relay('imagen', imageRequests(go, this.state, folder, svc.model)) };
    if (svc.backend === 'simulado') { for (const p of go) { const f = path.join(this.folder('Disenos'), `${p.id}.png`); await simulado.renderPicture(p, f); this.setImage(p.id, { file: f }); } return { sent: go.map((p) => p.id), blocked }; }
    const back = BACK[svc.backend];
    if (!back) throw new Error(`No conozco el servicio de imagen «${svc.backend}»`);
    if (back.paid && !yes) return { confirm: true, pictures: go.map((p) => p.id), backend: svc.backend, blocked };
    for (const p of go) {
      const media = {};
      for (const r of p.refs) media[r] = await this.media(r, svc.backend);
      const refs = p.refs.map((r) => media[r]), vars = { prompt: p.prompt, aspect: p.aspect, refs: refs.length ? refs : undefined, ref: refs[0] };
      const tpl = svc.backend === 'comfy' ? read(path.resolve(this.dir, svc.workflow)) : svc.input;
      const job = await back.send(refs.length && svc.edit ? svc.edit : svc.endpoint, fill(tpl, vars), this.env);
      this.mutate((s) => { (s.pictures ??= {})[p.id] = { status: 'enviada', backend: svc.backend, job, sent: new Date().toISOString() }; });
    }
    return { sent: go.map((p) => p.id), blocked };
  }

  /** Pregunta por lo enviado y recoge lo que esté listo. */
  async poll() {
    const s = this.state, news = [];
    for (const [id, p] of Object.entries(s.pictures || {})) {
      if (p.status !== 'enviada' || !p.job) continue;
      const r = await BACK[p.backend].check(p.job, this.env);
      if (r.status === 'hecha') { const ext = (path.extname(r.name || new URL(r.url).pathname) || '.png').toLowerCase(), f = path.join(this.folder('Disenos'), `${id}${['.png', '.jpg', '.jpeg', '.webp'].includes(ext) ? ext : '.png'}`); await download(r.url, f, r.headers); this.setImage(id, { file: f }); }
      if (r.status !== 'enviada') { this.mutate((x) => { Object.assign(x.pictures[id], { status: r.status, error: r.error }); }); news.push({ id, kind: 'imagen', ...r }); }
    }
    for (const [id, t] of Object.entries(s.takes)) {
      if (t.status !== 'enviada' || !t.job || !BACK[t.backend]) continue;
      const r = await BACK[t.backend].check(t.job, this.env);
      if (r.status === 'fallida') { this.mutate((x) => { Object.assign(x.takes[id], { status: 'fallida', error: r.error }); }); news.push({ id, kind: 'toma', ...r }); }
      if (r.status === 'hecha') { const got = await this.receive(id, r.url, { headers: r.headers, backend: t.backend }); news.push({ id, kind: 'toma', status: got.status, warn: got.warn }); }
    }
    return { news, open: Object.values(this.state.takes).filter((t) => t.status === 'enviada').length + Object.values(this.state.pictures || {}).filter((t) => t.status === 'enviada').length };
  }

  // ——— Recibir
  async receive(id, source, { headers, at, backend } = {}) {
    const take = this.take(id), prev = this.state.takes[id] || {}, version = (prev.version || 0) + 1, dir = this.folder('Tomas', id), raw = path.join(dir, `v${version}_original.mp4`);
    if (/^https?:/i.test(source)) await download(source, raw, headers); else if (path.resolve(source) !== raw) fs.copyFileSync(path.resolve(source), raw);
    return this.clean(id, { at, take, raw, version, backend: backend || prev.backend || 'manual' });
  }
  /** Limpia (o vuelve a limpiar con otro segundo de corte) la última versión de una toma. */
  async clean(id, { at, take = this.take(id), raw, version, backend } = {}) {
    const prev = this.state.takes[id] || {};
    raw ??= prev.raw; version ??= prev.version;
    if (!raw) throw new Error(`Todavía no ha llegado ningún vídeo para «${id}»`);
    const base = path.join(path.dirname(raw), `v${version}`), file = `${base}.mp4`, scene = this.compile().scenes.find((s) => s.id === take.scene).scene;
    const f = await finish(raw, file, { cutSheet: take.finish.cutSheet, at, drawings: scene.fps, mute: scene.silent });
    const look = await inspect(file, take, take.finish.cutSheet ? 0.5 : 0), sheet = `${base}_contactos.jpg`, last = `${base}_ultimo.png`;
    await contact(file, sheet);
    await lastFrame(file, last, take.windows.at(-1)[1]);
    const warn = [...f.warn, ...look.warn], unclean = take.finish.cutSheet && at == null && !f.cut;
    const rec = { ...prev, status: unclean ? 'revisar' : 'hecha', model: take.model, backend: backend || prev.backend, version, raw, file, contact: sheet, last, cut: f.cut, warn, inspection: { duration: look.duration, width: look.width, height: look.height, audio: look.audio, cuts: look.cuts }, received: new Date().toISOString(), error: null };
    this.mutate((s) => { s.takes[id] = rec; });
    return rec;
  }
  approve(id) { this.take(id); return this.mutate((s) => { if (!s.takes[id]?.file) throw new Error(`«${id}» aún no tiene vídeo`); s.takes[id].status = 'aprobada'; return s.takes[id]; }); }
  /** Vuelve a dejarla pendiente; las versiones anteriores siguen en su carpeta. */
  redo(id) { this.take(id); return this.mutate((s) => { if (s.takes[id]) { s.takes[id].status = 'pendiente'; s.takes[id].job = null; } }); }
  observe(id, facts) { const c = this.compile(); if (!c.scenes.some((s) => s.id === id)) throw new Error(`No existe la escena «${id}»`); this.mutate((s) => { s.scenes[id] = { ...s.scenes[id], observed_exit: { ...s.scenes[id]?.observed_exit, ...facts } }; }); return this.compile().issues.filter((i) => ['visto', 'final_distinto'].includes(i.code)); }
  async voice(key, file, gain) {
    const src = path.resolve(file), dst = path.join(this.folder('Voces'), `${slug(key)}${path.extname(src)}`);
    if (!(await probe(src)).audio) throw new Error('Ese archivo no tiene sonido');
    if (src !== dst) fs.copyFileSync(src, dst);
    this.mutate((s) => { s.voices[key] = { file: dst, ...(gain != null ? { gain } : {}) }; });
  }

  // ——— Montar
  plan(opt = {}) {
    const d = this.data, music = opt.music || d.music, st = d.settings || {};
    const p = editPlan(this.compile(), this.state, { ...opt, music: music?.file ? { ...music, file: path.resolve(this.dir, music.file) } : null });
    const [w, h] = (st.aspect || '16:9').split(':').map(Number), short = this.rehearsal ? 360 : opt.height || 1080, even = (n) => 2 * Math.round(n / 2);
    return { ...p, width: w >= h ? even((short * w) / h) : short, height: w >= h ? short : even((short * h) / w), fps: opt.rate || 24, subLanguage: opt.subLanguage || 'spa' };
  }
  async edit(opt = {}) {
    const p = this.plan(opt);
    if (p.missing.length && !opt.partial) throw new Error(`Faltan tomas por recibir: ${p.missing.join(', ')}. Con --parcial se monta lo que haya`);
    // En un montaje parcial los tiempos de voces y subtítulos no corresponden: se dejan fuera.
    if (p.missing.length) Object.assign(p, { cues: [], speech: [], subtitles: [] });
    const name = slug(p.title || this.data.title || p.episode), out = path.join(this.folder('Entregas'), `${name}${p.missing.length ? '_parcial' : ''}.mp4`);
    const r = await assemble(p, out, this.folder('Montaje', p.episode));
    const sheet = out.replace(/\.mp4$/, '_contactos.jpg');
    await contact(out, sheet);
    return { ...r, contact: sheet, warn: p.warn, missing: p.missing };
  }
}
