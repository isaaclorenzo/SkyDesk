// Buscar una app por su nombre, tal como la llama la gente.
export const norm = (s) => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();

const ALIAS = { __proto__: null, notepad: 'bloc de notas', calculator: 'calculadora', settings: 'configuracion', ajustes: 'configuracion', 'file explorer': 'explorador de archivos', explorer: 'explorador de archivos', chrome: 'google chrome', edge: 'microsoft edge', word: 'word', 'vs code': 'visual studio code', vscode: 'visual studio code',
  photos: 'fotos', camera: 'camara', clock: 'reloj', calendar: 'calendario', mail: 'correo', 'task manager': 'administrador de tareas', 'snipping tool': 'recortes', 'control panel': 'panel de control',
  // Los modelos a veces dan el nombre del programa en vez del de la app.
  msedge: 'microsoft edge', winword: 'word', powerpnt: 'powerpoint', mspaint: 'paint', calc: 'calculadora', taskmgr: 'administrador de tareas', wt: 'terminal', code: 'visual studio code', snippingtool: 'recortes' };
/** «El navegador», sin decir cuál: el que el usuario tenga puesto por defecto. */
export const isBrowser = (s) => /^(el |mi |the )?(navegador|browser|web browser)( web| de internet)?$/.test(norm(s));
/** App del menú Inicio que mejor encaja con lo pedido. Con exact, solo si el nombre es el mismo o empieza igual. */
export function findApp(apps, query, exact = false) {
  const q = norm(query).replace(/\.exe$/, '');
  if (!q) return null;
  const short = q.replace(/^(microsoft|google|ms) /, ''); // en el menú Inicio, Word es «Word» a secas
  const alt = [q, ALIAS[q], Object.keys(ALIAS).find((k) => ALIAS[k] === q)].filter(Boolean);
  const list = apps.map((a) => ({ a, n: norm(a.Name) }));
  const bad = /(desinstal|uninstall|readme|help|ayuda|manual)/;
  for (const test of [(n, s) => n === s, (n, s) => n.startsWith(s), (n, s) => n.split(/\s+/).includes(s), (n, s) => n.includes(s)].slice(0, exact ? 2 : 4)) {
    for (const s of alt) {
      const hit = list.filter((x) => test(x.n, s) && (!bad.test(x.n) || bad.test(q))).sort((p, r) => p.n.length - r.n.length)[0];
      if (hit) return hit.a;
    }
    const same = list.find((x) => x.n === short);
    if (same) return same.a;
  }
  return null;
}
