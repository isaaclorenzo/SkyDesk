// Lector de interfaz: habla con UI Automation (COM) directamente, sin PowerShell.
// Corre en un proceso aparte porque una ventana colgada puede bloquear la llamada; si pasa, se mata y se reinicia.
import koffi from 'koffi';

const ole32 = koffi.load('ole32.dll');
const oleaut32 = koffi.load('oleaut32.dll');
const kernel32 = koffi.load('kernel32.dll');
koffi.struct('SDH_POINT', { x: 'int32', y: 'int32' });
const CoInitializeEx = ole32.func('int __stdcall CoInitializeEx(intptr r, uint32 f)');
const CoCreateInstance = ole32.func('int __stdcall CoCreateInstance(void* clsid, intptr outer, uint32 ctx, void* iid, void* out)');
const SysAllocStringLen = oleaut32.func('intptr __stdcall SysAllocStringLen(void* s, uint32 n)');
const SysStringLen = oleaut32.func('uint32 __stdcall SysStringLen(intptr s)');
const SysFreeString = oleaut32.func('void __stdcall SysFreeString(intptr s)');
const VariantClear = oleaut32.func('int __stdcall VariantClear(void* v)');
const SendMessageTimeoutW = koffi.load('user32.dll').func('intptr __stdcall SendMessageTimeoutW(intptr h, uint32 msg, intptr w, intptr l, uint32 flags, uint32 ms, void* out)');
const copy = kernel32.func('void __stdcall RtlMoveMemory(void* dst, intptr src, size_t n)');

// ---------- COM ----------
const ptrBuf = Buffer.alloc(8);
function readPtr(at) { copy(ptrBuf, at, 8); return Number(ptrBuf.readBigUInt64LE()); }
function guid(s) {
  const [a, b, c, d, e] = s.split('-');
  const g = Buffer.alloc(16);
  g.writeUInt32LE(parseInt(a, 16), 0);
  g.writeUInt16LE(parseInt(b, 16), 4);
  g.writeUInt16LE(parseInt(c, 16), 6);
  Buffer.from(d + e, 'hex').copy(g, 8);
  return g;
}
const TYPES = { i: 'int', p: 'intptr', b: 'void*', d: 'double', P: 'SDH_POINT' };
const protos = {};
const tables = new Map();
let lastObj = 0; // se pregunta muchas veces seguidas al mismo objeto: basta con buscar su tabla una vez
let lastTable;
/** Método `index` de la tabla virtual de un objeto COM. */
function method(obj, index, sig) {
  if (!obj) throw new Error('stale');
  let table = lastTable;
  if (obj !== lastObj) {
    const vt = readPtr(obj);
    table = tables.get(vt);
    if (!table) { table = []; table.vt = vt; tables.set(vt, table); }
    lastObj = obj;
    lastTable = table;
  }
  if (!table[index]) {
    protos[sig] ??= koffi.proto(`int __stdcall SDH_${sig || 'none'}(${['intptr self', ...[...sig].map((t, i) => `${TYPES[t]} a${i}`)].join(', ')})`);
    table[index] = koffi.decode(BigInt(readPtr(table.vt + index * 8)), protos[sig]);
  }
  return table[index];
}
const GONE = new Set([0x80040201, 0x80010108, 0x800706ba, 0x800706be, 0x80004005]);
function check(hr) {
  if (hr >= 0) return;
  const code = hr >>> 0;
  throw new Error(GONE.has(code) ? 'stale' : code === 0x80131505 ? 'La ventana no responde a la lectura de interfaz' : `UI Automation: 0x${code.toString(16)}`);
}
function call(obj, index, sig, ...args) { check(method(obj, index, sig)(obj, ...args)); }
function get(obj, index, sig, ...args) {
  const out = Buffer.alloc(8);
  call(obj, index, `${sig}b`, ...args, out);
  return Number(out.readBigUInt64LE());
}
function getInt(obj, index) {
  const out = Buffer.alloc(8);
  call(obj, index, 'b', out);
  return out.readInt32LE();
}
const release = (obj) => { if (obj) { method(obj, 2, '')(obj); lastObj = 0; } };

function bstr(p, max = 1e6) {
  if (!p) return '';
  const n = Math.min(max, SysStringLen(p));
  if (!n) return '';
  const b = Buffer.alloc(n * 2);
  copy(b, p, b.length);
  return b.toString('utf16le');
}
function takeBstr(p, max) { try { return bstr(p, max); } finally { SysFreeString(p); } }
function withBstr(text, fn) {
  const b = Buffer.from(text, 'utf16le');
  const p = SysAllocStringLen(b.length ? b : Buffer.alloc(2), b.length / 2);
  try { return fn(p); } finally { SysFreeString(p); }
}
function safeArray(p, size, read) {
  const h = Buffer.alloc(32);
  copy(h, p, 32);
  const n = h.readUInt32LE(24);
  if (!n) return [];
  const b = Buffer.alloc(n * size);
  copy(b, Number(h.readBigUInt64LE(16)), b.length);
  return Array.from({ length: n }, (_, i) => read(b, i * size));
}
const variant = Buffer.alloc(24);
function takeVariant(max) {
  const vt = variant.readUInt16LE(0);
  if (vt === 3) return variant.readInt32LE(8);
  if (vt === 11) return variant.readInt16LE(8) !== 0;
  if (vt === 5) return variant.readDoubleLE(8);
  if (vt === 0) return null;
  const p = Number(variant.readBigUInt64LE(8));
  try {
    if (vt === 8) return bstr(p, max);
    if (vt === 0x2005) return p ? safeArray(p, 8, (b, o) => b.readDoubleLE(o)) : null;
    if (vt === 0x2003) return p ? safeArray(p, 4, (b, o) => b.readInt32LE(o)) : null;
    return null;
  } finally { VariantClear(variant); }
}

// ---------- UI Automation ----------
const P = {
  runtimeId: 30000, rect: 30001, type: 30003, name: 30005, focus: 30008, enabled: 30010, automationId: 30011, help: 30013, password: 30019, hwnd: 30020, offscreen: 30022,
  hasExpand: 30028, hasInvoke: 30031, hasRange: 30033, hasScroll: 30034, hasSelect: 30036, hasText: 30040, hasToggle: 30041, hasValue: 30043,
  value: 30045, readOnly: 30046, range: 30047, expand: 30070, selected: 30079, toggle: 30086,
};
const TYPE = ['Button', 'Calendar', 'CheckBox', 'ComboBox', 'Edit', 'Hyperlink', 'Image', 'ListItem', 'List', 'Menu', 'MenuBar', 'MenuItem', 'ProgressBar', 'RadioButton', 'ScrollBar', 'Slider', 'Spinner', 'StatusBar', 'Tab', 'TabItem', 'Text', 'ToolBar', 'ToolTip', 'Tree', 'TreeItem', 'Custom', 'Group', 'Thumb', 'DataGrid', 'DataItem', 'Document', 'SplitButton', 'Window', 'Pane', 'Header', 'HeaderItem', 'Table', 'TitleBar', 'Separator', 'SemanticZoom', 'AppBar'];
const SKIP = new Set(['Thumb', 'Separator', 'ScrollBar', 'TitleBar']);
const PATTERN = {
  invoke: [10000, guid('fb377fbe-8ea6-46d5-9c73-6499642d3059')],
  value: [10002, guid('a94cd8b1-0844-4cd6-9d2d-640537ab39e9')],
  range: [10003, guid('59213f4f-7346-49e5-b120-80555987a148')],
  expand: [10005, guid('619be086-1f4e-4ee4-bafa-210128738730')],
  select: [10010, guid('a8efa66a-0fda-421a-9194-38021f3578ea')],
  text: [10014, guid('32eba289-3583-42c9-9c59-3b6d9a1e9b6a')],
  toggle: [10015, guid('94cf8058-9b8d-4ab9-8bfd-4cd0a33c8c70')],
  scrollItem: [10017, guid('b488300f-d015-4f19-9c29-bb595e3645ef')],
  legacy: [10018, guid('828055ad-355b-4435-86d5-3b51c14a9b1b')],
};

let uia;
let cache;
let brief; // lo justo para apuntar o saber qué tiene el foco: pedirlo todo cuesta varias veces más
let visible;
let walker;
function init() {
  CoInitializeEx(0, 0);
  const out = Buffer.alloc(8);
  check(CoCreateInstance(guid('e22ad333-b25f-460c-83d0-0581107395c9'), 0, 1, guid('34723aff-0c9d-49d0-9896-7ab52df8cd8a'), out));
  uia = Number(out.readBigUInt64LE());
  call(uia, 59, 'i', 0); // leer no debe robar el foco
  call(uia, 61, 'i', 2000);
  call(uia, 63, 'i', 3000);
  cache = get(uia, 20, '');
  for (const id of Object.values(P)) call(cache, 3, 'i', id);
  brief = get(uia, 20, '');
  for (const id of [P.rect, P.type, P.name, P.help, P.enabled, P.password, P.offscreen, P.hwnd]) call(brief, 3, 'i', id);
  const no = Buffer.alloc(24);
  no.writeUInt16LE(11, 0);
  visible = get(uia, 23, 'ib', P.offscreen, no);
  walker = get(uia, 14, '');
}

const prop = (el, id, max) => { call(el, 12, 'ib', id, variant); return takeVariant(max); };
const typeOf = (el) => TYPE[prop(el, P.type) - 50000] || 'Custom';

let byId = new Map();
let byRuntime = new Map();
let bySight = new Map();
let next = 1;
// Flechas y huecos de las barras de desplazamiento: para eso está la acción scroll.
const SCROLL_PARTS = /^((Up|Down|Left|Right)(Page)?Button|(Vertical|Horizontal)?(Small|Large)(In|De)crease|(Small|Large)(In|De)crement)$/;

function readElement(el, ids, sights, used) {
  const type = typeOf(el);
  if (SKIP.has(type)) return null;
  if (type === 'Button' && SCROLL_PARTS.test(prop(el, P.automationId, 60) || '')) return null;
  const r = prop(el, P.rect);
  if (!r || r.length < 4 || !(r[2] >= 2 && r[3] >= 2)) return null;
  let flags = prop(el, P.enabled) ? 1 : 0;
  const password = prop(el, P.password);
  if (password) flags |= 2;
  if (prop(el, P.hasInvoke)) flags |= 4;
  let value = '';
  if (prop(el, P.hasValue)) {
    flags |= 8;
    if (prop(el, P.readOnly)) flags |= 1024;
    if (!password) value = prop(el, P.value, 300) || '';
  } else if (prop(el, P.hasRange)) { flags |= 8; value = String(Math.round((prop(el, P.range) ?? 0) * 100) / 100); }
  let state = '';
  if (prop(el, P.hasToggle)) { flags |= 16; state = ['Off', 'On', 'Mixed'][prop(el, P.toggle)] || ''; }
  if (prop(el, P.hasExpand)) { flags |= 32; state = ['Collapsed', 'Expanded', 'Expanded'][prop(el, P.expand)] || state; }
  if (prop(el, P.hasSelect)) { flags |= 64; if (prop(el, P.selected)) state = 'Selected'; }
  if (prop(el, P.hasScroll)) flags |= 128;
  if (prop(el, P.focus)) flags |= 512;
  if (prop(el, P.hasText)) flags |= 2048;
  let name = prop(el, P.name, 300) || prop(el, P.help, 300) || '';
  if (!name && flags & 0x18) name = prop(el, P.automationId, 60) || '';
  if (!name && !value && !(flags & 0x9c)) return null;
  const rid = (prop(el, P.runtimeId) || []).join('.');
  // Algunas ventanas clásicas cambian el identificador interno en cada lectura: se reconoce el elemento por su aspecto.
  const box = r.map(Math.round);
  const sight = `${type}|${name}|${box}`;
  let id = (rid && byRuntime.get(rid)) || bySight.get(sight);
  if (!id || used.has(id)) id = next++;
  if (rid) ids.set(rid, id);
  sights.set(sight, id);
  return [id, type, name, value, ...box, flags, state];
}

function readTree({ hwnds, max }) {
  const rows = [];
  const ids = new Map();
  const els = new Map();
  const sights = new Map();
  let truncated = false;
  let failure;
  const ms = [0, 0]; // pedir los datos a la ventana y leerlos aquí
  for (const hwnd of hwnds) {
    let root = 0;
    let list = 0;
    let t = performance.now();
    try {
      root = get(uia, 6, 'p', hwnd);
      list = get(root, 8, 'ipp', 4, visible, cache);
      const n = getInt(list, 3);
      ms[0] += performance.now() - t;
      t = performance.now();
      for (let i = 0; i < n; i++) {
        if (rows.length >= max) { truncated = true; break; }
        const el = get(list, 4, 'i', i);
        const row = readElement(el, ids, sights, els);
        if (!row) { release(el); continue; }
        els.set(row[0], el);
        rows.push(row);
      }
      ms[1] += performance.now() - t;
    } catch (e) { failure = e; } finally { release(list); release(root); }
  }
  // Se olvidan los elementos que ya no están: un número caducado falla en vez de tocar otra cosa.
  for (const el of byId.values()) release(el);
  byId = els;
  byRuntime = ids;
  bySight = sights;
  if (failure && !rows.length) throw new Error(failure.message === 'stale' ? 'La ventana se cerró' : failure.message);
  return { rows, truncated, ms };
}

function usePattern(el, name, fn) {
  const [id, iid] = PATTERN[name];
  const out = Buffer.alloc(8);
  if (method(el, 14, 'ibb')(el, id, iid, out) < 0) return undefined;
  const p = Number(out.readBigUInt64LE());
  if (!p) return undefined;
  try { return fn(p) ?? true; } finally { release(p); }
}
/** Copia recién leída de un elemento. */
function fresh(el, fn) {
  const c = get(el, 9, 'p', brief);
  try { return fn(c); } finally { release(c); }
}

function textOf(el, max) {
  if (fresh(el, (c) => prop(c, P.password))) return '';
  const t = usePattern(el, 'text', (p) => {
    const range = get(p, 7, '');
    try { return takeBstr(get(range, 12, 'i', max), max); } finally { release(range); }
  });
  if (typeof t === 'string' && t) return t;
  const v = usePattern(el, 'value', (p) => takeBstr(get(p, 4, ''), max));
  return typeof v === 'string' && v ? v : fresh(el, (c) => prop(c, P.name, max) || '');
}
function selection(el) {
  const s = usePattern(el, 'text', (p) => {
    const list = get(p, 5, '');
    if (!list) return '';
    try {
      const parts = [];
      for (let i = 0, n = Math.min(20, getInt(list, 3)); i < n; i++) {
        const range = get(list, 4, 'i', i);
        try { parts.push(takeBstr(get(range, 12, 'i', 20000), 20000)); } finally { release(range); }
      }
      return parts.join('\n');
    } finally { release(list); }
  });
  if (typeof s === 'string' && s) return s;
  // Los campos clásicos de Windows no la publican: se les pregunta a la antigua (EM_GETSEL).
  const h = prop(el, P.hwnd);
  const out = Buffer.alloc(8);
  if (!h || typeOf(el) !== 'Edit' || !SendMessageTimeoutW(h, 0xb0, 0, 0, 2, 500, out)) return '';
  const [a, b] = [out.readUInt16LE(0), out.readUInt16LE(2)];
  return b > a ? textOf(el, 65535).slice(a, b) : '';
}

const actions = {
  rect: (el) => fresh(el, (c) => {
    const r = prop(c, P.rect);
    if (!r || !(r[2] > 0)) throw new Error('stale');
    return { x: r[0], y: r[1], w: r[2], h: r[3], name: prop(c, P.name, 300) || '', type: typeOf(c), enabled: prop(c, P.enabled), password: prop(c, P.password), offscreen: prop(c, P.offscreen) };
  }),
  show: (el) => ({ done: !!usePattern(el, 'scrollItem', (p) => call(p, 3, '')) }),
  focus: (el) => { call(el, 3, ''); return { done: true }; },
  value: (el, { text, empty }) => {
    const r = usePattern(el, 'value', (p) => {
      if (getInt(p, 5) || (empty && takeBstr(get(p, 4, ''), 10))) return { done: false };
      withBstr(text, (s) => call(p, 3, 'p', s));
      return { done: true, value: takeBstr(get(p, 4, '')) };
    });
    if (r) return r;
    if (empty) return { done: false };
    const n = Number(String(text).replace(',', '.'));
    if (!Number.isFinite(n)) return { done: false };
    return usePattern(el, 'range', (p) => { call(p, 3, 'd', n); return { done: true, value: text }; }) || { done: false };
  },
  press: (el) => ({
    done: !!(usePattern(el, 'invoke', (p) => call(p, 3, '')) || usePattern(el, 'toggle', (p) => call(p, 3, '')) || usePattern(el, 'select', (p) => call(p, 3, ''))
      || usePattern(el, 'expand', (p) => call(p, getInt(p, 5) === 0 ? 3 : 4, '')) || usePattern(el, 'legacy', (p) => call(p, 4, ''))),
  }),
  text: (el, { max = 30000 }) => ({ text: textOf(el, max) }),
};

const NAMED_PARENT = new Set(['Button', 'Hyperlink', 'MenuItem', 'ListItem', 'SplitButton', 'TabItem', 'CheckBox']);
/** Nombre del elemento y de sus contenedores próximos: el punto puede caer en el icono de un botón. */
function info(el) {
  const names = [];
  const first = { name: prop(el, P.name, 300) || '', type: typeOf(el), password: !!prop(el, P.password) };
  let n = el;
  for (let i = 0; i < 3 && n; i++) {
    if (i && !NAMED_PARENT.has(typeOf(n))) break;
    const name = prop(n, P.name, 300) || prop(n, P.help, 300);
    if (name) names.push(name);
    let up = 0;
    try { up = get(walker, 9, 'pp', n, brief); } catch { /* sin contenedor */ }
    release(n);
    n = up;
  }
  release(n);
  return { ...first, names };
}

const commands = {
  tree: readTree,
  act: (q) => {
    const el = byId.get(q.id);
    if (!el) throw new Error('stale');
    if (!Object.hasOwn(actions, q.action)) throw new Error('Acción desconocida');
    return actions[q.action](el, q);
  },
  at: ({ x, y }) => info(get(uia, 11, 'Pp', { x: Math.round(x), y: Math.round(y) }, brief)),
  focused: () => info(get(uia, 12, 'p', brief)),
  /** Escribe en el campo que tiene el foco, solo si está vacío y no es de contraseña. */
  fill: ({ text }) => {
    const el = get(uia, 12, 'p', brief);
    try { return prop(el, P.password) || typeOf(el) !== 'Edit' ? { done: false } : actions.value(el, { text, empty: true }); } finally { release(el); }
  },
  // TEMPORAL: cuánto encarece la lectura cada propiedad.
  variants: ({ hwnd }) => {
    const time = (c, cond) => { const t = []; let n; for (let i = 0; i < 5; i++) { const s = performance.now(); const root = get(uia, 6, 'p', hwnd); const list = get(root, 8, 'ipp', 4, cond, c); n = getInt(list, 3); release(list); release(root); t.push(performance.now() - s); } return `${t.sort((a, b) => a - b)[2].toFixed(1)} (${n})`; };
    const make = (ids) => { const c = get(uia, 20, ''); for (const id of ids) call(c, 3, 'i', id); return c; };
    const all = Object.values(P);
    const yes = get(uia, 21, '');
    const out = { todo: time(cache, visible), breve: time(brief, visible), nada: time(make([]), visible), 'todo sin filtro': time(cache, yes) };
    for (const [k, id] of Object.entries(P)) out[`solo ${k}`] = time(make([id]), visible);
    for (const [k, id] of Object.entries(P)) out[`sin ${k}`] = time(make(all.filter((x) => x !== id)), visible);
    return out;
  },
  selection: () => {
    const el = get(uia, 12, 'p', brief);
    try { return { text: prop(el, P.password) ? '' : selection(el) }; } finally { release(el); }
  },
};

const port = process.parentPort;
port.on('message', ({ data: q }) => {
  try {
    if (!Object.hasOwn(commands, q.cmd)) throw new Error('Orden desconocida');
    port.postMessage({ rid: q.rid, ok: true, res: commands[q.cmd](q) });
  } catch (e) { port.postMessage({ rid: q.rid, ok: false, error: e.message }); }
});
init();
port.postMessage({ ready: true });
