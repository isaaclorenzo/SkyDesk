#!/usr/bin/env node
// La misma casa, desde la consola.
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { Project, home } from './project.js';
import { catalog } from './models.js';
import { LOOKS } from './looks.js';
import { PALETTES, drawCard } from './gramatica.js';
import { normalize, slug } from './scene.js';
import { compare } from './adapt.js';
import { direct } from './director.js';
import { learn, slugOf } from './importar.js';
import { serve } from './server.js';

const HELP = `anime — dirige una vez, rueda con cualquier modelo

  estudio                              abre el estudio en el navegador
  nuevo <carpeta> [--desde f.json]     crea un proyecto (--ejemplo: «La última lámpara»)
  dirigir "<idea o cambio>"            escribe o corrige el guion técnico (--segundos 30, --guion f.txt)
  revisar                              fallos de dirección, continuidad y encaje con el modelo
  plan                                 tomas, esperas y segundos que se pagarían
  prompt <toma|imagen>                 el texto exacto que recibiría el modelo
  modelos                              qué modelos conoce y cómo encajan con una escena (--escena id)
  aprender fal:<modelo>                lee el esquema de cualquier modelo de fal o replicate y lo añade
  imagen <nombre> <archivo|https|id:…> da por buena una imagen de diseño, hoja o fotograma clave
  dibujar [nombres]                    pide las imágenes que faltan
  rodar [tomas]                        pide las tomas listas
  recoger [--esperar]                  baja lo que ya esté hecho
  recibir <toma> <archivo|https>       entrega a mano un vídeo hecho en cualquier otra parte
  limpiar <toma> --corte 0.5           quita la hoja en un segundo exacto
  aprobar | repetir <toma>
  visto <escena> hecho=valor …         apunta cómo termina de verdad una escena
  voz <escena> <n> <audio>             voz doblada para la línea n
  montar [--parcial] [--quemar]        une, mezcla, iguala el volumen y subtitula (--musica f, --original)
  estilos | paletas | carta

  --proyecto <carpeta>   si no estás dentro de ella     --modelo <id>   prueba otro modelo sin cambiar nada
  --ensayo               tomas simuladas, gratis        --si            acepta el gasto que muestra «rodar»`;

const { values: o, positionals: a } = parseArgs({ allowPositionals: true, options: { proyecto: { type: 'string' }, modelo: { type: 'string' }, ensayo: { type: 'boolean' }, si: { type: 'boolean' }, desde: { type: 'string' }, ejemplo: { type: 'boolean' }, segundos: { type: 'string' }, guion: { type: 'string' }, escena: { type: 'string' }, como: { type: 'string' }, esperar: { type: 'boolean' }, corte: { type: 'string' }, parcial: { type: 'boolean' }, quemar: { type: 'boolean' }, original: { type: 'boolean' }, musica: { type: 'string' }, episodio: { type: 'string' }, puerto: { type: 'string' }, carpeta: { type: 'string' }, json: { type: 'boolean' }, ayuda: { type: 'boolean', short: 'h' } } });
const say = (...x) => console.log(...x), out = (v, f) => (o.json ? say(JSON.stringify(v, null, 2)) : f(v));
const dir = () => { const d = o.proyecto || process.cwd(); return fs.existsSync(path.join(d, 'proyecto.json')) || !o.proyecto || path.isAbsolute(d) ? d : fs.existsSync(path.join(home(), d, 'proyecto.json')) ? path.join(home(), d) : d; };
const project = () => new Project(dir(), { rehearsal: !!o.ensayo });
const need = (v, what) => { if (v == null || v === '') throw new Error(`Falta ${what}`); return v; };
const issues = (l) => l.forEach((i) => say(`  ${i.level === 'error' ? '✗' : '·'} ${i.scene ? `${i.scene}: ` : ''}${i.msg}`));
const relay = (r) => { if (!r) return; say(`Peticiones para el conector de Higgsfield (${r.tool}): ${r.file}`); if (r.missing.length) say(`  Antes hay que subir o generar allí: ${r.missing.join(', ')}  →  anime imagen <nombre> id:<identificador>`); };

const cmd = {
  async estudio() {
    const s = await serve({ port: +(o.puerto || 4173) });
    say(`Estudio abierto en http://127.0.0.1:${s.address().port}  ·  proyectos en ${home()}\nCtrl+C para cerrar`);
    await new Promise(() => {});
  },
  nuevo(d) {
    const at = path.resolve(path.dirname(need(d, 'la carpeta')) === '.' && !o.proyecto ? path.join(home(), slug(d)) : d);
    const p = Project.create(at, o.desde ? JSON.parse(fs.readFileSync(o.desde, 'utf8')) : o.ejemplo ? JSON.parse(fs.readFileSync(new URL('../ejemplos/faro.json', import.meta.url), 'utf8')) : { title: path.basename(d) });
    say(`Proyecto creado en ${p.dir}`);
  },
  async dirigir(...t) {
    const p = project(), text = [t.join(' '), o.guion && `SCRIPT:\n${fs.readFileSync(o.guion, 'utf8')}`].filter(Boolean).join('\n\n');
    const r = await direct({ request: need(text, 'la idea'), project: p.data, models: p.models, seconds: o.segundos ? +o.segundos : undefined, onStep: (s) => say(s.round === 1 ? 'Dirigiendo…' : `Corrigiendo ${s.issues} detalles (vuelta ${s.round})…`) });
    p.save(r.project);
    say(`${r.project.title}: ${r.project.scenes.length} escenas\n${r.note}`); issues(r.issues);
  },
  revisar() { const c = project().compile({ model: o.modelo }); out(c.issues, (l) => { issues(l); say(l.length ? `${l.filter((i) => i.level === 'error').length} errores y ${l.filter((i) => i.level !== 'error').length} avisos` : 'Todo en orden'); }); if (!c.ok) process.exitCode = 1; },
  plan() {
    const c = project().compile({ model: o.modelo });
    out(c, () => {
      c.films.forEach((f) => say(`${f.title || f.id}: ${f.planned_ms / 1000} s en ${f.scenes.length} escenas`));
      c.waves.forEach((w, i) => { say(`\nTanda ${i + 1}`); w.forEach((id) => { const t = c.takes.find((x) => x.id === id); say(`  ${id.padEnd(16)} ${t.model.padEnd(24)} ${String(t.request).padStart(2)} s · ${t.shots.length} plano${t.shots.length > 1 ? 's' : ''} · abre con ${{ sheet: 'hoja', refs: 'referencias', start: 'fotograma', continue: 'el final de la anterior', text: 'solo texto' }[t.opening]} · ${t.status}`); }); });
      const p = c.pictures.filter((x) => !x.done); if (p.length) say(`\nImágenes por dibujar: ${p.map((x) => x.id).join(', ')}`);
      say(`\nSe pedirían ${c.billable} s de vídeo`); c.waiting.forEach((w) => say(`  ${w.id} espera: ${w.why.join(' · ')}`));
    });
  },
  prompt(id) { const c = project().compile({ model: o.modelo }), t = c.takes.find((x) => x.id === need(id, 'la toma')) || c.pictures.find((x) => x.id === id); if (!t) throw new Error(`No existe «${id}». Hay: ${[...c.takes, ...c.pictures].map((x) => x.id).join(', ')}`); out(t, () => { say(t.prompt); if (t.multi) t.multi.forEach((m, i) => say(`\n[plano ${i + 1} · ${m.duration} s] ${m.prompt}`)); if (t.negative) say(`\nNegativo: ${t.negative}`); if (t.params) say(`\n${JSON.stringify(t.params, (k, v) => (k === 'multi_prompt' ? undefined : v))}`); }); },
  modelos() {
    if (!o.escena) { const m = Object.values(fs.existsSync(path.join(dir(), 'proyecto.json')) ? project().models : catalog()); return out(m, () => m.forEach((x) => say(`${x.id.padEnd(28)} ${(x.dur.values ? x.dur.values.join('/') : `${x.dur.min}-${x.dur.max}`).padEnd(9)}s ${x.refs ? `${x.refs} refs` : 'sin refs'} ${x.audio ? '♪' : ' '} ${x.check === 'guía' ? '' : '(sintaxis supuesta) '}${x.best || ''}`))); }
    const p = project(), d = p.data, raw = (d.episodes || [{ scenes: d.scenes }]).flatMap((e) => e.scenes).find((s) => s.id === o.escena);
    if (!raw) throw new Error(`No existe la escena «${o.escena}»`);
    return out(compare(normalize(raw, d), Object.values(p.models)), (l) => l.forEach((x) => say(x.error ? `  –  ${x.id}: ${x.error}` : `${String(x.fit).padStart(3)}  ${x.id.padEnd(28)} ${x.takes} toma${x.takes > 1 ? 's' : ' '} ${String(x.billable).padStart(3)} s  ${x.notes.map((n) => n.code).join(', ')}`)));
  },
  async aprender(ref) { const p = project(), { profile, notes } = await learn(need(ref, 'el modelo, por ejemplo fal:bytedance/seedance-2.0/reference-to-video')), id = o.como ? slug(o.como) : slugOf(ref); p.addModel(id, profile); say(`Añadido como «${id}» en modelos.json`); notes.forEach((n) => say(`  · ${n}`)); },
  imagen(name, v) { need(v, 'el archivo, la dirección https o id:…'); project().setImage(need(name, 'el nombre'), v.startsWith('id:') ? { id: v.slice(3) } : /^https:/.test(v) ? { url: v } : { file: path.resolve(v) }); say(`«${name}» lista`); },
  async dibujar(...n) { const r = await project().sendPictures(n, { yes: o.si, folder: o.carpeta }); if (r.confirm) return say(`Se pedirían ${r.pictures.length} imágenes a ${r.backend}: ${r.pictures.join(', ')}. Tiene coste; repite con --si para aceptarlo`); relay(r.relay); if (r.sent.length) say(`Pedidas: ${r.sent.join(', ')}`); r.blocked.forEach((b) => say(`  ${b.id}: ${b.why.join(' · ')}`)); },
  async rodar(...ids) { const r = await project().sendTakes(ids, { yes: o.si, folder: o.carpeta }); if (r.confirm) { r.takes.forEach((t) => say(`  ${t.id.padEnd(16)} ${t.model} · ${t.seconds} s · ${t.backend}`)); return say(`Se pagarían ${r.seconds} s de vídeo. Repite con --si para aceptarlo`); } relay(r.relay); if (r.sent.length) say(`Enviadas: ${r.sent.join(', ')}`); r.blocked.forEach((b) => say(`  ${b.id}: ${b.why.join(' · ')}`)); if (!r.sent.length && !r.relay && !r.blocked.length) say('No hay ninguna toma lista. Mira «anime plan»'); },
  async recoger() { const p = project(); for (;;) { const r = await p.poll(); r.news.forEach((n) => say(`${n.id}: ${n.status}${n.error ? ` — ${n.error}` : ''}${n.warn?.length ? ` · ${n.warn.join(' · ')}` : ''}`)); if (!r.open || !o.esperar) return say(r.open ? `Quedan ${r.open} en marcha` : 'No queda nada en marcha'); await new Promise((k) => setTimeout(k, 8000)); } },
  async recibir(id, src) { const r = await project().receive(need(id, 'la toma'), need(src, 'el archivo o la dirección'), { at: o.corte ? +o.corte : undefined }); say(`${id}: ${r.status} · ${r.file}\n  Contactos: ${r.contact}`); r.warn.forEach((w) => say(`  · ${w}`)); },
  async limpiar(id) { const r = await project().clean(need(id, 'la toma'), { at: o.corte ? +o.corte : undefined }); say(`${id}: ${r.status}, corte en ${r.cut} s`); r.warn.forEach((w) => say(`  · ${w}`)); },
  aprobar(id) { project().approve(need(id, 'la toma')); say(`«${id}» aprobada`); },
  repetir(id) { project().redo(need(id, 'la toma')); say(`«${id}» vuelve a estar pendiente; la versión anterior se conserva`); },
  visto(id, ...f) { issues(project().observe(need(id, 'la escena'), Object.fromEntries(f.map((x) => { const i = x.indexOf('='); if (i < 1) throw new Error(`«${x}» debe ser hecho=valor`); return [x.slice(0, i), x.slice(i + 1)]; })))); say('Apuntado'); },
  async voz(id, n, f) { await project().voice(`${need(id, 'la escena')}_${need(n, 'el número de línea')}`, need(f, 'el audio')); say('Voz guardada'); },
  async montar() { const r = await project().edit({ partial: o.parcial, burn: o.quemar, original: o.original, episode: o.episodio, music: o.musica ? { file: path.resolve(o.musica) } : null }); say(`${r.file}\n${(r.duration_ms / 1000).toFixed(2)} s · ${r.loudness ?? '—'} LUFS · contactos: ${r.contact}`); r.warn.forEach((w) => say(`  · ${w}`)); },
  estilos() { LOOKS.forEach((l) => say(`${l.id.padEnd(28)} ${l.name}`)); },
  paletas() { Object.entries(PALETTES).forEach(([k, v]) => say(`${k.padEnd(12)} ${v.name.padEnd(22)} ${v.colors.join(' ')}`)); },
  carta() { say(Object.values(drawCard()).join('\n')); },
};

try {
  for (const f of [path.join(process.cwd(), '.env'), path.join(dir(), '.env')]) if (fs.existsSync(f)) process.loadEnvFile(f);
  const [name, ...rest] = a;
  if (!name || o.ayuda) say(HELP); else if (!Object.hasOwn(cmd, name)) throw new Error(`No conozco «${name}». Escribe «anime --ayuda»`); else await cmd[name](...rest);
} catch (e) { console.error(`✗ ${e.message}`); process.exitCode = 1; }
