import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import * as claude from '../../src/main/providers/claude.js';
import { McpServer } from '../../src/main/mcp-server.js';
import { TOOLS } from '../../src/main/agent/tools.js';
import * as openai from '../../src/main/providers/openai.js';
import * as gemini from '../../src/main/providers/gemini.js';
import { sse } from '../../src/main/providers/http.js';

const listen = (fn) => new Promise((ok) => { const s = http.createServer(fn); s.listen(0, '127.0.0.1', () => ok(s)); });
const read = async (q) => { let b = ''; for await (const c of q) b += c; return b ? JSON.parse(b) : null; };

test('MCP: rechaza sin token, con otro Host o desde una web', async () => {
  const m = new McpServer({ tools: TOOLS, call: async () => ({ text: 'x' }) });
  await m.start();
  const body = JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/list' });
  const go = (h) => fetch(m.url, { method: 'POST', body, headers: h });
  assert.equal((await go({})).status, 401);
  assert.equal((await go({ Authorization: 'Bearer mal' })).status, 401);
  assert.equal((await go({ Authorization: `Bearer ${m.token}`, Origin: 'https://malo.com' })).status, 401);
  const r = await (await go({ Authorization: `Bearer ${m.token}` })).json();
  assert.deepEqual(r.result.tools.map((t) => t.name), ['act', 'look', 'read', 'annotate', 'remember']);
  m.stop();
});
test('MCP: ejecuta herramientas y devuelve imagen', async () => {
  const m = new McpServer({ tools: TOOLS, call: async (n, a) => ({ text: `${n}:${a.screenshot}`, image: Buffer.from('jpg') }) });
  await m.start();
  const r = await (await fetch(m.url, { method: 'POST', headers: { Authorization: `Bearer ${m.token}` }, body: JSON.stringify({ jsonrpc: '2.0', id: 2, method: 'tools/call', params: { name: 'look', arguments: { screenshot: true } } }) })).json();
  assert.equal(r.result.content[0].text, 'look:true');
  assert.equal(r.result.content[1].data, Buffer.from('jpg').toString('base64'));
  m.stop();
});
test('SSE partido en trozos arbitrarios', async () => {
  const raw = Buffer.from('data: {"a":"ñ"}\r\n\r\ndata: {"a":2}\n\ndata: [DONE]\n\n');
  const body = (async function* () { for (const b of raw) yield Buffer.from([b]); }());
  const out = [];
  for await (const e of sse({ body })) out.push(e.a);
  assert.deepEqual(out, ['ñ', 2]);
});
test('servidor compatible con OpenAI: une los argumentos troceados y devuelve el resultado', async () => {
  const seen = [];
  const s = await listen(async (q, r) => {
    seen.push(await read(q));
    r.writeHead(200);
    const d = (delta) => r.write(`data: ${JSON.stringify({ choices: [{ delta }] })}\n\n`);
    if (seen.length === 1) { d({ tool_calls: [{ index: 0, id: 'c1', function: { name: 'look', arguments: '{"scre' } }] }); d({ tool_calls: [{ index: 0, function: { arguments: 'enshot":true}' } }] }); } else d({ content: 'Hecho' });
    r.end('data: [DONE]\n\n');
  });
  const p = await openai.create({ cfg: { baseUrl: `http://127.0.0.1:${s.address().port}/v1`, model: 'm', vision: true }, tools: TOOLS });
  p.system = 'sys';
  let text = '';
  const calls = [];
  await p.run({ text: 'hola' }, { signal: new AbortController().signal, onText: (t) => { text += t; }, callTool: async (n, a) => { calls.push([n, a]); return { text: 'ok', image: Buffer.from('x') }; } });
  assert.equal(text, 'Hecho');
  assert.deepEqual(calls, [['look', { screenshot: true }]]);
  assert.deepEqual(seen[1].messages.map((m) => m.role), ['system', 'user', 'assistant', 'tool', 'user']);
  s.close();
});
const drive = async (p, tool = { text: 'ok' }) => {
  const notices = [];
  p.system = 's';
  await p.run({ text: 'hola' }, { signal: new AbortController().signal, onText() {}, onNotice: (t) => notices.push(t), callTool: async () => tool });
  return notices;
};
test('servidor compatible con OpenAI: con final no hay segunda petición, y lo que no entiende se deja de pedir', async () => {
  const real = globalThis.fetch;
  const seen = [];
  globalThis.fetch = async (_u, o) => {
    seen.push(JSON.parse(o.body));
    if (seen.at(-1).reasoning) return Response.json({ error: { message: 'unknown field' } }, { status: 400 });
    return new Response(`data: ${JSON.stringify({ choices: [{ delta: { tool_calls: [{ index: 0, id: 'c', function: { name: 'act', arguments: '{}' } }] } }] })}\n\n`);
  };
  try {
    await drive(await openai.create({ cfg: { baseUrl: 'https://openrouter.ai/api/v1', model: 'm', quick: true }, tools: TOOLS }), { text: 'ok', final: 'Hecho.' });
    assert.equal(seen.length, 2);
    assert.deepEqual([seen[0].reasoning, seen[0].provider, seen[1].reasoning], [{ effort: 'low' }, { sort: 'latency' }, undefined]);
  } finally { globalThis.fetch = real; }
});
test('Gemini: piensa lo mínimo que admite cada modelo', () => {
  const q = { quick: true };
  assert.deepEqual(gemini.thinking(q, 'gemini-3.8-flash'), { thinkingLevel: 'low' });
  assert.deepEqual(gemini.thinking(q, 'gemini-3.5-flash-lite'), { thinkingLevel: 'minimal' });
  assert.deepEqual(gemini.thinking(q, 'gemini-2.5-flash'), { thinkingBudget: 0 });
  assert.equal(gemini.thinking(q, 'gemma-4-31b-it'), null);
  assert.deepEqual(gemini.thinking({ effort: 'high' }, 'gemini-3.8-flash'), { thinkingLevel: 'high' });
  assert.equal(gemini.thinking({}, 'gemini-3.8-flash'), null);
});
test('Gemini: si está saturado, ese turno lo hace otro modelo', async () => {
  const real = globalThis.fetch;
  const used = [];
  globalThis.fetch = async (u) => {
    used.push(/models\/([^:]+)/.exec(u)[1]);
    if (used.at(-1) === 'gemini-3.8-flash') return Response.json({ error: { message: 'high demand' } }, { status: 503 });
    return new Response(`data: ${JSON.stringify({ candidates: [{ content: { parts: [{ text: 'Listo' }] } }] })}\n\n`);
  };
  try {
    const said = await drive(await gemini.create({ cfg: { model: 'gemini-3.8-flash', quick: true }, key: 'k', tools: TOOLS }));
    assert.deepEqual(used, ['gemini-3.8-flash', 'gemini-3.8-flash', 'gemini-3.5-flash-lite']);
    assert.match(said[0], /saturado/);
  } finally { globalThis.fetch = real; }
});
test('Claude: sin sesión lo explica, y «Iniciar sesión» abre el programa oficial en su ventana', async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sky desk '));
  const bin = path.join(dir, 'claude prueba.cmd');
  const mark = path.join(dir, 'llamada.txt');
  fs.writeFileSync(bin, `@echo off\r\nif "%2"=="status" if not exist "${mark}" (echo {"loggedIn":false}& exit /b 1)\r\nif "%2"=="status" (echo {"loggedIn":true,"subscriptionType":"max"}& exit /b 0)\r\necho %*>"${mark}"\r\n`);
  const cfg = { bin };
  const before = await claude.status({ cfg });
  assert.equal(before.ok, false);
  assert.equal(before.login, true);
  assert.match(before.detail, /Iniciar sesión/);
  await claude.login({ cfg });
  assert.equal(fs.readFileSync(mark, 'utf8').trim(), 'auth login');
  const after = await claude.status({ cfg });
  assert.deepEqual([after.ok, after.detail], [true, 'Plan max']);
});
test('no envía datos a servidores remotos sin https', async () => {
  await assert.rejects(openai.create({ cfg: { baseUrl: 'http://ejemplo.com/v1', model: 'm' }, tools: [] }), /https/);
});
test('Gemini: conserva la firma de razonamiento y responde a la función', async () => {
  const real = globalThis.fetch;
  const seen = [];
  globalThis.fetch = async (_u, o) => {
    seen.push(JSON.parse(o.body));
    const part = seen.length === 1 ? { functionCall: { name: 'look', args: {} }, thoughtSignature: 'firma' } : { text: 'Listo' };
    return new Response(`data: ${JSON.stringify({ candidates: [{ content: { parts: [part] } }] })}\n\n`);
  };
  try {
    const p = await gemini.create({ cfg: { model: 'gemini-3.8-flash' }, key: 'k', tools: TOOLS });
    p.system = 's';
    let text = '';
    await p.run({ text: 'hola' }, { signal: new AbortController().signal, onText: (t) => { text += t; }, callTool: async () => ({ text: 'ok' }) });
    assert.equal(text, 'Listo');
    assert.equal(seen[1].contents[1].parts[0].thoughtSignature, 'firma');
    assert.equal(seen[1].contents[2].parts[0].functionResponse.name, 'look');
  } finally { globalThis.fetch = real; }
});
