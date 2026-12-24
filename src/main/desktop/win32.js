// Acceso a la API de Windows mediante koffi. Todas las coordenadas son píxeles físicos.
import koffi from 'koffi';
import path from 'node:path';

const user32 = koffi.load('user32.dll');
const kernel32 = koffi.load('kernel32.dll');
const advapi32 = koffi.load('advapi32.dll');
const dwmapi = koffi.load('dwmapi.dll');

koffi.struct('SD_POINT', { x: 'int32', y: 'int32' });
koffi.struct('SD_RECT', { left: 'int32', top: 'int32', right: 'int32', bottom: 'int32' });
koffi.struct('SD_LASTINPUT', { cbSize: 'uint32', dwTime: 'uint32' });
const EnumProc = koffi.proto('int __stdcall SD_EnumProc(intptr hwnd, intptr lp)');

const f = {
  SendInput: user32.func('uint32 __stdcall SendInput(uint32 n, void* p, int cb)'),
  GetForegroundWindow: user32.func('intptr __stdcall GetForegroundWindow()'),
  SetForegroundWindow: user32.func('int __stdcall SetForegroundWindow(intptr h)'),
  EnumWindows: user32.func('EnumWindows', 'int', [koffi.pointer(EnumProc), 'intptr']),
  GetWindowTextW: user32.func('int __stdcall GetWindowTextW(intptr h, void* buf, int n)'),
  GetClassNameW: user32.func('int __stdcall GetClassNameW(intptr h, void* buf, int n)'),
  GetWindowThreadProcessId: user32.func('uint32 __stdcall GetWindowThreadProcessId(intptr h, _Out_ uint32* pid)'),
  IsWindow: user32.func('int __stdcall IsWindow(intptr h)'),
  IsWindowVisible: user32.func('int __stdcall IsWindowVisible(intptr h)'),
  IsIconic: user32.func('int __stdcall IsIconic(intptr h)'),
  ShowWindow: user32.func('int __stdcall ShowWindow(intptr h, int cmd)'),
  GetWindowRect: user32.func('int __stdcall GetWindowRect(intptr h, _Out_ SD_RECT* r)'),
  WindowFromPoint: user32.func('intptr __stdcall WindowFromPoint(SD_POINT p)'),
  GetAncestor: user32.func('intptr __stdcall GetAncestor(intptr h, uint32 flags)'),
  GetWindow: user32.func('intptr __stdcall GetWindow(intptr h, uint32 cmd)'),
  GetCursorPos: user32.func('int __stdcall GetCursorPos(_Out_ SD_POINT* p)'),
  GetAsyncKeyState: user32.func('int16 __stdcall GetAsyncKeyState(int vk)'),
  GetSystemMetrics: user32.func('int __stdcall GetSystemMetrics(int i)'),
  GetLastInputInfo: user32.func('int __stdcall GetLastInputInfo(_Inout_ SD_LASTINPUT* i)'),
  VkKeyScanW: user32.func('int16 __stdcall VkKeyScanW(uint16 ch)'),
  OpenProcess: kernel32.func('intptr __stdcall OpenProcess(uint32 access, int inherit, uint32 pid)'),
  CloseHandle: kernel32.func('int __stdcall CloseHandle(intptr h)'),
  QueryFullProcessImageNameW: kernel32.func('int __stdcall QueryFullProcessImageNameW(intptr h, uint32 flags, void* buf, _Inout_ uint32* size)'),
  OpenProcessToken: advapi32.func('int __stdcall OpenProcessToken(intptr h, uint32 access, _Out_ intptr* tok)'),
  GetTokenInformation: advapi32.func('int __stdcall GetTokenInformation(intptr t, int cls, _Out_ uint32* info, uint32 len, _Out_ uint32* ret)'),
  DwmGetWindowAttribute: dwmapi.func('int __stdcall DwmGetWindowAttribute(intptr h, uint32 attr, _Out_ uint32* v, uint32 cb)'),
};

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const wstr = (buf, n) => buf.toString('utf16le', 0, n * 2);

// ---------- Ventanas ----------
export const foreground = () => Number(f.GetForegroundWindow());
export const rootOf = (h) => Number(f.GetAncestor(h, 2));
export const isWindow = (h) => !!f.IsWindow(h);

export function title(h) {
  const b = Buffer.alloc(1024);
  return wstr(b, f.GetWindowTextW(h, b, 512));
}
export function className(h) {
  const b = Buffer.alloc(512);
  return wstr(b, f.GetClassNameW(h, b, 256));
}
export function pidOf(h) {
  const out = [0];
  f.GetWindowThreadProcessId(h, out);
  return out[0];
}
export function rect(h) {
  const r = {};
  f.GetWindowRect(h, r);
  return { x: r.left, y: r.top, w: r.right - r.left, h: r.bottom - r.top };
}
function cloaked(h) {
  const v = [0];
  return f.DwmGetWindowAttribute(h, 14, v, 4) === 0 && v[0] !== 0;
}

const procCache = new Map();
export function processInfo(pid) {
  const hit = procCache.get(pid);
  if (hit && Date.now() - hit.at < 5000) return hit.v;
  let name = '';
  let elevated = false;
  const h = Number(f.OpenProcess(0x1000, 0, pid));
  if (h) {
    const b = Buffer.alloc(2048);
    const size = [1024];
    if (f.QueryFullProcessImageNameW(h, 0, b, size)) name = path.win32.basename(wstr(b, size[0])).toLowerCase();
    const tok = [0];
    if (f.OpenProcessToken(h, 8, tok)) {
      const e = [0];
      if (f.GetTokenInformation(tok[0], 20, e, 4, [0])) elevated = !!e[0];
      f.CloseHandle(tok[0]);
    } else elevated = true; // no nos dejan mirarlo: está por encima de nosotros
    f.CloseHandle(h);
  }
  const v = { name, elevated };
  procCache.set(pid, { at: Date.now(), v });
  return v;
}

// Windows solo impide controlar ventanas con más privilegios que los nuestros.
let selfElevated;
const outranks = (elevated) => elevated && !(selfElevated ??= processInfo(process.pid).elevated);

export function windowInfo(h) {
  const pid = pidOf(h);
  const p = processInfo(pid);
  return { hwnd: h, pid, title: title(h), cls: className(h), rect: rect(h), process: p.name, elevated: outranks(p.elevated) };
}

export function listWindows({ all = false } = {}) {
  const hs = [];
  f.EnumWindows((h) => { hs.push(Number(h)); return 1; }, 0);
  return hs.filter((h) => f.IsWindowVisible(h) && !cloaked(h)).map((h) => windowInfo(h))
    .filter((w) => all || (w.title && w.cls !== 'Progman' && w.rect.w > 1));
}

/** Menús, desplegables y diálogos que pertenecen a la ventana dada. */
export function popupsOf(h) {
  // Se llama en cada lectura: primero lo barato, y solo para las ventanas de ese programa.
  const pid = pidOf(h);
  const hs = [];
  f.EnumWindows((w) => { hs.push(Number(w)); return 1; }, 0);
  return hs.filter((w) => {
    if (w === h || pidOf(w) !== pid || !f.IsWindowVisible(w)) return false;
    const r = rect(w);
    return r.w > 4 && r.h > 4 && !cloaked(w) && (className(w) === '#32768' || Number(f.GetWindow(w, 4)) === h);
  });
}

export function rootAt(x, y) {
  return rootOf(Number(f.WindowFromPoint({ x: Math.round(x), y: Math.round(y) })));
}

export async function focusWindow(h) {
  if (f.IsIconic(h)) f.ShowWindow(h, 9);
  for (let i = 0; i < 4; i++) {
    if (foreground() === h) return true;
    // Windows solo cede el foco a quien envió la última entrada: tecla sin función asignada.
    if (i) send([key(0xe8, false), key(0xe8, true)]);
    f.SetForegroundWindow(h);
    for (const end = performance.now() + 40 + i * 40; performance.now() < end;) {
      await sleep(5);
      if (foreground() === h) return true;
    }
  }
  return foreground() === h;
}

// ---------- Entrada ----------
const INPUT_SIZE = 40;
function mouse(flags, dx = 0, dy = 0, data = 0) {
  const b = Buffer.alloc(INPUT_SIZE);
  b.writeUInt32LE(0, 0);
  b.writeInt32LE(dx, 8);
  b.writeInt32LE(dy, 12);
  b.writeInt32LE(data, 16);
  b.writeUInt32LE(flags >>> 0, 20);
  return b;
}
function key(vk, up, scan = 0, flags = 0) {
  const b = Buffer.alloc(INPUT_SIZE);
  b.writeUInt32LE(1, 0);
  b.writeUInt16LE(vk, 8);
  b.writeUInt16LE(scan, 10);
  b.writeUInt32LE((flags | (up ? 2 : 0) | (EXTENDED.has(vk) ? 1 : 0)) >>> 0, 12);
  return b;
}

export const injected = { at: 0, tick: 0, cursor: null, aim: null, esc: 0 };
export function lastInputTick() {
  const i = { cbSize: 8, dwTime: 0 };
  f.GetLastInputInfo(i);
  return i.dwTime;
}
export function cursor() {
  const p = {};
  f.GetCursorPos(p);
  return { x: p.x, y: p.y };
}
export function markInjected() {
  injected.at = performance.now();
  injected.tick = lastInputTick();
  injected.cursor = cursor();
}
function send(list) {
  injected.at = performance.now();
  const n = f.SendInput(list.length, Buffer.concat(list), INPUT_SIZE);
  markInjected();
  if (n !== list.length) throw new Error('Windows rechazó la entrada (¿ventana con más privilegios o pantalla segura?)');
}

const held = new Set();
export function releaseAll() {
  const list = [...held].reverse().map((vk) => key(vk, true));
  held.clear();
  if (mouseHeld) { list.push(mouse(mouseHeld)); mouseHeld = 0; }
  if (list.length) send(list);
}

const metrics = () => ({ x: f.GetSystemMetrics(76), y: f.GetSystemMetrics(77), w: f.GetSystemMetrics(78), h: f.GetSystemMetrics(79) });
function moveInput(x, y) {
  const m = metrics();
  injected.aim = { x, y };
  return mouse(0x1 | 0x8000 | 0x4000, Math.round(((x - m.x) * 65535) / (m.w - 1)), Math.round(((y - m.y) * 65535) / (m.h - 1)));
}

/** Mueve el cursor con una curva de frenado; duration 0 = salto directo. */
export async function moveTo(x, y, duration = 0, check = () => {}) {
  const from = cursor();
  let last = from;
  const steps = Math.min(60, Math.floor(duration / 8));
  const start = performance.now();
  while (steps > 1) {
    const t = Math.min(1, (performance.now() - start) / duration);
    if (t >= 1) break;
    const e = 1 - (1 - t) ** 3;
    check(last);
    last = { x: from.x + (x - from.x) * e, y: from.y + (y - from.y) * e };
    send([moveInput(last.x, last.y)]);
    await sleep(8);
  }
  check(last);
  send([moveInput(x, y)]);
}

let mouseHeld = 0;
function buttons(which) {
  // Si el usuario tiene los botones intercambiados, el clic físico «izquierdo» es el derecho.
  const swapped = !!f.GetSystemMetrics(23);
  const left = (which === 'left') !== swapped;
  return left ? [0x2, 0x4] : [0x8, 0x10];
}
export function click(button = 'left', times = 1) {
  const [down, up] = buttons(button);
  const list = [];
  for (let i = 0; i < times; i++) list.push(mouse(down), mouse(up));
  send(list);
}
export async function drag(x1, y1, x2, y2, check) {
  const [down, up] = buttons('left');
  await moveTo(x1, y1, 0, check);
  mouseHeld = up;
  send([mouse(down)]);
  try {
    await sleep(60);
    await moveTo(x2, y2, 260, check);
    await sleep(40);
  } finally { releaseAll(); }
}
export function wheel(dir, notches = 3) {
  const d = 120 * notches;
  if (dir === 'left' || dir === 'right') send([mouse(0x1000, 0, 0, dir === 'right' ? d : -d)]);
  else send([mouse(0x800, 0, 0, dir === 'up' ? d : -d)]);
}

const EXTENDED = new Set([0x21, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x28, 0x2d, 0x2e, 0x5b, 0x5d, 0xad, 0xae, 0xaf, 0xb0, 0xb1, 0xb3]);
const VK = {
  ctrl: 0x11, control: 0x11, shift: 0x10, mayus: 0x10, alt: 0x12, win: 0x5b, meta: 0x5b, cmd: 0x5b, super: 0x5b, windows: 0x5b,
  enter: 0x0d, return: 0x0d, intro: 0x0d, tab: 0x09, esc: 0x1b, escape: 0x1b, space: 0x20, espacio: 0x20,
  backspace: 0x08, retroceso: 0x08, delete: 0x2e, del: 0x2e, supr: 0x2e, insert: 0x2d,
  up: 0x26, arriba: 0x26, down: 0x28, abajo: 0x28, left: 0x25, izquierda: 0x25, right: 0x27, derecha: 0x27,
  arrowup: 0x26, arrowdown: 0x28, arrowleft: 0x25, arrowright: 0x27,
  home: 0x24, inicio: 0x24, end: 0x23, fin: 0x23, pageup: 0x21, repag: 0x21, pagedown: 0x22, avpag: 0x22,
  printscreen: 0x2c, capslock: 0x14, menu: 0x5d, volumemute: 0xad, volumedown: 0xae, volumeup: 0xaf, nexttrack: 0xb0, prevtrack: 0xb1, playpause: 0xb3, plus: 0xbb, minus: 0xbd,
};
const NAMES = { control: 'ctrl', meta: 'win', cmd: 'win', super: 'win', windows: 'win', return: 'enter', intro: 'enter', escape: 'esc', del: 'delete', supr: 'delete', mayus: 'shift', retroceso: 'backspace' };

/** «Ctrl + Shift + S» → ['ctrl','shift','s'] */
export function parseKeys(combo) {
  const s = String(combo).trim().toLowerCase();
  if (s === '+') return ['plus'];
  const parts = s.replace(/\+\+$/, '+plus').split(/\s*\+\s*/).filter(Boolean).map((p) => NAMES[p] || p);
  for (const p of parts) {
    if (!VK[p] && !/^f([1-9]|1\d|2[0-4])$/.test(p) && [...p].length !== 1) throw new Error(`Tecla desconocida: «${p}»`);
  }
  if (!parts.length) throw new Error('Falta la tecla');
  return parts;
}
export function pressKeys(combo) {
  const parts = parseKeys(combo);
  const vks = [];
  for (const p of parts) {
    if (VK[p]) vks.push(VK[p]);
    else if (p.length > 1) vks.push(0x6f + Number(p.slice(1)));
    else {
      const r = f.VkKeyScanW(p.charCodeAt(0));
      if (r === -1) throw new Error(`No hay tecla para «${p}» en este teclado`);
      if (r & 0x100 && !vks.includes(0x10)) vks.push(0x10);
      if ((r & 0x600) === 0x600) vks.push(0x11, 0x12);
      vks.push(r & 0xff);
    }
  }
  if (vks.includes(0x1b)) injected.esc = performance.now();
  vks.forEach((v) => held.add(v));
  try { send(vks.map((v) => key(v, false))); } finally { releaseAll(); }
}

export async function typeText(text, check = () => {}) {
  const units = String(text).replace(/\r\n?/g, '\n');
  let batch = [];
  const flush = async () => { if (batch.length) { check(); send(batch); batch = []; await sleep(1); } };
  for (let i = 0; i < units.length; i++) {
    const c = units.charCodeAt(i);
    if (c === 10 || c === 9) {
      await flush();
      batch.push(key(c === 10 ? 0x0d : 0x09, false), key(c === 10 ? 0x0d : 0x09, true));
      await flush();
    } else batch.push(key(0, false, c, 4), key(0, true, c, 4));
    if (batch.length >= 120) await flush();
  }
  await flush();
}

export const keyDown = (vk) => (f.GetAsyncKeyState(vk) & 0x8000) !== 0;
export const VK_ESCAPE = 0x1b;
