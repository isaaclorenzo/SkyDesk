import test from 'node:test';
import assert from 'node:assert/strict';
import { answerTo, Voice } from '../../src/renderer/voice.js';

globalThis.speechSynthesis = { speaking: false, cancel() {} };
const LOUD = new Float32Array(512).fill(0.2);
const QUIET = new Float32Array(512);
const tick = () => new Promise((r) => setTimeout(r, 1));
const make = (stt = 'local') => {
  const heard = [];
  const sizes = [];
  const v = new Voice({ settings: { stt }, onText: (t) => heard.push(t), onStatus() {}, onError: (e) => heard.push(e), onLevel() {}, onListening() {} });
  v.listening = true;
  v.device = 'wasm';
  v.transcribe = async (pcm) => { sizes.push(pcm.length / 512); return `texto ${sizes.length}`; };
  const feed = async (f, n) => { for (let i = 0; i < n; i++) v.frame(f); await tick(); };
  return { v, heard, sizes, feed };
};

test('voz: se transcribe durante la pausa y, si has terminado, no se repite', async () => {
  const m = make();
  await m.feed(LOUD, 20);
  await m.feed(QUIET, 7);
  assert.equal(m.sizes.length, 1);
  assert.deepEqual(m.heard, []); // aún puede seguir hablando
  await m.feed(QUIET, 12);
  assert.equal(m.sizes.length, 1);
  assert.deepEqual(m.heard, ['texto 1']);
});
test('voz: si sigues hablando, lo adelantado se tira y se transcribe entero', async () => {
  const m = make();
  await m.feed(LOUD, 20);
  await m.feed(QUIET, 8);
  await m.feed(LOUD, 10);
  await m.feed(QUIET, 3);
  await m.feed(QUIET, 16);
  assert.equal(m.heard.length, 1);
  assert.ok(m.sizes.at(-1) >= 38, String(m.sizes));
  assert.equal(m.heard[0], `texto ${m.sizes.length}`);
});
test('voz: lo que se manda a Google no se envía de más', async () => {
  const m = make('gemini');
  await m.feed(LOUD, 20);
  await m.feed(QUIET, 8);
  assert.equal(m.sizes.length, 0);
  await m.feed(QUIET, 12);
  assert.equal(m.sizes.length, 1);
});
test('permiso de viva voz: «no» es fácil; para dejar hace falta la palabra', () => {
  for (const t of ['Permitir.', 'permítelo', 'Sí, te doy permiso', 'Lo permito']) assert.equal(answerTo(t), true, t);
  for (const t of ['No.', 'no, no lo hagas']) assert.equal(answerTo(t), false, t);
  for (const t of ['sí', 'vale', 'adelante', 'no permitir', 'para permitir el acceso pulsa el botón', 'nota', '']) assert.notEqual(answerTo(t), true, t);
  assert.equal(answerTo('sí'), null);
});
