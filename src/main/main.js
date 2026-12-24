import { app, BrowserWindow, Menu, Tray, globalShortcut, ipcMain, nativeImage, net, protocol, screen, session as eSession, shell } from 'electron';
import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Settings } from './settings.js';
import { Desktop } from './desktop/desktop.js';
import * as win from './desktop/win32.js';
import { Session } from './agent/session.js';
import { TOOLS } from './agent/tools.js';
import { McpServer } from './mcp-server.js';
import { PROVIDERS } from './providers/index.js';
import { request } from './providers/http.js';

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
let typingAt = 0;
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

const PANEL_W = 520;
function createPanel() {
  panel = new BrowserWindow({ width: PANEL_W, height: 76, show: false, frame: false, transparent: true, resizable: false, maximizable: false, minimizable: false, fullscreenable: false, skipTaskbar: true, hasShadow: false, title: 'SkyDesk', webPreferences: { ...web, backgroundThrottling: false } });
  panel.setAlwaysOnTop(true, 'screen-saver');
  panel.setContentProtection(true);
  panel.on('close', (e) => { if (!quitting) { e.preventDefault(); hidePanel(); } });
  lock(panel);
  placePanel(76, true);
  return panel.loadURL('app://ui/panel.html');
}
let panelMoved = false;
function placePanel(height, jump = false) {
  const b = panel.getBounds();
  if (panelMoved) { panel.setBounds({ x: b.x, y: b.y + b.height - height, width: PANEL_W, height }); return; }
  const a = (jump ? screen.getDisplayNearestPoint(screen.getCursorScreenPoint()) : screen.getDisplayMatching(b)).workArea;
  panel.setBounds({ x: Math.round(a.x + (a.width - PANEL_W) / 2), y: a.y + a.height - height - 16, width: PANEL_W, height });
}
function showPanel({ focus = true } = {}) {
  if (!panel.isVisible()) placePanel(panel.getBounds().height, true);
  desktop.currentWindow(); // recuerda la app en la que estaba el usuario
  if (focus) { panel.show(); panel.focus(); send({ type: 'focus' }); } else panel.showInactive();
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
  w.ready.then(() => w.webContents.send('sky:event', { ...msg, x: dip.x - d.bounds.x, y: dip.y - d.bounds.y, k: d.scaleFactor })).catch(() => {});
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
let pendingConfirm = null;
function send(m) { if (panel && !panel.isDestroyed()) panel.webContents.send('sky:event', m); }
function emit(e) {
  if (e.type === 'cursor') { toOverlay(e, { type: 'cursor', action: e.action }); return; }
  if (e.type === 'done' || e.type === 'error') allOverlays({ type: 'cursor-hide' });
  if (e.type === 'takeover') allOverlays({ type: 'takeover', on: e.on });
  if (e.type === 'state') tray?.setToolTip(e.state === 'idle' ? 'SkyDesk' : 'SkyDesk está trabajando');
  send(e);
}
function confirm(q) {
  return new Promise((resolve) => {
    const id = Math.random().toString(36).slice(2);
    const { signal } = session.abort;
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

function annotate({ clear, items = [] }) {
  if (clear) allOverlays({ type: 'annotate-clear' });
  let n = 0;
  for (const it of items.slice(0, 30)) {
    const r = it.id != null ? desktop.rows.get(it.id) : null;
    if (it.id != null && !r) continue;
    if (!r && (it.x == null || it.y == null)) continue;
    const p = r ? { x: r.x, y: r.y } : desktop.toScreen(Number(it.x), Number(it.y));
    toOverlay(r ? { x: r.x + r.w / 2, y: r.y + r.h / 2 } : p, { type: 'annotate', kind: it.kind, text: String(it.text || '').slice(0, 200), w: r?.w || 0, h: r?.h || 0 });
    n++;
  }
  if (n) send({ type: 'annotated', on: true });
  else if (clear) send({ type: 'annotated', on: false });
  return n || clear ? `Dibujado: ${n} anotaciones.` : 'No se dibujó nada: esos elementos no están en pantalla.';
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
    else if (wasVisible && panel.isFocused()) hidePanel();
    else Promise.race([noted, win.sleep(150)]).then(() => showPanel());
  }, 20);
}

// ---------- IPC ----------
const publicSettings = () => ({ ...settings.data, hasKey: { gemini: settings.hasSecret('gemini'), openai: settings.hasSecret('openai') }, version: app.getVersion(), store: !!process.windowsStore });
const providerDir = () => { const d = path.join(app.getPath('userData'), 'agente'); fs.mkdirSync(d, { recursive: true }); return d; };
const catalog = {};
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
    let warn;
    if (patch.shortcut && patch.shortcut !== before && !registerShortcut(settings.data.shortcut)) {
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
  submit: async (text) => {
    if (typeof text !== 'string') return;
    if (!session.running && !panel.isFocused()) await Promise.race([desktop.noteContext(), win.sleep(200)]); // orden hablada desde otra app
    session.submit(text.slice(0, 20000));
  },
  stop: () => session.stop(),
  newChat: async () => { if (session.running) return false; await session.reset(); allOverlays({ type: 'annotate-clear' }); return true; },
  confirm: (id, ok) => { if (pendingConfirm?.id === id) pendingConfirm.end(ok === true); },
  typing: () => { typingAt = performance.now(); },
  resize: (h) => { placePanel(Math.max(60, Math.min(640, Math.ceil(h)))); },
  move: (dx, dy) => { const [x, y] = panel.getPosition(); panelMoved = true; panel.setBounds({ x: Math.round(x + dx), y: Math.round(y + dy), width: PANEL_W, height: panel.getBounds().height }); },
  hide: () => hidePanel(),
  openSettings: () => openSettings(),
  clearAnnotations: () => { allOverlays({ type: 'annotate-clear' }); send({ type: 'annotated', on: false }); },
  link: (u) => { if (/^https:\/\//.test(u)) return shell.openExternal(u); return null; },
  transcribe: async (wav) => {
    const key = await settings.secret('gemini');
    if (!key) throw new Error('Falta la clave de Google AI Studio');
    const model = settings.data.providers.gemini.model;
    const r = await (await request(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`, {
      headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(20000),
      body: { contents: [{ role: 'user', parts: [{ text: 'Transcribe literalmente este audio en su idioma. Devuelve solo la transcripción, sin comentarios. Si no hay voz, devuelve una cadena vacía.' }, { inlineData: { mimeType: 'audio/wav', data: Buffer.from(wav).toString('base64') } }] }] },
    }, 'Google AI Studio')).json();
    return (r.candidates?.[0]?.content?.parts || []).filter((p) => !p.thought).map((p) => p.text || '').join('').trim();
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
function autostart() { if (app.isPackaged && !process.windowsStore) app.setLoginItemSettings({ openAtLogin: settings.data.autostart, args: [HIDDEN] }); }

async function pickProvider() {
  if (settings.data.provider) return;
  // Primera vez: usa el primer plan que ya tenga sesión iniciada en este PC.
  for (const id of ['codex', 'opencode']) {
    const r = await providerStatus(id);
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
    userTyping: () => !panel.isDestroyed() && panel.isFocused() && performance.now() - typingAt < 1500,
  });
  mcp = new McpServer({ tools: TOOLS, call: (name, args) => session.callTool(name, args, session.abort?.signal) });
  session = new Session({
    desktop,
    settings: () => settings.data,
    emit,
    annotate,
    confirm,
    saveMemory: async (n) => { handlers.update({ memory: [...settings.data.memory, n] }); },
    createProvider: async (id, o) => {
      if (!PROVIDERS[id]) throw new Error('Elige un proveedor en Ajustes');
      const key = settings.secrets[id] ? await settings.secret(id) : '';
      return PROVIDERS[id].create({ ...o, key, dir: providerDir(), mcp });
    },
  });
  desktop.uia.start().catch(() => {});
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
  if (!registerShortcut(settings.data.shortcut)) send({ type: 'notice', text: `El atajo ${settings.data.shortcut} lo usa otra app. Cámbialo en Ajustes.` });
  const poll = setInterval(() => {
    if (panel.isDestroyed()) clearInterval(poll); // al salir, las ventanas desaparecen antes que los temporizadores
    else if (panel.isVisible() && !session.running) desktop.currentWindow();
  }, 400);
  screen.on('display-removed', (_e, d) => { overlays.get(d.id)?.destroy(); overlays.delete(d.id); });
  screen.on('display-metrics-changed', (_e, d) => { const w = overlays.get(d.id); if (w && !w.isDestroyed()) w.setBounds(d.bounds); });
  if (!process.argv.includes(HIDDEN)) showPanel();
  await pickProvider();
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => showPanel());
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
