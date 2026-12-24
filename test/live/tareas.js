// Mide un modelo real con el motor de SkyDesk y un PC de mentira: si acierta, cuánto tarda en empezar y cuánto en acabar.
// Uso: GEMINI_API_KEY=… node test/live/tareas.js gemini [modelo…]
import { matchName } from '../../src/main/desktop/match.js';
import { Session } from '../../src/main/agent/session.js';
import { PROVIDERS } from '../../src/main/providers/index.js';

const [, , id = 'gemini', ...models] = process.argv;
const key = process.env.GEMINI_API_KEY || '';
const LOG = !!process.env.SKYDESK_LOG;

/** Tres ventanas con campos y botones que reaccionan. Los números cambian al cambiar de vista, como en Windows. */
function fakePc() {
  const pc = { win: 'Escritorio', form: { Nombre: '', Apellido: '', Correo: 'antiguo@ejemplo.com' }, news: false, saved: 0, view: 'inicio', dark: false, note: '', focus: null, acts: 0 };
  let base = 0;
  let seen = '';
  const items = () => {
    if (pc.win === 'Ficha de cliente') return [...Object.entries(pc.form).map(([n, v]) => ['edit', n, v]), ['check', 'Recibir novedades', pc.news ? 'marcado' : 'sin marcar'], ['btn', 'Guardar']];
    if (pc.win === 'Configuración') return pc.view === 'inicio' ? [['item', 'Sistema'], ['item', 'Red'], ['item', 'Personalización'], ['item', 'Cuentas']] : [['btn', 'Atrás'], ['item', 'Fondo'], ['combo', 'Modo oscuro', pc.dark ? 'Activado' : 'Desactivado'], ['item', 'Temas']];
    if (pc.win === 'Bloc de notas') return [['edit', 'Editor de texto', pc.note], ['menu', 'Archivo']];
    return [['item', 'Papelera'], ['btn', 'Inicio']];
  };
  const text = () => {
    const k = pc.win + pc.view;
    if (k !== seen) { base += 10; seen = k; }
    return `<pantalla>\nventana activa: "${pc.win}" (${pc.win === 'Escritorio' ? 'explorer' : 'app'}.exe)\n${items().map(([t, n, v], i) => `[${base + i}] ${t} "${n}"${v ? ` ="${v}"` : ''} @${200 + i * 60},${100 + i * 50}`).join('\n')}\n</pantalla>`;
  };
  const run = async (a) => {
    await new Promise((r) => setTimeout(r, 60));
    const named = a.id == null && a.x == null && ['click', 'type', 'set_text'].includes(a.do) && a.target;
    const typing = a.do !== 'click';
    const hit = named && matchName(items().map(([t, name], i) => ({ i, name, type: t === 'edit' ? 'Edit' : t === 'combo' ? 'ComboBox' : 'Button', flags: 5, x: 0, y: i * 50, w: 90, h: 40 })), named, typing).row;
    if (named && !hit) throw new Error(`No veo nada que se llame «${named}»`);
    if (named) pc.named = (pc.named || 0) + 1;
    const it = named ? items()[hit.i] : a.id != null ? items()[a.id - base] : a.x != null ? items().find((_, i) => Math.abs(200 + i * 60 - a.x) < 25 && Math.abs(100 + i * 50 - a.y) < 25) : null;
    if (a.id != null && !it) throw new Error('Ese elemento ya no está en pantalla');
    const write = (n, t, all) => { if (pc.win === 'Bloc de notas') pc.note = all ? t : pc.note + t; else if (n in pc.form) pc.form[n] = all ? t : pc.form[n] + t; };
    if (a.do === 'open_app') { pc.win = /bloc|note/i.test(a.target) ? 'Bloc de notas' : /config|setting|ajustes/i.test(a.target) ? 'Configuración' : pc.win; pc.focus = null; } else if (a.do === 'click') {
      if (it[1] === 'Personalización') pc.view = 'personal';
      else if (it[1] === 'Atrás') pc.view = 'inicio';
      else if (it[1] === 'Modo oscuro') pc.dark = !pc.dark;
      else if (it[1] === 'Recibir novedades') pc.news = !pc.news;
      else if (it[1] === 'Guardar') pc.saved++;
      pc.focus = it[1];
    } else if (a.do === 'set_text') write(it[1], a.text, true);
    else if (a.do === 'type') write(it?.[1] || pc.focus, a.text, false);
    else if (a.do === 'key' && /ctrl\+a/i.test(a.keys) && pc.focus in pc.form) pc.form[pc.focus] = '';
  };
  return {
    pc,
    observe: async () => ({ text: text() }),
    apps: async () => (process.env.SIN_APPS ? [] : ['Bloc de notas', 'Configuración'].map((Name) => ({ Name, AppID: Name }))),
    takeContext: () => '',
    watch() {},
    rows: new Map(),
    async act(args, signal, feed) {
      const list = feed ? null : args.actions;
      const log = [];
      let ok = true;
      for (let i = 0; ; i++) {
        const a = feed ? await feed.next() : list[i];
        if (!a) break;
        if (!pc.acts++) pc.first = performance.now();
        try { await run(a); log.push(`${i + 1}. ${a.do}: ok`); } catch (e) { ok = false; log.push(`${i + 1}. ${a.do}: ERROR ${e.message}`); break; }
      }
      const { final } = feed?.args || args;
      if (ok && final?.trim()) return { text: log.join('\n'), done: true };
      return { text: `${log.join('\n')}\n${text()}` };
    },
  };
}
const TASKS = [
  ['Abre el bloc de notas y escribe hola mundo', (p) => /hola mundo/i.test(p.note)],
  ['Rellena la ficha: Ana de nombre, Ruiz de apellido y ana@ejemplo.com de correo. Marca que quiere novedades y guarda', (p) => p.form.Nombre === 'Ana' && p.form.Apellido === 'Ruiz' && p.form.Correo === 'ana@ejemplo.com' && p.news && p.saved === 1, { win: 'Ficha de cliente' }],
  ['Cámbiale el apellido a Gómez y guarda otra vez', (p) => p.form.Apellido === 'Gómez' && p.form.Nombre === 'Ana' && p.saved === 2],
  ['¿Qué correo tiene puesto este cliente?', (p, said) => /ana(@| arroba )ejemplo( punto |\.)com/i.test(said) && p.saved === 2],
  ['Activa el modo oscuro', (p) => p.dark, { win: 'Configuración', view: 'inicio' }],
  ['Abre la configuración, entra en Personalización y quita el modo oscuro', (p) => !p.dark, { win: 'Escritorio', view: 'inicio' }],
  ['Abre el bloc de notas y escribe la lista de la compra: pan, leche y huevos', (p) => /pan[\s\S]*leche[\s\S]*huevos/i.test(p.note), { win: 'Escritorio', note: '' }],
  ['¿Cuántas opciones ves en esta ventana? Dímelo en una frase', (_p, said) => said.length > 3],
];
let bad = 0;
await Promise.all((models.length ? models : ['gemini-3.8-live', 'gemini-3.1-flash-lite']).map(async (model) => {
  const d = fakePc();
  const lines = [];
  let said = '';
  let word;
  const s = new Session({
    desktop: d,
    settings: () => ({ provider: id, tempo: 'fast', providers: { [id]: { model } }, custom: '', memory: [] }),
    createProvider: (p, o) => PROVIDERS[p].create({ ...o, key }),
    emit: (e) => { if (e.type === 'text') { word ||= performance.now(); said += e.delta; } if (e.type === 'error' || e.type === 'notice') lines.push(`      ${e.type}: ${e.message || e.text}`); if (LOG && e.type !== 'text') console.log(model, JSON.stringify(e).slice(0, 200)); },
    annotate: () => '',
    confirm: async () => true,
  });
  await s.warm();
  for (const [ask, check, set] of TASKS) {
    Object.assign(d.pc, set, { acts: 0, first: 0, named: 0 });
    said = '';
    word = 0;
    const t = performance.now();
    await s.submit(ask);
    const ms = performance.now() - t;
    const ok = check(d.pc, said);
    if (!ok) bad++;
    const ini = d.pc.first || word;
    lines.push(`  ${ok ? 'ok   ' : 'FALLO'} empieza ${String(Math.round(ini - t)).padStart(5)} ms, acaba ${String(Math.round(ms)).padStart(5)} ms, ${s.calls} llamadas${d.pc.named ? `, ${d.pc.named} por nombre` : ''} · ${ask.slice(0, 50)} → «${said.trim().slice(0, 110)}»${ok ? '' : ` ${JSON.stringify(d.pc)}`}`);
  }
  await s.reset();
  console.log(`${model}\n${lines.join('\n')}`);
}));
process.exit(bad ? 1 : 0);
