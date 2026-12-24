// Ojos y manos de SkyDesk: observa la ventana activa y ejecuta acciones comprobando cada una.
import { spawn } from 'node:child_process';
import path from 'node:path';
import * as win from './win32.js';
import { grab, pulse } from './capture.js';
import { Uia } from './uia.js';
import { toRow, renderTree, diffTree } from './tree.js';
import { FLAG } from './uia.js';
import { matchName } from './match.js';
import { assess, isMedia } from '../agent/safety.js';
import { Feed } from '../agent/early.js';
import { findApp, isBrowser, norm } from '../agent/apps.js';

const { sleep } = win;
export class Stopped extends Error { constructor() { super('Detenido por el usuario'); this.code = 'STOPPED'; } }
class Takeover extends Error { constructor() { super('El usuario tomó el control'); this.code = 'TAKEOVER'; } }
class Steered extends Error { constructor() { super('El usuario ha dicho algo nuevo'); this.code = 'STEERED'; } }

const IMG_MAX = 1280;
const MAX_ACTIONS = 40;
const SPEED = { deliberate: 420, balanced: 70, fast: 0 };
const BY_NAME = new Set(['click', 'double_click', 'right_click', 'hover', 'type', 'set_text', 'scroll']);
// Carpetas del usuario, con el nombre que les da Windows por dentro: valen en cualquier idioma.
export const FOLDERS = { descargas: 'Downloads', downloads: 'Downloads', documentos: 'Personal', documents: 'Personal', imagenes: 'My Pictures', fotos: 'My Pictures', pictures: 'My Pictures', musica: 'My Music', music: 'My Music', videos: 'My Video', papelera: 'RecycleBinFolder', 'papelera de reciclaje': 'RecycleBinFolder', 'este equipo': 'MyComputerFolder', 'mi pc': 'MyComputerFolder' };
const INVISIBLE = /[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ue000-\uf8ff]/g;
/** Resumen de lo que se ve, para saber si la pantalla ha cambiado. */
const print = ({ info, rows }) => JSON.stringify([info?.hwnd, info?.title, rows.map((r) => [r.type, r.name, r.value, r.x, r.y, r.state])]);

/**
 * @param {object} o
 * @param {string} o.script ruta de uia-host.js
 * @param {number[]} o.ownPids procesos de SkyDesk
 * @param {() => {x,y,w,h}[]} o.displays pantallas en píxeles físicos
 * @param {(bgra:Buffer,w:number,h:number)=>Buffer} o.encode a JPEG
 * @param {(url:string)=>Promise<void>} o.openUrl
 * @param {(e:object)=>void} o.emit eventos para la superposición
 * @param {(q:object)=>Promise<boolean>} o.confirm
 * @param {() => object} o.settings
 * @param {(p:{x,y})=>Promise<void>} [o.avoid] aparta la barra de SkyDesk si tapa ese punto
 */
export class Desktop {
  constructor(o) {
    Object.assign(this, o);
    this.uia = new Uia(o.script);
    this.rows = new Map();
    this.view = null;
    this.target = 0;
    this.watching = false;
  }

  // ---------- Coordenadas ----------
  own(h) { return this.ownPids().includes(win.pidOf(h)); }

  /** Ventana sobre la que se trabaja: la activa, o la última ajena si la activa es de SkyDesk. */
  currentWindow() {
    const fg = win.foreground();
    if (fg && !this.own(fg)) this.target = win.rootOf(fg) || fg;
    else if (!this.target || !win.isWindow(this.target)) {
      const w = win.listWindows().find((x) => !this.ownPids().includes(x.pid));
      this.target = w ? w.hwnd : 0;
    }
    return this.target;
  }

  setView(rect) {
    const ds = this.displays();
    const cx = rect.x + rect.w / 2;
    const cy = rect.y + rect.h / 2;
    const d = ds.find((s) => cx >= s.x && cx < s.x + s.w && cy >= s.y && cy < s.y + s.h) || ds[0];
    const k = Math.min(1, IMG_MAX / d.w);
    this.view = { ...d, iw: Math.round(d.w * k), ih: Math.round(d.h * k) };
  }

  toView = (x, y) => {
    const v = this.view;
    const [w, h] = this.norm ? [1000, 1000] : [v.iw, v.ih];
    return { x: Math.round(((x - v.x) / v.w) * w), y: Math.round(((y - v.y) / v.h) * h) };
  };

  toScreen(x, y) {
    const v = this.view;
    const [w, h] = this.norm ? [1000, 1000] : [v.iw, v.ih];
    if (!(x >= 0 && y >= 0 && x <= w && y <= h)) throw new Error(`Coordenadas fuera de la pantalla (${x},${y}); el máximo es ${w},${h}`);
    return { x: Math.min(v.x + v.w - 1, v.x + (x / w) * v.w), y: Math.min(v.y + v.h - 1, v.y + (y / h) * v.h) };
  }

  // ---------- Observar ----------
  excluded(name) { return (this.settings().excluded || []).includes(String(name).toLowerCase()); }

  async readRows(h = this.currentWindow()) {
    if (!h) return { info: null, rows: [] };
    const info = win.windowInfo(h);
    this.setView(info.rect);
    if (this.excluded(info.process)) { this.rows.clear(); return { info, rows: [], hidden: true }; }
    let rows = [];
    let error;
    try {
      // Una ventana que suele contestar enseguida y ahora no lo hace está atascada (a menudo, abriendo un diálogo): no se le esperan 4 s.
      const t = performance.now();
      const usual = this.pace?.h === h ? Math.max(1200, Math.min(4000, this.pace.ms * 10)) : 4000;
      const r = await this.uia.call('tree', { hwnds: [...win.popupsOf(h), h], max: 700 }, usual);
      rows = r.rows.map(toRow);
      this.pace = { h, ms: performance.now() - t };
    } catch (e) { error = e.message; this.pace = null; }
    this.rows = new Map(rows.map((r) => [r.id, r]));
    return { info, rows, error };
  }

  /**
   * Lee hasta que la pantalla deja de cambiar (o pasan ~1,6 s).
   * Si ya se ve el efecto de lo que se hizo, basta una pausa mínima; si no, se le da tiempo a aparecer.
   * Leer la ventana es lo que más cuesta: si la imagen ha cambiado y no se mueve mientras se lee, con una lectura basta.
   */
  async settledRows(signal, { before, fresh } = {}) {
    let t0 = performance.now();
    let hash = before ?? null;
    let since = t0;
    let stuck = 0;
    let { mark } = this;
    this.mark = null;
    if (before === undefined || fresh) mark = null;
    let shot = mark;
    let still = t0;
    const look = () => { const p = this.pulse(); if (p !== shot || p === null) { shot = p; still = performance.now(); } };
    while (mark && performance.now() - t0 < 60) { look(); if (shot !== mark) break; await sleep(8); }
    for (;;) {
      if (signal?.aborted) throw new Stopped();
      const last = await this.readRows();
      if (mark) look();
      // El lector se ha reiniciado y eso suele desatascar la ventana: se vuelve a mirar antes de dejar al modelo a ciegas.
      if (last.error && !stuck++) {
        await sleep(150);
        t0 = performance.now();
        hash = null;
        continue;
      }
      const now = performance.now();
      const h = print(last);
      if (mark && shot && shot !== mark && h !== before && !last.error && now - still >= 40) return last;
      if (h !== hash) { hash = h; since = now; } else if (now - since >= (fresh ? 200 : before === undefined ? 80 : h === before ? 180 : 40)) return last;
      if (now - t0 > 1600) return last;
      await sleep(25);
    }
  }

  /** Huella de la ventana activa, o null si no se puede sacar. */
  pulse() {
    const h = this.currentWindow();
    try { const p = h && pulse(win.rect(h)); return p === null ? null : `${h}:${p}`; } catch { return null; }
  }

  screenshot() {
    const v = this.view;
    const masks = [];
    for (const r of this.rows.values()) if (r.password) masks.push({ x: r.x - v.x, y: r.y - v.y, w: r.w, h: r.h });
    for (const w of win.listWindows()) if (this.excluded(w.process)) masks.push({ x: w.rect.x - v.x, y: w.rect.y - v.y, w: w.rect.w, h: w.rect.h });
    return this.encode(grab(v, v.iw, v.ih, masks), v.iw, v.ih);
  }

  /** Fotograma para el modo en directo, con lo privado tapado. */
  async frame() {
    const { info, error } = await this.readRows();
    return info && !error ? this.screenshot() : null;
  }

  async observe({ screenshot = false, settle = false, delta = false, signal } = {}) {
    const { info, rows, error, hidden } = settle ? await this.settledRows(signal, settle) : await this.readRows();
    this.printed = print({ info, rows });
    if (!info) return { text: 'No hay ninguna ventana abierta. Usa open_app u open_url.' };
    const others = win.listWindows().filter((w) => w.hwnd !== info.hwnd && !this.ownPids().includes(w.pid)).slice(0, 8)
      .map((w) => `"${w.title.slice(0, 50)}" (${w.process})`).join(', ');
    const head = [`ventana activa: "${info.title}" (${info.process})${info.elevated ? ' [administrador: no controlable]' : ''}`];
    if (others) head.push(`otras ventanas: ${others}`);
    if (hidden) return { text: `${head.join('\n')}\nEsta app está excluida por el usuario: no puedes verla ni manejarla.` };
    const { text, actionable } = renderTree(rows, this.toView);
    if (error) head.push(`(${error})`);
    const poor = actionable < 4;
    const want = screenshot || (poor && this.settings().autoScreenshot !== false);
    const diff = delta && !error && this.sent?.hwnd === info.hwnd ? diffTree(this.sent.text, text) : null;
    this.sent = { hwnd: info.hwnd, text };
    const out = { text: diff ? `<cambios>\n${head.join('\n')}\n${diff}\n</cambios>` : `<pantalla>\n${head.join('\n')}\n${text || '(sin elementos legibles)'}\n</pantalla>` };
    if (want) {
      out.image = this.screenshot();
      out.text += `\ncaptura adjunta: ${this.norm ? 'escala 0-1000' : `${this.view.iw}x${this.view.ih}`}`;
    }
    return out;
  }

  /** Texto completo de un elemento o, sin id, del documento principal de la ventana. */
  async read({ id } = {}) {
    if (id == null) {
      const { info, rows, hidden, error } = await this.readRows();
      if (!info) throw new Error('No hay ninguna ventana abierta');
      if (hidden) throw new Error('El usuario ha excluido esa app: no puedes leerla');
      if (error) throw new Error(error);
      const size = (r) => r.w * r.h;
      const texts = rows.filter((r) => r.flags & FLAG.text && !r.password).sort((a, b) => size(b) - size(a));
      const main = texts.find((r) => r.type === 'Document') || texts[0];
      if (!main) return rows.filter((r) => r.type === 'Text').map((r) => r.name).join('\n').replace(INVISIBLE, '') || '(sin texto legible)';
      id = main.id;
    }
    if (!this.rows.has(id)) throw new Error('Ese elemento ya no está en pantalla');
    const max = 40000;
    const { text } = await this.uia.call('act', { id, action: 'text', max }, 10000);
    return (text.replace(INVISIBLE, '').replace(/\r\n?/g, '\n') || '(vacío)') + (text.length >= max ? '\n… (cortado)' : '');
  }

  /** Anota qué tenía seleccionado el usuario y dónde estaba su ratón al llamar a SkyDesk. */
  async noteContext() {
    this.context = null;
    const h = this.currentWindow();
    if (!h || this.own(win.foreground()) || this.excluded(win.windowInfo(h).process)) return;
    const p = win.cursor();
    let selection = '';
    try { selection = (await this.uia.call('selection', {}, 1500)).text; } catch { /* esa app no lo publica */ }
    this.context = { h, p, selection: selection.replace(INVISIBLE, '').trim().slice(0, 6000) };
  }

  /** Lo anotado, en texto y una sola vez. Se llama después de leer la pantalla. */
  takeContext() {
    const c = this.context;
    this.context = null;
    if (!c || c.h !== this.target) return '';
    const lines = [];
    if (c.selection) lines.push(`texto seleccionado: «${c.selection}»`);
    const under = [...this.rows.values()].filter((r) => c.p.x >= r.x && c.p.x < r.x + r.w && c.p.y >= r.y && c.p.y < r.y + r.h).sort((a, b) => a.w * a.h - b.w * b.h)[0];
    if (under) lines.push(`bajo el ratón: [${under.id}] "${under.name.slice(0, 100)}"`);
    return lines.length ? `<contexto>\n${lines.join('\n')}\n</contexto>\n` : '';
  }

  /** Espera a que un texto aparezca (o desaparezca, con gone), aunque el usuario siga a lo suyo en otra ventana. */
  async waitFor(a) {
    const q = norm(a.text);
    if (!q) throw new Error('Falta text');
    const h = this.currentWindow();
    const ms = Math.max(500, Math.min(240000, a.amount || 30000));
    const end = performance.now() + ms;
    for (;;) {
      if (this.signal?.aborted) throw new Stopped();
      if (this.interrupted?.()) throw new Steered();
      if (!win.isWindow(h)) { if (a.gone) break; throw new Error('La ventana se cerró'); }
      const { info, rows, hidden, error } = await this.readRows(h);
      if (hidden) throw new Error('El usuario ha excluido esa app');
      const seen = norm([info.title, ...rows.map((r) => `${r.name} ${r.value}`)].join('\n')).includes(q);
      if (!error && seen !== !!a.gone) break;
      if (performance.now() > end) throw new Error(`«${a.text}» ${a.gone ? 'sigue ahí' : 'no ha aparecido'} después de ${Math.round(ms / 1000)} s`);
      await sleep(80);
    }
    if (this.userAt) await this.waitForUser(this.signal);
    if (win.isWindow(h) && win.rootOf(win.foreground()) !== h) await win.focusWindow(h);
    return 'ok';
  }

  /** Espera a que el usuario cambie algo en pantalla y a que se quede quieta. early() permite salir antes. */
  async waitChange(signal, early = () => false, ms = 180000) {
    const first = print(await this.readRows());
    const end = performance.now() + ms;
    let last = first;
    let at = 0;
    while (performance.now() < end && !early()) {
      if (signal?.aborted) throw new Stopped();
      await sleep(200);
      const now = print(await this.readRows());
      if (now !== last) { last = now; at = performance.now(); }
      if (last !== first && performance.now() - at > 800) return true;
    }
    return false;
  }

  // ---------- Vigilancia del usuario ----------
  watch(on) {
    clearInterval(this.timer);
    this.watching = on;
    if (!on) return;
    this.userAt = 0;
    let esc = { down: false, last: 0 };
    win.markInjected();
    this.timer = setInterval(() => {
      const now = performance.now();
      const down = win.keyDown(win.VK_ESCAPE);
      if (down && !esc.down && now - win.injected.esc > 200) {
        if (now - esc.last < 1000) { esc = { down, last: 0 }; this.onDoubleEsc?.(); return; }
        esc.last = now;
      }
      esc.down = down;
      const c = win.cursor();
      // Mientras SkyDesk mueve el ratón, solo cuenta como tuyo si aparece lejos de donde él lo lleva.
      const far = (q) => q && Math.hypot(c.x - q.x, c.y - q.y) > 60;
      if (now - win.injected.at < 70 && !(far(win.injected.cursor) && far(win.injected.aim))) { win.injected.tick = win.lastInputTick(); return; }
      const tick = win.lastInputTick();
      if (tick === win.injected.tick) return;
      const p = win.injected.cursor || c;
      const dist = Math.hypot(c.x - p.x, c.y - p.y);
      win.injected.tick = tick;
      if (dist > 0 && dist < 8) return; // temblor del ratón
      if (dist === 0 && this.own(win.foreground())) return; // escribe en SkyDesk
      win.injected.cursor = c;
      this.userAt = now;
    }, 25);
    this.timer.unref?.();
  }

  /** at: dónde dejó SkyDesk el ratón. Si ya no está cerca, lo ha cogido el usuario, y un clic caería donde no toca. */
  guard = (at) => {
    if (this.signal?.aborted) throw new Stopped();
    if (this.interrupted?.()) throw new Steered();
    if (at && this.watching) {
      const c = win.cursor();
      if (Math.hypot(c.x - at.x, c.y - at.y) > 60) this.userAt = performance.now();
    }
    if (this.userAt) throw new Takeover();
  };

  async waitForUser(signal) {
    this.emit({ type: 'takeover', on: true });
    while (performance.now() - this.userAt < 1200) {
      if (signal?.aborted) throw new Stopped();
      await sleep(60);
    }
    this.userAt = 0;
    this.emit({ type: 'takeover', on: false });
  }

  // ---------- Actuar ----------
  /**
   * Si la acción nombra el elemento en vez de dar su número, lo busca y espera a que aparezca. Así un solo lote puede abrir
   * una ventana y seguir dentro de ella. Se rinde pronto si la pantalla está quieta y no hay nada con ese nombre.
   */
  async resolve(a) {
    if (!BY_NAME.has(a.do) || a.id != null || a.x != null || !a.target) return a;
    const start = performance.now();
    let last = '';
    let since = start;
    for (;;) {
      this.guard();
      const { info, rows, hidden, error } = await this.readRows();
      if (hidden) throw new Error('El usuario ha excluido esa app');
      const { row, many } = matchName(rows, a.target, a.do === 'type' || a.do === 'set_text');
      if (row) return { ...a, id: row.id };
      const now = performance.now();
      const seen = print({ info, rows });
      if (seen !== last || error) { last = seen; since = now; }
      if (now - since > (many ? 250 : 1300) || now - start > 7000) {
        if (many) throw new Error(`Hay varios «${a.target}»: ${many.slice(0, 8).map((r) => `[${r.id}]`).join(' ')}. Elige uno por su número`);
        throw new Error(`No veo nada que se llame «${a.target}»`);
      }
      await sleep(30);
    }
  }

  async point(a, prefix = '') {
    const id = a[`${prefix}id`];
    if (id != null) {
      const read = () => this.uia.call('act', { id, action: 'rect' });
      let r = await read();
      if (r.offscreen || !this.inside(r)) {
        await this.uia.call('act', { id, action: 'show' });
        // Algunas apps se desplazan con animación: se espera a que el elemento se quede quieto.
        const end = performance.now() + 500;
        for (let y = null; performance.now() < end; await sleep(25)) {
          r = await read();
          if (y === r.y && !r.offscreen) break;
          y = r.y;
        }
      }
      if (r.enabled === false) throw new Error(`«${r.name}» está desactivado`);
      return { x: r.x + r.w / 2, y: r.y + r.h / 2, el: { name: r.name, names: [r.name, this.rows.get(id)?.name], type: r.type, password: r.password }, id };
    }
    const x = a[`${prefix}x`];
    const y = a[`${prefix}y`];
    if (x == null || y == null) return null;
    if (!this.view) await this.readRows();
    const p = this.toScreen(Number(x), Number(y));
    let el = {};
    try { el = await this.uia.call('at', p, 1500); } catch { /* sin accesibilidad: se decide por ventana y risk */ }
    return { ...p, el };
  }

  inside(r) {
    const cx = r.x + r.w / 2;
    const cy = r.y + r.h / 2;
    return this.displays().some((d) => cx >= d.x && cx < d.x + d.w && cy >= d.y && cy < d.y + d.h);
  }

  winCtx(h) {
    if (!h) return {};
    const i = win.windowInfo(h);
    return { title: i.title, process: i.process, elevated: i.elevated, own: this.own(h) };
  }

  async authorize(a, ctx) {
    const s = this.settings();
    const verdict = assess(a, { ...ctx, excluded: s.excluded, confirmAll: s.confirmAll });
    if (!verdict) return false;
    if (verdict.block) throw Object.assign(new Error(verdict.block), { code: 'BLOCKED' });
    const ok = await this.confirm({ why: verdict.confirm, action: a, element: ctx.el?.name || '', window: ctx.win?.title || '' });
    if (this.signal?.aborted) throw new Stopped();
    // Los clics del usuario en la confirmación no cuentan como tomar el control.
    win.markInjected();
    this.userAt = 0;
    if (!ok) throw Object.assign(new Error('El usuario no ha dado permiso para esta acción. No intentes lograr lo mismo por otra vía.'), { code: 'DENIED' });
    return true;
  }

  /** No quita el foco a quien está escribiendo en SkyDesk: espera a que envíe, vacíe el campo o se vaya a otra ventana. */
  async yieldFocus() {
    if (!this.userTyping?.()) return;
    this.emit({ type: 'takeover', on: true });
    try {
      while (this.userTyping()) {
        if (this.signal?.aborted) throw new Stopped();
        if (this.interrupted?.()) throw new Steered();
        await sleep(60);
      }
    } finally { this.emit({ type: 'takeover', on: false }); }
  }

  /** Asegura que la ventana de trabajo tiene el foco antes de enviar teclas. */
  async ensureFocus() {
    await this.yieldFocus();
    const h = this.currentWindow();
    if (!h) throw new Error('No hay ninguna ventana donde escribir');
    if (win.rootOf(win.foreground()) !== h && !(await win.focusWindow(h))) throw new Error('Windows no permitió activar la ventana');
    return h;
  }

  async focused() {
    try { return await this.uia.call('focused', {}, 1500); } catch { return {}; }
  }

  async mouseAction(a) {
    let p = await this.point(a);
    if (!p) throw new Error('Falta id o x,y');
    await this.ensureFocus();
    await this.avoid?.(p);
    let h = win.rootAt(p.x, p.y);
    const asked = await this.authorize(a, { el: p.el, win: this.winCtx(h) });
    if (asked) {
      // Mientras el usuario decidía, la pantalla pudo cambiar: el destino debe seguir siendo el mismo.
      const again = await this.point(a);
      if (again.el.name !== p.el.name) throw new Error('El elemento cambió mientras se pedía permiso');
      p = again;
      await this.ensureFocus();
      await this.avoid?.(p);
      h = win.rootAt(p.x, p.y);
    }
    const base = this.currentWindow();
    if (a.id != null && h !== base && !win.popupsOf(base).includes(h)) {
      // Algo tapa el elemento: se pulsa por accesibilidad, sin ratón.
      if (a.do === 'click' && (await this.press(a.id))) return 'pulsado sin ratón (estaba tapado)';
      throw new Error('Otra ventana tapa ese elemento');
    }
    if (h && this.own(h)) throw Object.assign(new Error('SkyDesk no puede manejar sus propias ventanas.'), { code: 'BLOCKED' });
    this.guard();
    this.emit({ type: 'cursor', x: p.x, y: p.y, action: a.do });
    const glide = SPEED[this.settings().speed] ?? SPEED.balanced;
    const c = win.cursor();
    // Un trayecto corto no necesita tanto tiempo como cruzar la pantalla.
    await win.moveTo(p.x, p.y, glide > 100 ? glide : Math.min(glide, Math.hypot(p.x - c.x, p.y - c.y) / 8), this.guard);
    if (a.do === 'hover') { await sleep(150); return 'ok'; }
    if (a.do === 'right_click') win.click('right');
    else win.click('left', a.do === 'double_click' ? 2 : 1);
    return 'ok';
  }

  /**
   * Pone de una vez un texto largo en un campo vacío (el de id, o el que tiene el foco). Devuelve false si hay que teclearlo.
   * En las webs siempre se teclea: algunos editores no se enteran de lo que se les pone de golpe.
   */
  async fill({ id, text }) {
    if (text.length < 60 || /^(Chrome_WidgetWin|Mozilla|ApplicationFrame)/.test(win.className(this.currentWindow()))) return false;
    if (id == null) {
      this.guard();
      const r = await this.uia.call('fill', { text }).catch(() => ({ done: false }));
      if (!r.done || r.value.replace(/\r\n?/g, '\n') !== text.replace(/\r\n?/g, '\n')) return false;
      win.pressKeys('ctrl+end');
      return true;
    }
    const r = await this.uia.call('act', { id, action: 'value', text, empty: true }).catch(() => ({ done: false }));
    if (!r.done || r.value.replace(/\r\n?/g, '\n') !== text.replace(/\r\n?/g, '\n')) return false;
    // Lo siguiente que se teclee va detrás, como si se hubiera escrito a mano.
    if ((await this.uia.call('act', { id, action: 'focus' }).catch(() => ({}))).done) { await this.ensureFocus(); this.guard(); win.pressKeys('ctrl+end'); }
    return true;
  }

  async press(id) {
    try { return (await this.uia.call('act', { id, action: 'press' }, 2500)).done; } catch (e) {
      if (e.code === 'TIMEOUT') return true; // Invoke no vuelve mientras hay un diálogo modal abierto
      throw e;
    }
  }

  async run(a) {
    switch (a.do) {
      case 'click': case 'double_click': case 'right_click': case 'hover': return this.mouseAction(a);
      case 'drag': {
        const from = await this.point(a);
        const to = await this.point(a, 'to_');
        if (!from || !to) throw new Error('drag necesita origen y destino');
        await this.ensureFocus();
        await this.avoid?.(from);
        await this.avoid?.(to);
        await this.authorize(a, { el: from.el, to: to.el, win: this.winCtx(win.rootAt(from.x, from.y)) });
        await this.authorize({ do: 'hover' }, { el: to.el, win: this.winCtx(win.rootAt(to.x, to.y)) });
        this.guard();
        await win.drag(from.x, from.y, to.x, to.y, this.guard);
        return 'ok';
      }
      case 'type': case 'set_text': {
        if (typeof a.text !== 'string') throw new Error('Falta text');
        // Sin campo, sustituiría todo lo que tuviera el foco: un documento entero, por ejemplo.
        if (a.do === 'set_text' && a.id == null) throw new Error('set_text necesita id o target. Para escribir donde está el foco usa type');
        const h = await this.ensureFocus();
        let el;
        let asked = true;
        if (a.id != null) {
          el = (await this.point(a)).el;
          await this.authorize(a, { el, win: this.winCtx(h) });
          this.guard();
          if (a.do === 'set_text') {
            const r = await this.uia.call('act', { id: a.id, action: 'value', text: a.text }).catch(() => ({ done: false }));
            if (r.done && r.value.replace(/\r\n?/g, '\n') === a.text.replace(/\r\n?/g, '\n')) return 'ok';
          }
          // Un texto largo en un campo vacío se pone de una vez; si el campo no lo admite, se teclea.
          if (a.do === 'type' && await this.fill(a)) return 'ok';
          // Algunos campos web ignoran SetValue: se enfoca con un clic y se teclea.
          await this.mouseAction({ do: 'click', id: a.id });
          await sleep(30);
        } else {
          el = await this.focused();
          asked = await this.authorize(a, { el, win: this.winCtx(h) });
        }
        await this.ensureFocus();
        // Tras un clic o un permiso, el foco puede haber cambiado: se vuelve a mirar dónde se va a escribir.
        if ((asked ? await this.focused() : el).password) throw Object.assign(new Error('Es un campo de contraseña. Escríbela tú.'), { code: 'BLOCKED' });
        if (a.do === 'set_text') { this.guard(); win.pressKeys('ctrl+a'); await sleep(10); }
        if (a.do === 'type' && a.id == null && await this.fill(a)) return 'ok';
        await win.typeText(a.text, this.guard);
        return 'ok';
      }
      case 'key': {
        const parts = win.parseKeys(a.keys);
        if (isMedia(a.keys)) {
          await this.authorize(a, {});
          this.guard();
          win.pressKeys(a.keys);
          return 'ok';
        }
        const h = await this.ensureFocus();
        await this.authorize({ ...a, keys: parts.join('+') }, { el: await this.focused(), win: this.winCtx(h) });
        await this.ensureFocus();
        this.guard();
        win.pressKeys(a.keys);
        return 'ok';
      }
      case 'scroll': {
        const p = await this.point(a);
        const h = await this.ensureFocus();
        const r = win.rect(h);
        const at = p || { x: r.x + r.w / 2, y: r.y + r.h / 2 };
        await this.avoid?.(at);
        await this.authorize(a, { win: this.winCtx(win.rootAt(at.x, at.y)) });
        this.guard();
        await win.moveTo(at.x, at.y, 0, this.guard);
        win.wheel(a.direction || 'down', Math.max(1, Math.min(30, Math.round(a.amount || 3))));
        return 'ok';
      }
      case 'wait': {
        const end = performance.now() + Math.max(50, Math.min(5000, a.amount || 500));
        while (performance.now() < end) { this.guard(); await sleep(50); }
        return 'ok';
      }
      case 'wait_for': return this.waitFor(a);
      case 'open_app': return this.openApp(a);
      case 'open_url': {
        await this.authorize(a, {});
        this.guard();
        await this.waitNewWindow(() => this.openUrl(a.target));
        return 'ok';
      }
      case 'focus_window': {
        const q = norm(a.target);
        const w = win.listWindows().find((x) => !this.ownPids().includes(x.pid) && (norm(x.title).includes(q) || norm(x.process).includes(q)));
        if (!q || !w) throw new Error(`No hay ninguna ventana que coincida con «${a.target}»`);
        await this.yieldFocus();
        this.guard();
        if (!(await win.focusWindow(w.hwnd))) throw new Error('Windows no permitió activar la ventana');
        this.target = w.hwnd;
        return 'ok';
      }
      default: throw new Error(`Acción desconocida: ${a.do}`);
    }
  }

  async apps() {
    if (!this.appList) {
      const ps = path.join(process.env.SystemRoot, 'System32\\WindowsPowerShell\\v1.0\\powershell.exe');
      this.appList = new Promise((resolve, reject) => {
        const p = spawn(ps, ['-NoProfile', '-NonInteractive', '-Command', '[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-StartApps | ConvertTo-Json -Compress'], { windowsHide: true });
        let s = '';
        p.stdout.setEncoding('utf8').on('data', (d) => { s += d; });
        p.on('error', reject);
        p.on('close', () => { try { resolve([].concat(JSON.parse(s))); } catch { reject(new Error('No se pudo leer el menú Inicio')); } });
      });
      this.appList.catch(() => { this.appList = null; });
    }
    return this.appList;
  }

  async openApp(a) {
    const folder = FOLDERS[norm(a.target).replace(/^(la )?carpeta (de )?/, '')];
    if (folder) {
      await this.authorize(a, {});
      this.guard();
      await this.waitNewWindow(() => { spawn('explorer.exe', [`shell:${folder}`], { detached: true, stdio: 'ignore' }).unref(); }, a.target);
      return 'ok';
    }
    if (isBrowser(a.target)) return this.run({ do: 'open_url', target: 'https://www.google.com/' });
    const app = findApp(await this.apps(), a.target);
    if (!app) throw new Error(`No encuentro la app «${a.target}» en el menú Inicio`);
    await this.authorize({ ...a, target: `${a.target} ${app.Name}` }, {});
    this.guard();
    await this.waitNewWindow(() => {
      spawn('explorer.exe', [`shell:AppsFolder\\${app.AppID}`], { detached: true, stdio: 'ignore' }).unref();
    }, app.Name);
    return `abierta «${app.Name}»`;
  }

  /** @param {string} [name] app que se abre: si ya estaba delante, no va a aparecer nada nuevo */
  async waitNewWindow(launch, name) {
    const before = new Map(win.listWindows().map((w) => [w.hwnd, w.title]));
    await this.yieldFocus();
    const fg = win.foreground();
    await launch();
    const asked = performance.now();
    while (performance.now() < asked + 8000) {
      this.guard();
      await sleep(40);
      const now = win.foreground();
      if (now && !this.own(now) && (now !== fg || win.title(now) !== before.get(now))) { this.target = win.rootOf(now); break; }
      const fresh = win.listWindows().find((w) => !before.has(w.hwnd) && !this.ownPids().includes(w.pid));
      if (fresh && (await win.focusWindow(fresh.hwnd))) { this.target = fresh.hwnd; break; }
      if (name && now && now === fg && performance.now() - asked > 900 && norm(win.title(now)).includes(norm(name))) break;
    }
    // Recién abierta puede estar vacía: se espera a que tenga algo dentro, no un tiempo fijo.
    const ready = performance.now() + 800;
    do {
      this.guard();
      await sleep(40);
      const { rows, hidden, error } = await this.readRows();
      if (hidden || error || rows.length > 4) break;
    } while (performance.now() < ready);
    this.fresh = true;
  }

  /** Ejecuta un lote. Devuelve { text, image } con el resultado de cada paso y la pantalla final. */
  async act(args, signal, feed) {
    if (!feed) {
      if (!Array.isArray(args.actions) || !args.actions.length) throw new Error('Falta la lista actions');
      feed = new Feed();
      feed.close(args);
    }
    this.signal = signal;
    // Si el usuario acaba de coger el ratón entre dos tandas, se le deja terminar.
    if (this.userAt && performance.now() - this.userAt < 1200) await this.waitForUser(signal);
    this.userAt = 0;
    if (!this.watching) win.markInjected();
    const before = this.printed;
    let ok = true;
    this.fresh = false;
    this.mark = null;
    let failed = -1;
    const log = [];
    for (let i = 0; i < MAX_ACTIONS; i++) {
      let a = await feed.next();
      if (!a) break;
      if (i) await sleep(this.settings().speed === 'deliberate' ? 250 : 15);
      this.emit({ type: 'step', action: a, name: a.id != null ? this.rows.get(a.id)?.name : '' });
      try {
        this.guard();
        a = await this.resolve(a);
        if (!feed.args || i >= (feed.args.actions?.length || 0) - 1) this.mark = this.pulse(); // solo cuenta la última acción
        log.push(`${i + 1}. ${a.do}: ${await this.run(a)}`);
        this.emit({ type: 'step-done', ok: true });
      } catch (e) {
        ok = false;
        this.emit({ type: 'step-done', ok: false, error: e.message });
        win.releaseAll();
        if (e.code === 'STOPPED') throw e;
        if (e.code === 'TAKEOVER') {
          await this.waitForUser(signal);
          log.push(`${i + 1}. ${a.do}: interrumpido, el usuario movió el ratón o tecleó. Mira cómo ha quedado la pantalla y continúa si aún procede.`);
        } else if (e.code === 'STEERED') log.push(`${i + 1}. ${a.do}: interrumpido, el usuario acaba de decir algo. Haz caso a lo último que ha dicho.`);
        else log.push(`${i + 1}. ${a.do}: ERROR ${e.message}`);
        failed = i;
        break;
      }
    }
    while (!feed.closed) await feed.next(); // el modelo aún está terminando de escribir el lote
    if (signal?.aborted) throw new Stopped();
    if (!feed.args) return { text: log.join('\n') };
    const { actions = [], screenshot, final } = feed.args;
    const rest = failed < 0 ? 0 : actions.length - failed - 1;
    if (rest > 0) log.push(`(${rest} acciones siguientes sin ejecutar)`);
    // Si el modelo no necesita ver el resultado, no se pierde tiempo en leerlo.
    if (ok && String(final || '').trim() && actions.length <= MAX_ACTIONS) return { text: log.join('\n'), done: true };
    const o = await this.observe({ screenshot, settle: { before, fresh: this.fresh }, delta: true, signal });
    return { text: `${log.join('\n')}\n${o.text}`, image: o.image };
  }

  dispose() {
    this.watch(false);
    this.uia.stop();
  }
}
