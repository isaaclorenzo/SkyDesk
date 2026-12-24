// Buscar una app por su nombre, tal como la llama la gente.
export const norm = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();

const ALIAS = { notepad: 'bloc de notas', calculator: 'calculadora', settings: 'configuracion', ajustes: 'configuracion', 'file explorer': 'explorador de archivos', explorer: 'explorador de archivos', chrome: 'google chrome', edge: 'microsoft edge', word: 'word', 'vs code': 'visual studio code', vscode: 'visual studio code' };
/** App del menú Inicio que mejor encaja con lo pedido. Con exact, solo si el nombre es el mismo o empieza igual. */
export function findApp(apps, query, exact = false) {
  const q = norm(query);
  if (!q) return null;
  const alt = [q, ALIAS[q], Object.keys(ALIAS).find((k) => ALIAS[k] === q)].filter(Boolean);
  const list = apps.map((a) => ({ a, n: norm(a.Name) }));
  const bad = /(desinstal|uninstall|readme|help|ayuda|manual)/;
  for (const test of [(n, s) => n === s, (n, s) => n.startsWith(s), (n, s) => n.split(/\s+/).includes(s), (n, s) => n.includes(s)].slice(0, exact ? 2 : 4)) {
    for (const s of alt) {
      const hit = list.filter((x) => test(x.n, s) && (!bad.test(x.n) || bad.test(q))).sort((p, r) => p.n.length - r.n.length)[0];
      if (hit) return hit.a;
    }
  }
  return null;
}
