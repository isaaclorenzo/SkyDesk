// Prueba el conector de Claude con el programa oficial «claude» contra un servidor simulado: no usa ninguna cuenta ni gasta nada.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

const events = (list) => list.map((d) => `event: ${d.type}\ndata: ${JSON.stringify(d)}\n\n`).join('');
function reply(model, block) {
  const tool = block.type === 'tool_use';
  return events([
    { type: 'message_start', message: { id: `msg_${Date.now()}`, type: 'message', role: 'assistant', model, content: [], stop_reason: null, stop_sequence: null, usage: { input_tokens: 10, output_tokens: 1 } } },
    { type: 'content_block_start', index: 0, content_block: tool ? { ...block, input: {} } : { type: 'text', text: '' } },
    { type: 'content_block_delta', index: 0, delta: tool ? { type: 'input_json_delta', partial_json: JSON.stringify(block.input) } : { type: 'text_delta', text: block.text } },
    { type: 'content_block_stop', index: 0 },
    { type: 'message_delta', delta: { stop_reason: tool ? 'tool_use' : 'end_turn', stop_sequence: null }, usage: { output_tokens: 20 } },
    { type: 'message_stop' },
  ]);
}
let n = 0;
const server = http.createServer(async (q, r) => {
  let b = '';
  for await (const c of q) b += c;
  if (!q.url.startsWith('/v1/messages') || q.url.includes('count_tokens')) { r.writeHead(200, { 'Content-Type': 'application/json' }); r.end('{"input_tokens":10}'); return; }
  const m = JSON.parse(b);
  const tools = (m.tools || []).map((t) => t.name);
  // Claude Code puede añadir mensajes propios detrás del resultado: se mira todo lo posterior a la última respuesta.
  const since = m.messages.slice(m.messages.findLastIndex((x) => x.role === 'assistant') + 1);
  const answered = since.some((x) => Array.isArray(x.content) && x.content.some((c) => c.type === 'tool_result'));
  const name = tools.find((t) => t.endsWith('__act'));
  const effort = m.output_config?.effort;
  console.log(`  [servidor] ${m.model}, esfuerzo ${effort}, ${m.messages.length} mensajes, herramientas: ${tools.join(', ') || 'ninguna'}`);
  if (name && effort !== 'low') { console.log('FALLO el esfuerzo no es el mínimo'); process.exitCode = 1; }
  if (answered) await new Promise((ok) => setTimeout(ok, 1500));
  const close = JSON.stringify(since).includes('y cierra');
  const block = name && !answered
    ? { type: 'tool_use', id: `toolu_${++n}`, name, input: { actions: [{ do: 'set_text', id: 1, text: 'Lucía' }, { do: 'click', id: 2 }], ...(close ? { final: 'Hecho.' } : {}) } }
    : { type: 'text', text: 'He puesto el nombre y lo he guardado.' };
  if (m.stream && block.input && JSON.stringify(since).includes('despacio')) {
    // Como un modelo real: la llamada se va escribiendo. Entre la primera acción y la segunda pasan 900 ms.
    const [all, json] = [reply(m.model, block).split('\n\n').filter(Boolean), JSON.stringify(block.input)];
    const cut = json.indexOf('},{') + 1;
    const part = (t) => events([{ type: 'content_block_delta', index: 0, delta: { type: 'input_json_delta', partial_json: t } }]);
    r.writeHead(200, { 'Content-Type': 'text/event-stream' });
    r.write(`${all.slice(0, 2).join('\n\n')}\n\n${part(json.slice(0, cut))}`);
    await new Promise((ok) => setTimeout(ok, 900));
    r.end(`${part(json.slice(cut))}${all.slice(3).join('\n\n')}\n\n`);
    return;
  }
  if (m.stream) { r.writeHead(200, { 'Content-Type': 'text/event-stream' }); r.end(reply(m.model, block)); return; }
  r.writeHead(200, { 'Content-Type': 'application/json' });
  r.end(JSON.stringify({ id: 'msg_x', type: 'message', role: 'assistant', model: m.model, content: [block], stop_reason: 'end_turn', stop_sequence: null, usage: { input_tokens: 10, output_tokens: 20 } }));
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const bin = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-claude-')), 'claude-prueba.cmd');
fs.writeFileSync(bin, `@echo off\r\nset "ANTHROPIC_BASE_URL=http://127.0.0.1:${server.address().port}"\r\nset "ANTHROPIC_API_KEY=clave-de-prueba"\r\ncall claude %*\r\n`);
const p = spawn(process.execPath, [path.join(import.meta.dirname, '..', 'live', 'provider.js'), 'claude'], { stdio: 'inherit', env: { ...process.env, SKYDESK_BIN: bin, SKYDESK_SIM: '1' } });
p.on('exit', (code) => process.exit(code || process.exitCode || 0));
