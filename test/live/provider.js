// Prueba un proveedor real con una pantalla ficticia. Gasta una petición mínima de tu plan.
// Uso: node test/live/provider.js <codex|claude|opencode> [modelo]
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { PROVIDERS } from '../../src/main/providers/index.js';
import { TOOLS } from '../../src/main/agent/tools.js';
import { systemPrompt } from '../../src/main/agent/prompt.js';
import { McpServer } from '../../src/main/mcp-server.js';

const [, , id, model] = process.argv;
const defaults = { codex: 'gpt-6.1-terra', claude: 'claude-haiku-5-5', opencode: 'opencode/mimo-v2.6-flash-free' };
const cfg = { bin: process.env.SKYDESK_BIN, model: model || defaults[id], effort: id === 'codex' ? 'low' : '' };
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-live-'));
const t0 = performance.now();
const at = () => `${((performance.now() - t0) / 1000).toFixed(1)}s`;
let cur;
const calls = [];
const callTool = async (name, args) => {
  calls.push([name, args]);
  console.log(at(), 'herramienta', name, JSON.stringify(args).slice(0, 400));
  await cur?.onCall?.();
  return { text: '1. ok\n<pantalla>\nventana activa: "Ficha" (ficha.exe)\n[1] edit "Nombre" ="Lucía" @200,100\n[2] btn "Guardar" @400,100\n[4] text "Guardado correctamente" @300,200\n</pantalla>' };
};
const mcp = new McpServer({ tools: TOOLS, call: callTool });
const kill = setTimeout(() => { console.log('TIEMPO AGOTADO'); process.exit(1); }, 75000);
let p;
try {
  p = await PROVIDERS[id].create({ cfg, tools: TOOLS, dir, mcp, key: '' });
  p.system = systemPrompt({ nonce: 'abc123', coords: p.coords });
  const turn = async (text, extra = {}) => {
    let out = '';
    const c = new AbortController();
    cur = extra(c);
    await p.run({ text: `<<usuario:abc123>> ${text}\n\n<pantalla>\nventana activa: "Ficha" (ficha.exe)\n[1] edit "Nombre" ="" @200,100\n[2] btn "Guardar" @400,100\n</pantalla>` }, { signal: c.signal, onText: (t) => { if (!out) console.log(at(), 'primer texto'); out += t; }, callTool });
    console.log(at(), 'fin:', out.trim());
    return out;
  };
  const out = await turn('Pon Lucía como nombre y guarda', () => ({}));
  assert.ok(calls.some(([n, a]) => n === 'act' && JSON.stringify(a).includes('Luc')), 'no usó act');
  assert.ok(out.trim(), 'no respondió');
  const n = calls.length;
  await turn('Ahora pon Marta como nombre y guarda', (c) => ({ onCall: () => { c.abort(); } }));
  console.log(at(), 'interrumpido tras', calls.length - n, 'llamada(s)');
  console.log('OK', id, cfg.model);
} catch (e) { console.log('FALLO', id, e.stack); process.exitCode = 1; } finally {
  clearTimeout(kill);
  await p?.dispose();
  mcp.stop();
  setTimeout(() => process.exit(), 800);
}
