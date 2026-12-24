import test from 'node:test';
import assert from 'node:assert/strict';
import { GeminiLive } from '../../src/main/providers/gemini-live.js';
import { TOOLS } from '../../src/main/agent/tools.js';
import { wsServer } from '../ws.js';

const until = async (fn) => { const t = Date.now(); while (!fn()) { if (Date.now() - t > 4000) throw new Error(`tiempo agotado: ${fn}`); await new Promise((r) => setTimeout(r, 10)); } };
const open = (url, on = {}) => new GeminiLive({ url, key: 'k', model: 'gemini-live-1', system: 'sys', tools: TOOLS, on: { tool: async () => ({ text: 'ok' }), text() {}, user() {}, audio() {}, interrupted() {}, turn() {}, ...on } }).open();

test('en directo: configura, oye, ve, llama a la herramienta y contesta', async () => {
  const seen = [];
  const got = [];
  const s = await wsServer((m, c) => {
    seen.push(m);
    if (m.setup) c.send({ setupComplete: {} });
    if (m.realtimeInput?.text) c.send({ toolCall: { functionCalls: [{ id: 'a', name: 'look', args: { screenshot: true } }] } });
    if (m.toolResponse) c.send({ serverContent: { outputTranscription: { text: 'Listo' }, modelTurn: { parts: [{ inlineData: { mimeType: 'audio/pcm;rate=24000', data: 'AAA=' } }] }, turnComplete: true } });
  });
  const live = await open(s.url, {
    tool: async (n, a) => { got.push([n, a]); return { text: 'pantalla', image: Buffer.from('jpg') }; },
    text: (t) => got.push(t), audio: (_d, rate) => got.push(rate), turn: () => got.push('fin'),
  });
  const { setup } = seen[0];
  assert.equal(setup.model, 'models/gemini-live-1');
  assert.deepEqual(setup.generationConfig.responseModalities, ['AUDIO']);
  assert.equal(setup.tools[0].functionDeclarations.length, 5);
  live.audio(new Uint8Array([1, 2, 3, 4]));
  live.video(Buffer.alloc(90000, 7)); // más de 64 KB: cabecera larga
  live.text('hola');
  await until(() => got.includes('fin'));
  assert.deepEqual(got, [['look', { screenshot: true }], 'Listo', 24000, 'fin']);
  assert.equal(seen[1].realtimeInput.audio.mimeType, 'audio/pcm;rate=16000');
  assert.equal(seen[1].realtimeInput.audio.data, 'AQIDBA==');
  assert.equal(Buffer.from(seen[2].realtimeInput.video.data, 'base64').length, 90000);
  assert.equal(seen[4].realtimeInput.video.mimeType, 'image/jpeg');
  assert.deepEqual(seen[5].toolResponse.functionResponses, [{ id: 'a', name: 'look', response: { result: 'pantalla' } }]);
  live.close();
  s.close();
});

test('en directo: si el usuario interrumpe, se cancela la acción y no se contesta', async () => {
  const seen = [];
  let aborted = false;
  const s = await wsServer((m, c) => {
    seen.push(m);
    if (m.setup) { c.send({ setupComplete: {} }); c.send({ toolCall: { functionCalls: [{ id: 'a', name: 'act', args: {} }, { id: 'b', name: 'act', args: {} }] } }); setTimeout(() => c.send({ toolCallCancellation: { ids: ['a', 'b'] } }), 60); }
  });
  let calls = 0;
  const live = await open(s.url, { tool: (_n, _a, stop) => { calls++; return new Promise((ok) => { stop.signal.addEventListener('abort', () => { aborted = true; ok({ text: 'cortado', isError: true }); }); }); } });
  await until(() => aborted);
  await new Promise((r) => setTimeout(r, 80));
  assert.equal(calls, 1);
  assert.ok(!seen.some((m) => m.toolResponse));
  live.close();
  s.close();
});

test('en directo: retoma la conversación cuando Google corta la conexión', async () => {
  const setups = [];
  let second;
  const s = await wsServer((m, c, n) => {
    if (!m.setup) return;
    setups.push(m.setup);
    c.send({ setupComplete: {} });
    if (n === 1) { c.send({ sessionResumptionUpdate: { newHandle: 'h1', resumable: true } }); c.send({ goAway: { timeLeft: '5s' } }); } else second = c;
  });
  const said = [];
  const live = await open(s.url, { text: (t) => said.push(t) });
  await until(() => second);
  second.send({ serverContent: { outputTranscription: { text: 'sigo aquí' } } });
  await until(() => said.length);
  assert.deepEqual(setups[0].sessionResumption, {});
  assert.deepEqual(setups[1].sessionResumption, { handle: 'h1' });
  assert.ok(!live.closed);
  live.close();
  s.close();
});

test('en directo: explica por qué no se pudo conectar', async () => {
  const s = await wsServer((_m, c) => c.close(1008, 'API key not valid'));
  await assert.rejects(open(s.url), /la clave no es válida/);
  s.close();
});
