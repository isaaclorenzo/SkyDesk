import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { LOOKS, getLook } from '../src/looks.js';
import { PALETTES, SIZES } from '../src/gramatica.js';
import { catalog, fitDuration } from '../src/models.js';
import { normalize } from '../src/scene.js';
import { lint } from '../src/lint.js';
import { adapt, compare, pickRes } from '../src/adapt.js';
import { compile } from '../src/episode.js';
import { fromSchema } from '../src/importar.js';
import { fill } from '../src/backends/plantilla.js';
import { faro } from './ayuda.js';

const M = catalog(), P = faro(), scene = (i = 0, change = () => {}) => { const p = faro(); change(p.scenes[i], p); return normalize(p.scenes[i], p); };
const codes = (s) => lint(s).map((i) => i.code);

test('hay 92 estilos distintos con colores válidos y ninguno nombra a un estudio', () => {
  assert.equal(LOOKS.length, 92); assert.equal(new Set(LOOKS.map((l) => l.id)).size, 92); assert.equal(Object.keys(PALETTES).length, 20);
  for (const l of LOOKS) { assert.ok(l.colors.length >= 3 && l.colors.every((c) => /^#[0-9a-f]{6}$/i.test(c)), l.id); assert.doesNotMatch(l.look, /ghibli|shinkai|mappa|ufotable|disney|pixar|in the style of/i); }
  assert.equal(getLook('higgsfield/retro90').id, 'retro90'); assert.equal(getLook('my own ink').custom, true);
});
test('los perfiles coinciden con los límites reales del catálogo', () => {
  for (const real of JSON.parse(fs.readFileSync(new URL('./catalogo.json', import.meta.url)))) {
    const m = M[real.id]; assert.ok(m, real.id);
    if (real.id === 'flux_3_video') continue; // limitado a propósito por debajo de lo que anuncia
    const [lo, hi] = [m.dur.min ?? Math.min(...m.dur.values), m.dur.max ?? Math.max(...m.dur.values)];
    if (real.dur?.length) { assert.ok(lo > 0 && lo >= Math.min(...real.dur), `${real.id}: mínimo`); assert.ok(hi <= Math.max(...real.dur), `${real.id}: máximo`); }
    for (const a of m.aspects) if (real.aspects?.length) assert.ok(real.aspects.includes(a), `${real.id}: ${a}`);
    if (m.res.length && m.resParam !== null) { const l = real.res?.[m.resParam || 'resolution']; assert.ok(l && m.res.every((r) => l.includes(r)), `${real.id}: calidades`); }
  }
});
test('la misma escena se compila para todos los modelos dentro de sus límites', () => {
  for (const s of [scene(0), scene(1)]) for (const m of Object.values(M)) {
    const a = adapt(s, m, { resolution: '1080p' }); let ms = 0;
    assert.ok(!a.notes.some((n) => n.level === 'error'), `${m.id}: ${JSON.stringify(a.notes)}`);
    for (const t of a.takes) {
      assert.equal(fitDuration(m, t.request), t.request, `${m.id}: ${t.request} s no es una duración suya`);
      assert.ok(!m.maxShots || t.shots.length <= m.maxShots, m.id); if (m.cuts === 'none') assert.equal(t.shots.length, 1, m.id);
      if (m.limit?.chars) assert.ok(t.chars <= m.limit.chars, `${m.id}: ${t.chars} caracteres`);
      if (m.limit?.shot) for (const x of t.multi || []) assert.ok(x.prompt.length <= m.limit.shot, `${m.id}: plano de ${x.prompt.length}`);
      if (t.multi) assert.equal(t.multi.reduce((n, x) => n + Number(x.duration), 0), t.request, m.id);
      assert.ok(t.medias.filter((x) => x.role === 'image_references').length <= m.refs, m.id);
      const text = [t.prompt, ...(t.multi || []).map((x) => x.prompt)].join(' ');
      for (const x of t.shots) assert.ok(text.includes(x.action.split(' ').slice(0, 4).join(' ').replace(/^./, '')) || text.toLowerCase().includes(x.action.toLowerCase().split(' ').slice(0, 3).join(' ')), `${m.id}: falta «${x.action}»`);
      assert.doesNotMatch(text, /undefined|NaN|\[object|null/, m.id);
      ms += t.windows.reduce((n, [x, y]) => n + y - x, 0);
    }
    assert.deepEqual([...new Set(a.takes.flatMap((t) => t.shots.map((x) => x.of)))], s.shots.map((x) => x.n), `${m.id}: cada plano de la escena sale una vez y en orden`);
    assert.equal(Math.round(ms), s.ms, `${m.id}: los tramos útiles suman la escena`);
  }
});
test('el orden del prompt de director es el del estudio original y no usa vetos de más', () => {
  const p = adapt(scene(), M.kling_4_5_preview).takes[0].prompt, order = ['SOUND', 'REFERENCE SHEET', 'CHARACTERS', 'EDITING', 'LOOK', 'SHOTS'].map((k) => p.indexOf(k));
  assert.ok(order.every((x, i) => x >= 0 && (!i || x > order[i - 1])), JSON.stringify(order)); assert.ok(p.length <= 5050);
});
test('la calidad nunca sube sola a la más cara', () => {
  assert.equal(pickRes(['basic', 'high', 'ultra'], '1080p'), 'high'); assert.equal(pickRes(['720p', '1080p', '4k'], '480p'), '720p'); assert.equal(pickRes(['std', 'pro', '4k'], '480p'), 'std'); assert.equal(pickRes(['std', 'pro', '4k'], '4k'), '4k'); assert.equal(pickRes([], '1080p'), undefined);
});
test('la comparación cubre todos los modelos y ordena de mejor a peor', () => {
  const l = compare(scene(), Object.values(M)); assert.equal(l.length, Object.keys(M).length); const f = l.filter((x) => !x.error).map((x) => x.fit); assert.deepEqual(f, [...f].sort((a, b) => b - a));
});

const bad = {
  hueco: (s) => { s.shots[1].from = 3; }, final: (s) => { s.duration = 20; }, encuadre: (s) => { s.shots[0].size = 'BONITO'; }, repite: (s) => { s.shots[1].size = 'EXTREME CLOSE-UP'; }, clave_lejos: (s) => { s.shots[2].size = 'WIDE'; },
  artista: (s) => { s.shots[0].action += ' in the style of a famous film'; }, azotea: (s) => { s.shots[0].action = 'rain hits the rooftop hard and a cable snaps across the wet tiles'; }, quien: (s) => { s.shots[1].lines[0].who = 'NADIE'; }, no_cabe: (s) => { s.shots[1].lines[0].text = 'とても長い台詞をここに入れてしまうと時間が足りなくなるのでこれは入りません本当に'; },
  luz: (s) => { delete s.light; }, lento: (s) => { s.pace = 'action'; s.shots[0].action = 'the gear slowly drifts and gently stops as the light on it dies'; }, sin_clave: (s) => { s.shots.forEach((x) => delete x.key); }, fija: (s) => { s.shots.forEach((x) => { x.move = 'LOCKED'; }); }, negro: (s) => { s.shots[3].action += ' and cut to black'; }, corto: (s) => { s.shots[0].to = 1; s.shots[1].from = 1; }, sin_planos: (s) => { s.shots = []; },
};
for (const [code, change] of Object.entries(bad)) test(`el revisor detecta «${code}»`, () => { assert.ok(!codes(scene()).includes(code)); assert.ok(codes(scene(0, change)).includes(code), codes(scene(0, change)).join()); });

test('continuidad: lo que cambia espera, lo que no depende sale en la primera tanda', () => {
  const shot = [{ from: 0, to: 3, size: 'CLOSE', move: 'PUSH-IN', action: 'IKU grips the cracked staff with both hands until the wood splits', key: true }], base = { duration: 3, cast: ['iku'], light: 'grey noon', shots: shot };
  const p = { settings: { model: 'kling_4_5_preview', designs: false }, cast: { iku: { name: 'IKU', look: 'adult monk, shaved head, rust robe' } }, scenes: [{ id: 'duelo', ...base, entry: { baston: 'entero' }, exit: { baston: 'roto' } }, { id: 'respuesta', ...base, entry: { baston: 'roto' }, after: ['duelo'] }, { id: 'recuerdo', ...base, entry: { baston: 'entero' }, entry_sources: { baston: 'plano_pactado' } }] };
  const c = compile(p, M); assert.deepEqual(c.waves, [['duelo', 'recuerdo'], ['respuesta']]);
  assert.deepEqual(compile(p, M, { takes: { duelo: { status: 'hecha' } }, scenes: { duelo: { observed_exit: { baston: 'roto' } } }, images: {} }).waves.flat().sort(), ['duelo', 'recuerdo', 'respuesta']);
  assert.ok(compile(p, M, { takes: { duelo: { status: 'hecha' } }, scenes: { duelo: { observed_exit: { baston: 'entero' } } }, images: {} }).issues.some((i) => i.level === 'error'), 'un final distinto del previsto se señala');
});
test('cada esquema real de fal da un perfil y una petición con sus propios campos', () => {
  const all = JSON.parse(fs.readFileSync(new URL('./esquemas/fal.json', import.meta.url))); assert.ok(Object.keys(all).length >= 7);
  for (const [id, { input, schemas }] of Object.entries(all)) {
    const { profile } = fromSchema({ id, provider: 'fal', input, schemas }), body = profile.via.input;
    for (const k of Object.keys(body)) assert.ok(input.properties[k], `${id}: «${k}» no existe en su esquema`);
    for (const k of input.required || []) assert.ok(k in body, `${id}: falta «${k}»`);
    assert.ok(profile.dur.max || profile.dur.values?.length, id);
  }
});
test('las plantillas respetan los tipos y quitan lo que falta', () => {
  assert.deepEqual(fill({ a: '{n}', b: '{n|texto}', c: '{no}', d: ['{n}', '{no}'], e: 'x {n} y' }, { n: 5 }), { a: 5, b: '5', d: [5], e: 'x 5 y' });
});
test('todo encuadre de la gramática tiene su escala', () => { for (const [k, v] of Object.entries(SIZES)) assert.equal(typeof v.rank, 'number', k); assert.ok(P.scenes.length); });
