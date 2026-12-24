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
test('tras una acción solo se mandan los elementos que cambian', () => {
  const line = (i, t = `Botón ${i}`) => `[${i}] Button "${t}"`;
  const a = Array.from({ length: 40 }, (_, i) => line(i)).join('\n');
  const b = [...Array.from({ length: 39 }, (_, i) => line(i, i === 5 ? 'Otro' : undefined)), line(77)].join('\n');
  assert.equal(diffTree(a, b), `${line(5, 'Otro')}\n${line(77)}\nya no están: [39]`);
  assert.equal(diffTree(a, a), '(ningún elemento ha cambiado)');
  assert.equal(diffTree('x', b), null);
  assert.equal(diffTree(line(1), line(2)), null);
});
