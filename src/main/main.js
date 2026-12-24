import { app, BrowserWindow, dialog, Menu, Tray, globalShortcut, ipcMain, nativeImage, net, protocol, screen, session as eSession, shell } from 'electron';
import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Settings } from './settings.js';
import { Desktop } from './desktop/desktop.js';
import * as win from './desktop/win32.js';
import { Session } from './agent/session.js';
import { TOOLS } from './agent/tools.js';
import { norm } from './agent/apps.js';
import { McpServer } from './mcp-server.js';
import { PROVIDERS } from './providers/index.js';
import { GeminiLive } from './providers/gemini-live.js';
import { request } from './providers/http.js';
import { QUICK } from './providers/gemini.js';
import { isLive } from './providers/gemini-turbo.js';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.join(HERE, '..', '..');

if (process.env.SKYDESK_DATA) app.setPath('userData', process.env.SKYDESK_DATA);
app.setAppUserModelId('com.isaaclorenzo.skydesk');
protocol.registerSchemesAsPrivileged([{ scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true, codeCache: true } }]);

let settings;
let desktop;
let session;
let mcp;
let panel;
let settingsWin;
let tray;
let typingAt = -1e9; // última vez que el usuario tocó o escribió en el campo
let drafting = false; // hay algo escrito sin enviar
let quitting = false;
const overlays = new Map();

// Un error suelto no debe abrir el cuadro de Electron, que deja el programa bloqueado: se anota y se avisa en el panel.
function internalError(e) {
  console.error(e);
  try { fs.appendFileSync(path.join(app.getPath('userData'), 'errores.log'), `${new Date().toISOString()} ${e?.stack || e}\n`); } catch { /* sin disco */ }
  if (!quitting) send({ type: 'notice', text: `Error interno: ${e?.message || e}` });
}
process.on('uncaughtException', internalError);
process.on('unhandledRejection', internalError);

// ---------- Ventanas ----------
const web = { preload: path.join(HERE, '..', 'preload.cjs'), sandbox: true, contextIsolation: true, nodeIntegration: false };
function lock(w) {
  w.webContents.setWindowOpenHandler(({ url }) => { if (/^https:\/\//.test(url)) shell.openExternal(url); return { action: 'deny' }; });
  w.webContents.on('will-navigate', (e) => e.preventDefault());
}

let panelW = 400;
function createPanel() {
  panel = new BrowserWindow({ width: panelW, height: 76, show: false, frame: false, transparent: true, resizable: false, maximizable: false, minimizable: false, fullscreenable: false, hasShadow: false, title: 'SkyDesk', icon: path.join(ROOT, 'build', 'icon.png'), webPreferences: { ...web, backgroundThrottling: false, autoplayPolicy: 'no-user-gesture-required' } });
  panel.setAlwaysOnTop(true, 'screen-saver');
  panel.setContentProtection(true);
  panel.on('close', (e) => { if (!quitting) { e.preventDefault(); hidePanel(); } });
  lock(panel);
  const [x, y] = settings.data.place.split(',').map(Number);
  if (settings.data.place && Number.isFinite(x + y)) home = { x, y };
  placePanel(76, true);
  return panel.loadURL('app://ui/panel.html');
}
let home = null; // dónde la dejó el usuario: centro y borde de arriba
let aside = null; // extremo de la pantalla al que se ha apartado
/** La barra crece hacia abajo desde su sitio, sin salirse nunca de la pantalla. Por defecto, arriba en el centro. */
function placePanel(height, jump = false) {
  if (panel.isDestroyed()) return; // la página aún puede avisar de su tamaño mientras se cierra
  const b = panel.getBounds();
  const at = home || (jump ? screen.getCursorScreenPoint() : { x: Math.round(b.x + b.width / 2), y: b.y });
  const { workArea: a } = screen.getDisplayNearestPoint(at);
  const cx = home ? home.x : a.x + a.width / 2;
  const y = aside ? (aside === 'top' ? a.y : a.y + a.height - height) : home ? home.y : a.y;
  const keep = (v, lo, hi) => Math.round(Math.max(lo, Math.min(hi, v)));
  panel.setBounds({ x: keep(cx - panelW / 2, a.x, a.x + a.width - panelW), y: keep(y, a.y, a.y + a.height - height), width: panelW, height });
}
/** Si la barra tapa el punto donde hay que actuar, se va al otro extremo de la pantalla hasta terminar. */
async function dodge(p) {
  if (!panel.isVisible()) return;
  const b = panel.getBounds();
  const r = screen.dipToScreenRect(panel, b);
  if (p.x < r.x || p.x >= r.x + r.width || p.y < r.y || p.y >= r.y + r.height) return;
  const a = screen.getDisplayMatching(b).workArea;
  aside = b.y + b.height / 2 > a.y + a.height / 2 ? 'top' : 'bottom';
  placePanel(b.height);
  await win.sleep(25);
}
function comeBack() {
  if (!aside || panel.isDestroyed()) return;
  aside = null;
  placePanel(panel.getBounds().height);
}
function showPanel({ focus = true } = {}) {
  const fresh = !panel.isVisible();
  if (fresh) placePanel(panel.getBounds().height, true);
  desktop.currentWindow(); // recuerda la app en la que estaba el usuario
  session.warm();
  if (focus) { panel.show(); panel.focus(); send({ type: 'focus', fresh }); } else panel.showInactive();
}
function hidePanel() {
  panel.hide();
  send({ type: 'hidden' });
}

function overlayFor(d) {
  let w = overlays.get(d.id);
  if (w && !w.isDestroyed()) return w;
  w = new BrowserWindow({ ...d.bounds, show: false, frame: false, transparent: true, resizable: false, movable: false, focusable: false, skipTaskbar: true, hasShadow: false, webPreferences: { ...web, backgroundThrottling: false } });
  w.setAlwaysOnTop(true, 'screen-saver');
  w.setIgnoreMouseEvents(true);
  w.setContentProtection(true);
  lock(w);
  w.ready = w.loadURL('app://ui/overlay.html').then(() => { w.setBounds(d.bounds); w.showInactive(); panel.moveTop(); });
  overlays.set(d.id, w);
  return w;
}
/** Envía algo a la superposición de la pantalla que contiene el punto físico. */
function toOverlay(p, msg) {
  const dip = screen.screenToDipPoint({ x: Math.round(p.x), y: Math.round(p.y) });
  const d = screen.getDisplayNearestPoint(dip);
  const w = overlayFor(d);
  for (const [id, o] of overlays) if (id !== d.id && msg.type === 'cursor' && !o.isDestroyed()) o.webContents.send('sky:event', { type: 'cursor-hide' });
  const points = msg.points?.map((q) => { const c = screen.screenToDipPoint({ x: Math.round(q.x), y: Math.round(q.y) }); return [c.x - d.bounds.x, c.y - d.bounds.y]; });
  w.ready.then(() => w.webContents.send('sky:event', { ...msg, points, x: dip.x - d.bounds.x, y: dip.y - d.bounds.y, k: d.scaleFactor })).catch(() => {});
}
function allOverlays(msg) { for (const w of overlays.values()) if (!w.isDestroyed()) w.webContents.send('sky:event', msg); }

function openSettings() {
  if (settingsWin && !settingsWin.isDestroyed()) { settingsWin.show(); settingsWin.focus(); return; }
  settingsWin = new BrowserWindow({ width: 760, height: 720, minWidth: 560, minHeight: 480, title: 'Ajustes de SkyDesk', autoHideMenuBar: true, icon: path.join(ROOT, 'build', 'icon.png'), webPreferences: web });
  settingsWin.setContentProtection(true);
  lock(settingsWin);
  settingsWin.loadURL('app://ui/settings.html');
}

// ---------- Eventos ----------
let working = false;
let pendingConfirm = null;
function send(m) { if (panel && !panel.isDestroyed()) panel.webContents.send('sky:event', m); }
function emit(e) {
  if (e.type === 'cursor') { toOverlay(e, { type: 'cursor', action: e.action }); return; }
  if (e.type === 'done' || e.type === 'error') allOverlays({ type: 'cursor-hide' });
  if (e.type === 'takeover') allOverlays({ type: 'takeover', on: e.on });
  if (e.type === 'state') {
    const idle = e.state === 'idle';
    tray?.setToolTip(idle ? 'SkyDesk' : 'SkyDesk está trabajando');
    if (idle !== !working) { working = !idle; if (working) overlayFor(screen.getDisplayMatching(panel.getBounds())); if (!panel.isDestroyed()) panel.setProgressBar(working ? 2 : -1); }
    if (idle) comeBack();
  }
  send(e);
}
function confirm(q) {
  return new Promise((resolve) => {
    const id = Math.random().toString(36).slice(2);
    const signal = AbortSignal.any([session.abort.signal, session.callSignal].filter(Boolean));
    const end = (ok) => {
      if (pendingConfirm?.id !== id) return;
      clearTimeout(t);
      signal.removeEventListener('abort', no);
      pendingConfirm = null;
      send({ type: 'confirm-end', id, ok });
      resolve(ok);
    };
    const no = () => end(false);
    const t = setTimeout(no, 120000);
    signal.addEventListener('abort', no, { once: true });
    pendingConfirm = { id, end };
    showPanel({ focus: false });
    send({ type: 'confirm', id, ...q });
  });
}

const COLOR = /^#[0-9a-f]{6}$/i;
const caption = () => { const { captionText: text, captionBack: back, captionSize: size } = settings.data; return { text, back, size }; };
const place = (x, y) => { try { return desktop.toScreen(Number(x), Number(y)); } catch { return null; } };
function annotate({ clear, items = [], style }) {
  if (clear) allOverlays({ type: 'annotate-clear' });
  if (style) {
    const patch = {};
    if (COLOR.test(style.text)) patch.captionText = style.text;
    if (COLOR.test(style.background)) patch.captionBack = style.background;
    if (['small', 'normal', 'large'].includes(style.size)) patch.captionSize = style.size;
    handlers.update(patch);
    allOverlays({ type: 'style', cap: caption() });
    if (!items.length) return 'Aspecto de los textos cambiado.';
  }
  let n = 0;
  for (const it of items.slice(0, 30)) {
    const m = { type: 'annotate', kind: it.kind, text: String(it.text || '').slice(0, 300), color: COLOR.test(it.color) ? it.color : '', fill: !!it.fill, cap: caption(), w: 0, h: 0 };
    let p;
    if (it.kind === 'line') {
      m.points = (String(it.points || '').match(/-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?/g) || []).slice(0, 300).map((q) => place(...q.split(','))).filter(Boolean);
      if (m.points.length < 2) continue;
      [p] = m.points;
    } else if (it.id != null) {
      const r = desktop.rows.get(it.id);
      if (!r) continue;
      p = { x: r.x + r.w / 2, y: r.y + r.h / 2 };
      Object.assign(m, { w: r.w, h: r.h });
    } else if (it.x != null && it.y != null) {
      p = place(it.x, it.y);
      const q = p && it.w > 0 && it.h > 0 && place(Number(it.x) + Number(it.w), Number(it.y) + Number(it.h));
      if (q) { Object.assign(m, { w: q.x - p.x, h: q.y - p.y }); p = { x: (p.x + q.x) / 2, y: (p.y + q.y) / 2 }; }
    } else if (it.kind === 'text' && desktop.view) p = { x: desktop.view.x + desktop.view.w / 2, y: desktop.view.y + desktop.view.h * 0.3 };
    if (!p) continue;
    toOverlay(p, m);
    n++;
  }
  if (n) send({ type: 'annotated', on: true });
  else if (clear) send({ type: 'annotated', on: false });
  return n || clear ? `Dibujado: ${n} anotaciones.` : 'No se dibujó nada: esos elementos o coordenadas no están en pantalla.';
}

// ---------- Atajo: pulsar abre, mantener escucha ----------
function registerShortcut(accel) {
  globalShortcut.unregisterAll();
  let ok = false;
  try { ok = globalShortcut.register(accel, onShortcut); } catch { /* combinación no válida */ }
  return ok;
}
const VKS = { Space: 0x20, Enter: 0x0d, Tab: 0x09 };
let holding = false;
function onShortcut() {
  if (holding) return;
  const last = settings.data.shortcut.split('+').pop();
  const vk = VKS[last] || (/^F\d+$/.test(last) ? 0x6f + Number(last.slice(1)) : last.toUpperCase().charCodeAt(0));
  holding = true;
  const t0 = Date.now();
  const wasVisible = panel.isVisible();
  const noted = panel.isFocused() ? null : desktop.noteContext(); // antes de que el panel se quede con el foco
  let talking = false;
  const timer = setInterval(() => {
    const held = win.keyDown(vk);
    if (held && !talking && Date.now() - t0 > 280) { talking = true; showPanel({ focus: false }); send({ type: 'talk', on: true }); }
    if (held) return;
    clearInterval(timer);
    holding = false;
    if (talking) send({ type: 'talk', on: false });
    else if (session.running) session.stop(); // el mismo atajo que lo abre lo detiene
    else if (wasVisible && panel.isFocused()) hidePanel();
    else Promise.race([noted, win.sleep(150)]).then(() => showPanel());
  }, 20);
}

// ---------- IPC ----------
const publicSettings = () => ({ ...settings.data, hasKey: { gemini: settings.hasSecret('gemini'), openai: settings.hasSecret('openai') }, version: app.getVersion(), store: !!process.windowsStore });
const providerDir = () => { const d = path.join(app.getPath('userData'), 'agente'); fs.mkdirSync(d, { recursive: true }); return d; };
const catalog = {};
let warming;
async function providerStatus(id) {
  const P = PROVIDERS[id];
  if (!P) throw new Error('Proveedor desconocido');
  try {
    const key = settings.secrets[id] ? await settings.secret(id) : '';
    const r = await P.status({ cfg: settings.data.providers[id], key, dir: providerDir() });
    if (r.models?.length) catalog[id] = r.models;
    return r;
  } catch (e) { return { ok: false, detail: e.message }; }
}

const handlers = {
  settings: () => publicSettings(),
  update: (patch) => {
    const before = settings.data.shortcut;
    settings.update(patch);
    if ('autostart' in patch) autostart();
    if (['provider', 'providers', 'tempo', 'custom', 'memory'].some((k) => k in patch)) { clearTimeout(warming); warming = setTimeout(() => session.warm(), 800); }
    let warn;
    if (patch.shortcut && patch.shortcut !== before && !globalShortcut.isRegistered(patch.shortcut) && !registerShortcut(settings.data.shortcut)) {
      settings.update({ shortcut: before });
      registerShortcut(before);
      warn = 'Ese atajo no es válido o lo usa otra app. Se mantiene el anterior.';
    }
    const s = publicSettings();
    send({ type: 'settings', settings: s });
    return { settings: s, warn };
  },
  key: async (id, value) => { await settings.setSecret(id, value); await session.reset(); return publicSettings(); },
  status: (id) => providerStatus(id),
  install: async (id) => {
    if (!PROVIDERS[id]?.install) throw new Error('Este proveedor no se instala desde aquí');
    await PROVIDERS[id].install();
    return providerStatus(id);
  },
  browse: async (id) => {
    if (!PROVIDERS[id]) throw new Error('Proveedor desconocido');
    const r = await dialog.showOpenDialog(settingsWin, { title: 'Elige el programa', properties: ['openFile'], filters: [{ name: 'Programas', extensions: ['exe', 'cmd'] }] });
    if (r.canceled) return null;
    handlers.update({ providers: { [id]: { bin: r.filePaths[0] } } });
    await session.reset();
    return providerStatus(id);
  },
  login: async (id) => {
    const P = PROVIDERS[id];
    if (!P?.login) throw new Error('Este proveedor no tiene inicio de sesión');
    await P.login({ cfg: settings.data.providers[id], dir: providerDir(), open: (u) => { if (!/^https:\/\//.test(u)) throw new Error('Dirección no válida'); return shell.openExternal(u); } });
    await session.reset();
    session.warm();
    return providerStatus(id);
  },
  submit: async (text) => {
    if (typeof text !== 'string') return;
    handlers.typing(false, true);
    if (!session.running && !panel.isFocused()) await Promise.race([desktop.noteContext(), win.sleep(200)]); // orden hablada desde otra app
    session.submit(text.slice(0, 20000));
  },
  stop: () => session.stop(),
  apps: async () => (await desktop.apps()).map((a) => a.Name).slice(0, 800),
  live: (on) => {
    if (!on) session.stop();
    else if (!settings.hasSecret('gemini')) send({ type: 'error', message: 'Para hablar en directo hace falta una clave gratuita de Google AI Studio. Elige Gemini en Ajustes y pégala ahí.' });
    else session.live().catch((e) => send({ type: 'notice', text: e.message }));
  },
  liveAudio: (pcm) => { if (pcm?.byteLength <= 65536) session.liveAudio(pcm); },
  newChat: async () => { if (session.running) return false; await session.forget(); allOverlays({ type: 'annotate-clear' }); return true; },
  confirm: (id, ok) => { if (pendingConfirm?.id === id) pendingConfirm.end(ok === true); },
  typing: (draft, done) => { typingAt = done ? -1e9 : performance.now(); drafting = !!draft && !done; },
  resize: (h, w) => { panelW = Math.max(90, Math.min(560, Math.ceil(w))); placePanel(Math.max(48, Math.min(660, Math.ceil(h)))); },
  move: (dx, dy) => { const b = panel.getBounds(); aside = null; home = { x: Math.round(b.x + b.width / 2 + dx), y: Math.round(b.y + dy) }; placePanel(b.height); },
  moved: () => { if (home) settings.update({ place: `${home.x},${home.y}` }); },
  menu: ({ all, drawn } = {}) => {
    const pick = (what) => () => send({ type: 'menu', pick: what });
    Menu.buildFromTemplate([
      { label: 'Ver la conversación', type: 'checkbox', checked: !!all, click: pick('log') },
      { label: 'Conversación nueva', enabled: !session.running, click: pick('new') },
      ...(drawn ? [{ label: 'Borrar dibujos', click: () => handlers.clearAnnotations() }] : []),
      ...(home ? [{ label: 'Volver arriba, al centro', click: () => { home = null; settings.update({ place: '' }); placePanel(panel.getBounds().height); } }] : []),
      { type: 'separator' },
      { label: 'Ajustes', click: openSettings },
      { label: 'Ocultar', click: () => hidePanel() },
    ]).popup({ window: panel });
  },
  hide: () => hidePanel(),
  openSettings: () => openSettings(),
  clearAnnotations: () => { allOverlays({ type: 'annotate-clear' }); send({ type: 'annotated', on: false }); },
  link: (u) => { if (/^https:\/\//.test(u)) return shell.openExternal(u); return null; },
  transcribe: async (wav) => {
    const key = await settings.secret('gemini');
    if (!key) throw new Error('Falta la clave de Google AI Studio');
    const ask = async (model) => {
      const r = await (await request(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`, {
        headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000), retries: 0,
        body: { contents: [{ role: 'user', parts: [{ text: 'Transcribe literalmente este audio en su idioma. Devuelve solo la transcripción, sin comentarios. Si no hay voz, devuelve una cadena vacía.' }, { inlineData: { mimeType: 'audio/wav', data: Buffer.from(wav).toString('base64') } }] }] },
      }, 'Google AI Studio')).json();
      return (r.candidates?.[0]?.content?.parts || []).filter((p) => !p.thought).map((p) => p.text || '').join('').trim();
    };
    // Transcribir no pide un modelo listo, sino uno rápido. Saturado, sin cuota o retirado: se prueba con otro antes de rendirse.
    const tried = new Set();
    let error;
    const go = async (id) => {
      if (!id || tried.has(id)) return null;
      tried.add(id);
      try { return { text: await ask(id) }; } catch (e) {
        if (![404, 429, 503].includes(e.status)) throw e;
        error = e;
        return null;
      }
    };
    const able = (id) => !isLive(id); // los de conversación en directo no transcriben por esta vía
    let r;
    for (const id of [...QUICK, settings.data.providers.gemini.model].filter(able)) if ((r ||= await go(id))) break;
    if (!r) {
      if (!catalog.gemini) await providerStatus('gemini');
      const more = (catalog.gemini || []).map((m) => m.id).filter((id) => able(id) && !tried.has(id) && /flash/.test(id) && !/preview|exp/.test(id));
      for (const id of more.slice(0, 3)) if ((r ||= await go(id))) break;
    }
    if (!r) throw error;
    return r.text;
  },
};
for (const [name, fn] of Object.entries(handlers)) {
  ipcMain.handle(`sky:${name}`, (e, ...args) => {
    if (!e.senderFrame?.url.startsWith('app://ui/')) throw new Error('Origen no permitido');
    return fn(...args);
  });
}

// ---------- Arranque ----------
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.png': 'image/png', '.svg': 'image/svg+xml' };
const CSP = "default-src 'none'; script-src 'self' 'wasm-unsafe-eval' blob:; worker-src 'self' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self' blob: https://huggingface.co https://*.huggingface.co https://*.hf.co; media-src 'self' blob:";
function serveUi() {
  const base = path.join(HERE, '..', 'renderer');
  const vendor = path.join(ROOT, 'vendor');
  protocol.handle('app', async (req) => {
    const u = new URL(req.url);
    const rel = decodeURIComponent(u.pathname).replace(/^\/+/, '');
    const [dir, name] = rel.startsWith('vendor/') ? [vendor, rel.slice(7)] : [base, rel];
    const file = path.normalize(path.join(dir, name));
    if (u.host !== 'ui' || !file.startsWith(dir + path.sep)) return new Response('', { status: 404 });
    try {
      const r = await net.fetch(pathToFileURL(file).href);
      return new Response(r.body, { headers: { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream', 'Content-Security-Policy': CSP } });
    } catch { return new Response('', { status: 404 }); }
  });
}

const HIDDEN = '--oculto';
const SETTINGS = '--ajustes'; // clic derecho en el icono de la barra de tareas > Ajustes
function autostart() { if (app.isPackaged && !process.windowsStore) app.setLoginItemSettings({ openAtLogin: settings.data.autostart, args: [HIDDEN] }); }

async function pickProvider() {
  if (settings.data.provider) return;
  // Primera vez: usa el primer plan que ya tenga sesión iniciada en este PC.
  const all = ['codex', 'claude', 'opencode'];
  const found = await Promise.all(all.map(providerStatus));
  for (const [i, id] of all.entries()) {
    const r = found[i];
    if (r.ok) {
      const cur = settings.data.providers[id].model;
      const model = r.models.some((m) => m.id === cur) ? cur : r.models[0]?.id;
      handlers.update({ provider: id, providers: { [id]: { model, vision: r.models.find((m) => m.id === model)?.vision } } });
      return;
    }
  }
  openSettings();
}

async function start() {
  settings = new Settings(app.getPath('userData'));
  serveUi();
  eSession.defaultSession.setPermissionRequestHandler((wc, perm, cb, d) => cb(perm === 'media' && wc === panel?.webContents && !(d.mediaTypes || []).includes('video')));
  eSession.defaultSession.setPermissionCheckHandler((wc, perm, origin) => perm === 'media' && origin.startsWith('app://ui'));
  desktop = new Desktop({
    script: path.join(HERE, 'desktop', 'uia-host.js'),
    ownPids: () => [process.pid],
    displays: () => screen.getAllDisplays().map((d) => { const r = screen.dipToScreenRect(null, d.bounds); return { x: r.x, y: r.y, w: r.width, h: r.height }; }),
    encode: (px, width, height) => nativeImage.createFromBitmap(px, { width, height }).toJPEG(72),
    openUrl: (u) => shell.openExternal(u),
    emit,
    confirm,
    settings: () => settings.data,
    userTyping: () => !panel.isDestroyed() && panel.isFocused() && performance.now() - typingAt < (drafting ? 60000 : 5000),
    avoid: dodge,
  });
  mcp = new McpServer({ tools: TOOLS, call: (name, args) => session.callTool(name, args, session.abort?.signal) });
  session = new Session({
    desktop,
    settings: () => settings.data,
    emit,
    annotate,
    confirm,
    saveRoutine: ({ name, steps }) => {
      const same = (l) => norm(l.split('=')[0]) === norm(name);
      handlers.update({ routines: [...settings.data.routines.filter((l) => !same(l)), `${name} = ${steps}`] });
    },
    saveMemory: async (n) => { handlers.update({ memory: [...settings.data.memory, n] }); },
    createProvider: async (id, o) => {
      if (!PROVIDERS[id]) throw new Error('Elige un proveedor en Ajustes');
      const key = settings.secrets[id] ? await settings.secret(id) : '';
      return PROVIDERS[id].create({ ...o, key, dir: providerDir(), mcp });
    },
    createLive: async (o) => new GeminiLive({ ...o, key: await settings.secret('gemini'), model: settings.data.liveModel, ...(!app.isPackaged && process.env.SKYDESK_LIVE_URL ? { url: process.env.SKYDESK_LIVE_URL } : {}) }).open(),
  });
  desktop.uia.start().catch(() => {});
  setTimeout(() => desktop.apps().catch(() => {}), 2500); // la lista de apps tarda: se pide antes de que haga falta
  await createPanel();
  const icon = nativeImage.createFromPath(path.join(ROOT, 'build', 'icon.png'));
  tray = new Tray(icon.isEmpty() ? icon : icon.resize({ width: 32, height: 32 }));
  tray.setToolTip('SkyDesk');
  tray.setContextMenu(Menu.buildFromTemplate([
    { label: 'Abrir SkyDesk', click: () => showPanel() },
    { label: 'Detener', click: () => session.stop() },
    { label: 'Ajustes', click: openSettings },
    { type: 'separator' },
    { label: 'Salir', click: () => app.quit() },
  ]));
  tray.on('click', () => showPanel());
  const wanted = settings.data.shortcut;
  if (!registerShortcut(wanted)) {
    const free = ['Control+Shift+Space', 'Control+Alt+S', 'Control+Alt+K', 'Control+Shift+F9'].find(registerShortcut);
    const nice = (a) => a.replace('Control', 'Ctrl').replace('Shift', 'Mayús').replace('Space', 'Espacio');
    if (free) handlers.update({ shortcut: free });
    send({ type: 'notice', text: free ? `Otra app ya usa ${nice(wanted)}. Para abrir SkyDesk pulsa ${nice(free)}. Puedes cambiarlo en Ajustes.` : `Otra app ya usa ${nice(wanted)}. Elige otro atajo en Ajustes.` });
  }
  const poll = setInterval(() => {
    if (panel.isDestroyed()) clearInterval(poll); // al salir, las ventanas desaparecen antes que los temporizadores
    else if (panel.isVisible() && !session.running) desktop.currentWindow();
  }, 400);
  screen.on('display-removed', (_e, d) => { overlays.get(d.id)?.destroy(); overlays.delete(d.id); });
  screen.on('display-metrics-changed', (_e, d) => { const w = overlays.get(d.id); if (w && !w.isDestroyed()) w.setBounds(d.bounds); });
  if (app.isPackaged) app.setUserTasks([{ program: process.execPath, arguments: SETTINGS, iconPath: process.execPath, iconIndex: 0, title: 'Ajustes', description: 'Ajustes de SkyDesk' }]);
  if (process.argv.includes(SETTINGS)) openSettings();
  if (!process.argv.includes(HIDDEN)) showPanel();
  await pickProvider();
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', (_e, argv) => { if (argv.includes(SETTINGS)) openSettings(); else showPanel(); });
  app.on('window-all-closed', () => {});
  app.on('before-quit', () => { quitting = true; });
  app.on('will-quit', () => {
    globalShortcut.unregisterAll();
    session?.stop();
    win.releaseAll();
    session?.reset();
    mcp?.stop();
    desktop?.dispose();
  });
  app.whenReady().then(start).catch((e) => { console.error(e); app.exit(1); });
}
