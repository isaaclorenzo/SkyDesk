import test from 'node:test';
import assert from 'node:assert/strict';
import { Session } from '../../src/main/agent/session.js';
import { diffTree } from '../../src/main/desktop/tree.js';

const make = (provider, act) => {
  const events = [];
  const desktop = { observe: async () => ({ text: '<pantalla></pantalla>' }), takeContext: () => '', watch() {}, act };
  const s = new Session({ desktop, emit: (e) => events.push(e), settings: () => ({ provider: 'x', providers: { x: {} }, custom: '', memory: [] }), createProvider: async () => provider });
  return { s, events, desktop };
};
const tick = () => new Promise((r) => setTimeout(r, 5));

test('mientras el modelo piensa, la corrección le llega en el acto', async () => {
  let end;
  const got = [];
  const { s } = make({ run: () => new Promise((ok) => { end = ok; }), steer: async (t) => { got.push(t); return true; } });
  const p = s.submit('uno');
  await tick();
  await s.submit('mejor dos');
  assert.match(got[0], /^<<usuario:[0-9a-f]{12}>> mejor dos$/);
  assert.equal(s.steer.length, 0);
  end();
  await p;
});
test('si el modelo no admite correcciones, se encolan y se atienden al terminar', async () => {
  const runs = [];
  let end;
  const { s } = make({ run: ({ text }) => { runs.push(text); return new Promise((ok) => { end = ok; }); } });
  const p = s.submit('uno');
  await tick();
  await s.submit('dos');
  end();
  await tick();
  assert.match(runs[1], />> dos/);
  end();
  await p;
});
test('mientras actúa, la corrección corta el lote y viaja con el resultado', async () => {
  let r;
  const m = make(
    { run: async (_t, h) => { r = await h.callTool('act', {}); }, steer: async () => { throw new Error('no debe llamarse'); } },
    async () => { while (!m.desktop.interrupted()) await tick(); return { text: 'cortado' }; },
  );
  const p = m.s.submit('uno');
  await tick();
  await m.s.submit('dos');
  await p;
  assert.match(r.text, /^cortado\n\n<<usuario:[0-9a-f]{12}>> dos$/);
});
test('con final, la despedida se dice en el acto y el modelo no vuelve a hablar', async () => {
  let finished = 0;
  let end;
  const m = make({
    finish: () => { finished++; end(); },
    run: async (_t, h) => {
      const r = await h.callTool('act', { final: ' Hecho. ' });
      assert.equal(r.final, 'Hecho.');
      h.onText('sobra');
      assert.match((await h.callTool('look', {})).text, /ya está terminada/);
      await new Promise((ok) => { end = ok; });
    },
  }, async () => ({ text: '1. click: ok', done: true }));
  await m.s.submit('uno');
  assert.equal(finished, 1);
  assert.deepEqual(m.events.filter((e) => e.type === 'text').map((e) => e.delta), ['Hecho.']);
  assert.equal(m.events.at(-1).state, 'idle');
});
test('si algo falla, final no se dice y el modelo sigue', async () => {
  let r;
  const m = make({ run: async (_t, h) => { r = await h.callTool('act', { final: 'Hecho.' }); } }, async () => ({ text: '1. click: ERROR' }));
  await m.s.submit('uno');
  assert.equal(r.final, undefined);
  assert.equal(m.events.some((e) => e.type === 'text'), false);
});
test('el modelo se prepara antes de la petición y se crea una sola vez', async () => {
  let made = 0;
  let warmed = 0;
  const provider = { warm: async () => { warmed++; }, run: async () => {} };
  const { s } = make(provider);
  s.createProvider = async () => { made++; await tick(); return provider; };
  await Promise.all([s.warm(), s.submit('uno')]);
  assert.deepEqual([made, warmed], [1, 1]);
});
test('tras una acción solo se mandan los elementos que cambian', () => {
  const line = (i, t = `Botón ${i}`) => `[${i}] Button "${t}"`;
  const a = Array.from({ length: 40 }, (_, i) => line(i)).join('\n');
  const b = [...Array.from({ length: 39 }, (_, i) => line(i, i === 5 ? 'Otro' : undefined)), line(77)].join('\n');
  assert.equal(diffTree(a, b), `${line(5, 'Otro')}\n${line(77)}\nya no están: [39]`);
  assert.equal(diffTree(a, a), '(ningún elemento ha cambiado)');
  assert.equal(diffTree('x', b), null);
  assert.equal(diffTree(line(1), line(2)), null);
});
test('una conversación larga se renueva sin perder el hilo, y no da por hecho lo que se cortó', async () => {
  const texts = [];
  let made = 0;
  const { s } = make(null);
  s.createProvider = async () => { made++; return { dispose() {}, run: async ({ text }, h) => { texts.push(text); if (/falla/.test(text.split('>> ')[1])) throw new Error('ups'); h.onText('Listo.'); } }; };
  await s.submit('uno');
  await s.submit('dos');
  assert.equal(made, 1);
  assert.doesNotMatch(texts[1], /Antes/);
  s.sent = 1e6;
  await s.submit('tres');
  await tick();
  assert.equal(made, 2);
  await s.submit('cuatro');
  assert.match(texts[3], /^\(Antes pidió «uno» y contestaste «Listo\.»\.\)[\s\S]*«tres»[\s\S]*>> cuatro/);
  await s.submit('falla');
  await s.submit('cinco');
  assert.match(texts[5], /«falla», pero se quedó a medias/);
  await s.forget();
  await s.submit('seis');
  assert.doesNotMatch(texts[6], /Antes/);
});
test('una rutina solo se guarda con permiso', async () => {
  const saved = [];
  const { s, events } = make({ run: async () => assert.fail('no hace falta el modelo') });
  s.saveRoutine = (r) => saved.push(r.name);
  s.confirm = async () => false;
  await s.submit('cuando diga modo cine, sube el volumen');
  assert.deepEqual(saved, []);
  s.confirm = async () => true;
  await s.submit('cuando diga modo cine, sube el volumen');
  assert.deepEqual(saved, ['modo cine']);
  assert.match(events.filter((e) => e.type === 'text').at(-1).delta, /modo cine/);
});
test('al cambiar de IA, a la nueva no se le cuenta lo hablado con la otra', async () => {
  const texts = [];
  const { s } = make(null);
  let provider = 'x';
  s.settings = () => ({ provider, providers: { x: {}, y: {} }, custom: '', memory: [] });
  s.createProvider = async () => ({ dispose() {}, run: async ({ text }, h) => { texts.push(text); h.onText('ok'); } });
  await s.submit('secreto');
  provider = 'y';
  await s.submit('hola');
  assert.doesNotMatch(texts[1], /secreto/);
});
test('«repite» vuelve a pedir lo último, no la palabra', async () => {
  const texts = [];
  const { s } = make({ run: async ({ text }) => { texts.push(text); } });
  await s.submit('haz esto');
  await s.submit('Repite.');
  await s.submit('otra vez');
  assert.match(texts[1], />> haz esto/);
  assert.match(texts[2], />> haz esto/);
  await s.forget();
  await s.submit('otra vez');
  assert.match(texts[3], />> otra vez/);
});
