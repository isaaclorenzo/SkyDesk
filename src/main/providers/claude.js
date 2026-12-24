// Plan de Claude mediante el programa oficial «claude» del propio usuario, sin modificar.
// SkyDesk no ofrece inicio de sesión de Claude ni toca sus credenciales.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import readline from 'node:readline';
import { findBin, launch, killTree, childEnv, safeModel } from './proc.js';

const HINT = 'Instala Claude Code y ejecuta «claude» una vez para iniciar sesión.';
const explain = (t) => (/authenticat|log ?in|OAuth|401/i.test(t) ? `La sesión de Claude Code ha caducado. Abre una terminal, ejecuta «claude auth login» y vuelve a intentarlo. (${t.slice(0, 160)})` : t);
const MODELS = [
  { id: 'claude-haiku-5-5', name: 'Haiku 5.5 (el más rápido)', vision: true, efforts: [] },
  { id: 'claude-sonnet-5-6', name: 'Sonnet 5.6', vision: true, efforts: ['low', 'medium', 'high'] },
  { id: 'claude-opus-5-6', name: 'Opus 5.6', vision: true, efforts: ['low', 'medium', 'high'] },
];

export async function status({ cfg = {} }) {
  const bin = await findBin('claude', cfg.bin);
  if (!bin) return { ok: false, detail: `No encuentro Claude Code. ${HINT}` };
  const out = await new Promise((r) => {
    execFile(/\.cmd$/i.test(bin) ? `"${bin}"` : bin, ['auth', 'status'], { windowsHide: true, timeout: 20000, env: childEnv(), shell: /\.cmd$/i.test(bin) }, (e, so) => r(so || ''));
  });
  let j = {};
  try { j = JSON.parse(out); } catch { /* formato desconocido */ }
  if (!j.loggedIn) return { ok: false, detail: `Sin sesión iniciada. ${HINT}`, models: MODELS };
  return { ok: true, detail: j.subscriptionType ? `Plan ${j.subscriptionType}` : 'Sesión iniciada', models: MODELS };
}

export async function create({ cfg, tools, dir, mcp }) {
  const bin = await findBin('claude', cfg.bin);
  if (!bin) throw new Error(`No encuentro Claude Code. ${HINT}`);
  await mcp.start();
  let p;
  let turn;
  let n = 0;
  const files = [];
  const api = {
    coords: 'px',
    vision: true,
    dead: false,
    start() {
      const sys = path.join(dir, 'claude-system.txt');
      const conf = path.join(dir, 'claude-mcp.json'); // en archivo: así el token no aparece en la lista de procesos
      fs.writeFileSync(sys, this.system);
      fs.writeFileSync(conf, JSON.stringify({ mcpServers: { skydesk: { type: 'http', url: mcp.url, headers: { Authorization: `Bearer ${mcp.token}` } } } }), { mode: 0o600 });
      files.push(sys, conf);
      const args = ['-p', '--input-format', 'stream-json', '--output-format', 'stream-json', '--verbose', '--include-partial-messages',
        '--model', safeModel(cfg.model), '--system-prompt-file', sys, '--tools', '', '--mcp-config', conf, '--strict-mcp-config',
        '--permission-mode', 'dontAsk', '--allowedTools', tools.map((t) => `mcp__skydesk__${t.name}`).join(','),
        '--setting-sources', '', '--no-session-persistence'];
      if (cfg.effort) args.push('--effort', cfg.effort);
      p = launch(bin, args, { cwd: dir, env: childEnv({ MCP_TOOL_TIMEOUT: '600000', MAX_THINKING_TOKENS: cfg.effort && cfg.effort !== 'low' ? undefined : '0', CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC: '1' }) });
      const gone = () => { api.dead = true; turn?.reject(new Error(`Claude Code se cerró. ${p.log.slice(-400)}`)); };
      p.on('error', gone);
      p.on('exit', gone);
      readline.createInterface({ input: p.stdout }).on('line', (l) => {
        let m;
        try { m = JSON.parse(l); } catch { return; }
        if (!turn) return;
        if (m.type === 'stream_event') {
          const e = m.event;
          if (e.type === 'content_block_start' && e.content_block?.type === 'text' && turn.wrote) turn.onText('\n');
          if (e.type === 'content_block_delta' && e.delta?.type === 'text_delta') { turn.wrote = true; turn.onText(e.delta.text); }
        } else if (m.type === 'result') {
          if (m.is_error && !turn.signal.aborted) turn.reject(new Error(explain(String(m.result || (m.errors || []).join(' ') || m.subtype))));
          else turn.resolve();
        }
      });
    },
    async run({ text, image }, h) {
      if (!p) this.start();
      const done = new Promise((resolve, reject) => { turn = { ...h, resolve, reject }; });
      done.catch(() => {});
      const content = [{ type: 'text', text }];
      if (image) content.push({ type: 'image', source: { type: 'base64', media_type: 'image/jpeg', data: image.toString('base64') } });
      const stop = () => {
        p.stdin.write(`${JSON.stringify({ type: 'control_request', request_id: `skydesk-${++n}`, request: { subtype: 'interrupt' } })}\n`);
        setTimeout(() => turn?.resolve(), 4000).unref?.();
      };
      h.signal.addEventListener('abort', stop, { once: true });
      p.stdin.write(`${JSON.stringify({ type: 'user', message: { role: 'user', content }, parent_tool_use_id: null })}\n`);
      try { await done; } finally { turn = null; h.signal.removeEventListener('abort', stop); }
    },
    dispose() {
      killTree(p);
      for (const f of files) fs.rmSync(f, { force: true });
    },
  };
  return api;
}
