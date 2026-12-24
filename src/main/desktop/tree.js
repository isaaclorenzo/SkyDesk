// Convierte las filas de UI Automation en un texto compacto para el modelo.
import { FLAG } from './uia.js';

const SHORT = {
  Button: 'btn', Edit: 'edit', Hyperlink: 'link', CheckBox: 'check', RadioButton: 'radio', ComboBox: 'combo', MenuItem: 'menu', ListItem: 'item',
  TabItem: 'tab', TreeItem: 'node', Text: 'text', Image: 'img', Document: 'doc', DataItem: 'row', Slider: 'slider', SplitButton: 'btn', HeaderItem: 'header',
  Group: 'group', Pane: 'pane', List: 'list', Custom: 'item', Spinner: 'spin', Window: 'window', ToolBar: 'toolbar', Tree: 'tree', Table: 'table', DataGrid: 'table', Menu: 'menu',
};
const PASSIVE = new Set(['Group', 'Pane', 'Custom', 'Window', 'ToolBar', 'List', 'Tree', 'Table', 'DataGrid', 'Menu', 'MenuBar', 'StatusBar', 'Tab', 'Header']);
const STATE = { On: 'marcado', Off: 'sin marcar', Expanded: 'abierto', Collapsed: 'cerrado', Selected: 'seleccionado' };

export function toRow(r) {
  const [id, type, name, value, x, y, w, h, flags, state] = r;
  return { id, type, name: name || '', value: value || '', x, y, w, h, flags, state, password: !!(flags & FLAG.password) };
}

const clean = (s, n) => {
  const t = s.replace(/[\u0000-\u001f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ue000-\uf8ff]+/g, ' ').replace(/\s+/g, ' ').trim();
  return t.length > n ? `${t.slice(0, n)}…` : t;
};

/** Lo que cambia entre dos listas largas de la misma ventana, o null si compensa mandarla entera. */
export function diffTree(before, after) {
  const key = (l) => /^\[(\d+)\]/.exec(l)?.[1];
  const a = before.split('\n');
  const b = after.split('\n');
  if (b.length < 30) return null;
  const old = new Set(a);
  const now = new Set(b.map(key));
  const fresh = b.filter((l) => !old.has(l));
  const gone = a.map(key).filter((k) => k && !now.has(k));
  if (fresh.length + gone.length > b.length * 0.4) return null;
  if (gone.length) fresh.push(`ya no están: ${gone.map((k) => `[${k}]`).join(' ')}`);
  return fresh.join('\n') || '(ningún elemento ha cambiado)';
}

/** @param {(x:number,y:number)=>{x:number,y:number}} toView */
export function renderTree(rows, toView, max = 260) {
  const out = [];
  let lastText = '';
  let actionable = 0;
  for (const r of rows) {
    if (out.length >= max) { out.push(`… y ${rows.length - max} elementos más (desplázate o pide captura)`); break; }
    const can = r.flags & (FLAG.invoke | FLAG.value | FLAG.toggle | FLAG.expand | FLAG.select);
    const name = clean(r.name, 100);
    if (PASSIVE.has(r.type) && !(r.flags & (FLAG.invoke | FLAG.toggle)) && !(r.flags & FLAG.scroll && name)) continue;
    if (r.type === 'Text' && (!name || name === lastText)) continue;
    if (r.type === 'Image' && !name) continue;
    if (can) actionable++;
    lastText = name;
    const c = toView(r.x + r.w / 2, r.y + r.h / 2);
    let s = `[${r.id}] ${SHORT[r.type] || r.type.toLowerCase()} "${name}"`;
    if (r.password) s += ' (contraseña)';
    else if (r.value && r.value !== r.name) s += ` ="${clean(r.value, 160)}"`;
    if (STATE[r.state]) s += ` ${STATE[r.state]}`;
    if (!(r.flags & FLAG.enabled)) s += ' desactivado';
    if (r.flags & FLAG.focus) s += ' *foco';
    s += ` @${c.x},${c.y}`;
    out.push(s);
  }
  return { text: out.join('\n'), actionable };
}
