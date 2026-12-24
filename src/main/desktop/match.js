// Encontrar un elemento por el nombre que se ve, para poder encadenar pasos sobre ventanas que aún no se han abierto.
import { FLAG } from './uia.js';
import { norm } from '../agent/apps.js';

const ACTS = FLAG.invoke | FLAG.value | FLAG.toggle | FLAG.expand | FLAG.select;
const FIELDS = new Set(['Edit', 'Document', 'ComboBox', 'Spinner']);
const tidy = (s) => norm(s).replace(/[\s:…*]+$|\.{3}$/g, '').replace(/&/g, '').replace(/\s+/g, ' ').trim();
const inside = (a, b) => a.x >= b.x - 1 && a.y >= b.y - 1 && a.x + a.w <= b.x + b.w + 1 && a.y + a.h <= b.y + b.h + 1;

/**
 * @param {object[]} rows elementos leídos
 * @param {string} query nombre visible; «Guardar|Save» admite cualquiera de los dos
 * @param {boolean} typing se busca un sitio donde escribir
 * @returns {{row?:object, many?:object[]}} nada si no está; many si hay varios y no se puede saber cuál
 */
export function matchName(rows, query, typing = false) {
  const names = String(query || '').split('|').map(tidy).filter(Boolean);
  const able = rows.filter((r) => r.name && (!typing || (FIELDS.has(r.type) && !(r.flags & FLAG.readOnly))));
  const list = able.map((r) => ({ r, n: tidy(r.name) }));
  for (const test of [(n, q) => n === q, (n, q) => n.startsWith(`${q} `) || n.startsWith(`${q}\t`), (n, q) => q.length > 3 && ` ${n} `.includes(` ${q} `)]) {
    for (const q of names) {
      let hits = list.filter((x) => x.n.length < 160 && test(x.n, q)).map((x) => x.r);
      if (!hits.length) continue;
      const active = hits.filter((r) => r.flags & ACTS);
      if (active.length) hits = active;
      const on = hits.filter((r) => r.flags & FLAG.enabled);
      if (on.length) hits = on;
      // Un botón y el texto que lleva dentro son lo mismo: vale el de dentro.
      const small = hits.reduce((a, b) => (b.w * b.h < a.w * a.h ? b : a));
      if (hits.every((r) => r === small || inside(small, r))) return { row: small };
      return { many: hits };
    }
  }
  return {};
}
