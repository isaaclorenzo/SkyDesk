// Prueba un proveedor real con una pantalla ficticia. Gasta una petición mínima de tu plan.
// Uso: node test/live/provider.js <codex|claude|opencode> [modelo]
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { PROVIDERS } from '../../src/main/providers/index.js';
import { TOOLS } from '../../src/main/agent/tools.js';
import { systemPrompt } from '../../src/main/agent/prompt.js';
import { ActionReader } from '../../src/main/agent/early.js';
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
  if (args.final) setTimeout(() => p.finish?.(), 60); // como hace SkyDesk cuando no hace falta otra vuelta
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
    await p.run({ text: `<<usuario:abc123>> ${text}\n\n<pantalla>\nventana activa: "Ficha" (ficha.exe)\n[1] edit "Nombre" ="" @200,100\n[2] btn "Guardar" @400,100\n</pantalla>` }, { signal: c.signal, onText: (t) => { if (!out) console.log(at(), 'primer texto'); out += t; }, callTool, onAct: (_n, d) => cur.onAct?.(d) });
    console.log(at(), 'fin:', out.trim());
    return out;
  };
  if (process.env.SKYDESK_SIM) {
    // Cuánto tarda en llegar la primera acción si el programa ya estaba en marcha, y si no.
    for (const ready of [false, true]) {
      let t = performance.now();
      const q = await PROVIDERS[id].create({ cfg, tools: TOOLS, dir, mcp, key: '' });
      q.system = 'x';
      if (ready) { await q.warm(); await new Promise((r) => setTimeout(r, 5000)); }
      if (ready) t = performance.now();
      const c = new AbortController();
      cur = { onCall: () => { console.log(`PRIMERA ACCIÓN ${ready ? 'con el programa preparado' : 'arrancando en frío'}: ${Math.round(performance.now() - t)} ms`); c.abort(); } };
      await q.run({ text: 'Pon Lucía y guarda' }, { signal: c.signal, onText() {}, callTool });
      await q.dispose();
    }
  }
  const out = await turn('Pon Lucía como nombre y guarda', () => ({}));
  assert.ok(calls.some(([n, a]) => n === 'act' && JSON.stringify(a).includes('Luc')), 'no usó act');
  assert.ok(out.trim(), 'no respondió');
  if (process.env.SKYDESK_SIM) {
    let t;
    await turn('Pon Eva y cierra', () => ({ onCall: () => { t = performance.now(); } }));
    const ms = Math.round(performance.now() - t);
    console.log(`CIERRE EN UNA VUELTA: ${ms} ms desde la acción (el servidor simulado tarda 1500 ms en cada respuesta)`);
    assert.ok(calls.at(-1)[1].final, 'no envió final');
    assert.ok(ms < 1300, 'esperó otra vuelta');
    assert.ok((await turn('Pon Ana como nombre y guarda', () => ({}))).trim(), 'tras cerrar en una vuelta no siguió la conversación');
  }
  if (process.env.SKYDESK_SIM && id === 'claude') {
    // Se empieza a actuar en cuanto la primera acción está escrita, sin esperar a la llamada entera.
    const r = new ActionReader();
    let first;
    let whole;
    await turn('Pon Sol como nombre y guarda, despacio', () => ({ onAct: (d) => { if (r.push(d).length) first ??= performance.now(); }, onCall: () => { whole ??= performance.now(); } }));
    console.log(`ADELANTO: la primera acción empieza ${Math.round(whole - first)} ms antes de que llegue la llamada entera`);
    assert.ok(whole - first > 700, 'no adelantó la primera acción');
  }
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
