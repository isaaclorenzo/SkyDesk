import test from 'node:test';
import assert from 'node:assert/strict';
import { createTurbo, isLive } from '../../src/main/providers/gemini-turbo.js';
import { TOOLS } from '../../src/main/agent/tools.js';
import { wsServer } from '../ws.js';

const start = async (onText) => {
  const s = await wsServer((m, c, n) => {
    if (m.setup) { c.send({ setupComplete: {} }); c.send({ sessionResumptionUpdate: { newHandle: `h${n}`, resumable: true } }); s.setups.push(m.setup); }
    if (m.realtimeInput?.text) { onText(m.realtimeInput.text, c); s.asked.push(m.realtimeInput.text); }
    if (m.toolResponse) s.results.push(m.toolResponse.functionResponses[0]);
  });
  Object.assign(s, { setups: [], results: [], asked: [] });
  const t = createTurbo({ cfg: { model: 'gemini-3.8-live' }, key: 'k', tools: TOOLS, url: s.url });
  t.system = 's';
  return { s, t };
};
const arrived = async (s, x) => { while (!s.asked.includes(x)) await new Promise((r) => setTimeout(r, 5)); await new Promise((r) => setTimeout(r, 20)); };
const say = (c, text) => c.send({ serverContent: { outputTranscription: { text } } });
const over = (c) => c.send({ serverContent: { turnComplete: true } });
const ask = async (t, text, h = {}) => { let out = ''; await t.run({ text }, { signal: new AbortController().signal, onText: (x) => { out += x; }, callTool: async () => ({ text: 'ok' }), ...h }); return out; };

test('qué modelos son de conexión directa', () => {
  assert.deepEqual(['gemini-3.8-live', 'gemini-live-1', 'gemini-3.1-flash-live-preview', 'gemini-3.8-flash', 'olive-1'].map(isLive), [true, true, true, false, false]);
});
test('Gemini directo: varias peticiones por la misma conexión', async () => {
  const { s, t } = await start((x, c) => { say(c, `eco ${x}`); over(c); });
  await t.warm();
  assert.equal(await ask(t, 'uno'), 'eco uno');
  assert.equal(await ask(t, 'dos'), 'eco dos');
  assert.equal(s.count(), 1);
  t.dispose();
  s.close();
});
test('Gemini directo: con la frase final no se espera al modelo, y sus restos no se cuelan en la siguiente', async () => {
  const { s, t } = await start((x, c) => {
    if (x === 'uno') c.send({ toolCall: { functionCalls: [{ id: 'a', name: 'act', args: { final: 'Hecho.' } }] } });
    else { say(c, 'restos'); over(c); say(c, 'dos'); over(c); } // primero termina lo anterior
  });
  await ask(t, 'uno', { callTool: async () => ({ text: 'ok', final: 'Hecho.' }) });
  assert.equal(await ask(t, 'dos'), 'dos');
  t.dispose();
  s.close();
});
test('Gemini directo: una corrección a mitad cambia la respuesta', async () => {
  const { s, t } = await start((x, c) => { if (x === 'dos') { over(c); say(c, 'vale, dos'); over(c); } });
  const p = ask(t, 'uno');
  await arrived(s, 'uno');
  assert.equal(await t.steer('dos'), true);
  assert.equal(await p, 'vale, dos');
  assert.equal(await t.steer('tarde'), false);
  t.dispose();
  s.close();
});
test('Gemini directo: al detener se cuelga, y la siguiente petición retoma la conversación', async () => {
  const { s, t } = await start((x, c) => { if (x === 'dos') { say(c, 'sigo'); over(c); } });
  const stop = new AbortController();
  const p = ask(t, 'uno', { signal: stop.signal });
  await arrived(s, 'uno');
  stop.abort();
  assert.equal(await p, '');
  assert.equal(await ask(t, 'dos'), 'sigo');
  assert.deepEqual(s.setups.map((x) => x.sessionResumption), [{}, { handle: 'h1' }]);
  t.dispose();
  s.close();
});
