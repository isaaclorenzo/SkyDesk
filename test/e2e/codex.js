// Prueba el conector de ChatGPT con el Codex oficial contra un servidor simulado: no usa ninguna cuenta ni gasta nada.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

let n = 0;
let bad = 0;
const server = http.createServer(async (q, r) => {
  let b = '';
  for await (const c of q) b += c;
  if (q.method !== 'POST' || !q.url.endsWith('/responses')) { r.writeHead(404, { 'Content-Type': 'application/json' }); r.end('{}'); return; }
  const m = JSON.parse(b);
  const names = (list) => (list || []).flatMap((t) => (t.type === 'namespace' ? names(t.tools) : [t.name || t.type]));
  const tools = names([...(m.tools || []), ...m.input.flatMap((x) => (x.type === 'additional_tools' ? x.tools : []))]);
  const since = m.input.slice(m.input.findLastIndex((x) => x.role === 'assistant' || x.type === 'function_call') + 1);
  const answered = since.some((x) => x.type === 'function_call_output');
  console.log(`  [servidor] ${m.model}, esfuerzo ${m.reasoning?.effort}, texto ${m.text?.verbosity}, ${m.input.length} mensajes, ${b.length} caracteres, herramientas: ${tools.join(', ')}`);
  if (m.reasoning?.effort !== 'low' || !tools.includes('act') || tools.some((t) => /exec|spawn/.test(t))) { bad = 1; console.log('FALLO esfuerzo o herramientas'); }
  if (n === 0) for (const x of m.input) if (x.content) console.log(`    ${x.role}: ${JSON.stringify(x.content).slice(0, 200)}`);
  if (answered) await new Promise((ok) => setTimeout(ok, 1500));
  const close = JSON.stringify(since).includes('y cierra');
  const id = `resp_${++n}`;
  const send = (d) => r.write(`event: ${d.type}\ndata: ${JSON.stringify(d)}\n\n`);
  r.writeHead(200, { 'Content-Type': 'text/event-stream' });
  send({ type: 'response.created', response: { id } });
  if (answered) {
    const text = 'He puesto el nombre y lo he guardado.';
    const item = { type: 'message', role: 'assistant', id: `msg_${n}`, content: [] };
    send({ type: 'response.output_item.added', output_index: 0, item });
    send({ type: 'response.output_text.delta', output_index: 0, item_id: item.id, content_index: 0, delta: text });
    send({ type: 'response.output_item.done', output_index: 0, item: { ...item, content: [{ type: 'output_text', text }] } });
  } else {
    const args = { actions: [{ do: 'set_text', id: 1, text: 'Lucía' }, { do: 'click', id: 2 }], ...(close ? { final: 'Hecho.' } : {}) };
    send({ type: 'response.output_item.done', output_index: 0, item: { type: 'function_call', id: `fc_${n}`, call_id: `call_${n}`, name: 'act', arguments: JSON.stringify(args) } });
  }
  send({ type: 'response.completed', response: { id, usage: { input_tokens: 10, input_tokens_details: null, output_tokens: 5, output_tokens_details: null, total_tokens: 15 } } });
  r.end();
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const home = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-codex-'));
fs.writeFileSync(path.join(home, 'config.toml'), `model_provider = "sim"\n[model_providers.sim]\nname = "sim"\nbase_url = "http://127.0.0.1:${server.address().port}/v1"\nwire_api = "responses"\nrequires_openai_auth = false\n`);
const p = spawn(process.execPath, [path.join(import.meta.dirname, '..', 'live', 'provider.js'), 'codex'], { stdio: 'inherit', env: { ...process.env, CODEX_HOME: home, SKYDESK_SIM: '1' } });
p.on('exit', (code) => process.exit(code || bad));
