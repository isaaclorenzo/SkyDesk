// Plan de Claude mediante el programa oficial «claude» del propio usuario, sin modificar.
// El inicio de sesión lo hace ese mismo programa en su propia ventana: SkyDesk no ve ni toca sus credenciales.
import fs from 'node:fs';
import path from 'node:path';
import readline from 'node:readline';
import { findAll, output, launch, killTree, childEnv, safeModel, openConsole } from './proc.js';

const HINT = 'La app de escritorio de Claude es otro programa: hace falta Claude Code. Pulsa «Instalar Claude Code» o elige tú el archivo claude.exe.';
const explain = (t) => (/authenticat|log(ged)? ?in|OAuth|401/i.test(t) ? `La sesión de Claude Code ha caducado. Abre Ajustes y pulsa «Iniciar sesión». (${t.slice(0, 160)})` : t);
const EFFORTS = ['low', 'medium', 'high', 'xhigh', 'max'];
const MODELS = [
  { id: 'claude-haiku-5-5', name: 'Haiku 5.5 (el más rápido)', vision: true, efforts: EFFORTS },
  { id: 'claude-sonnet-5-6', name: 'Sonnet 5.6', vision: true, efforts: EFFORTS },
  { id: 'claude-opus-5-6', name: 'Opus 5.6', vision: true, efforts: EFFORTS },
];
const DAY = 864e5;

/** Lo que dice cada copia de su sesión, o null si no contesta como Claude Code. */
async function ask(bin) {
  const out = await output(bin, ['auth', 'status']);
  try { return JSON.parse(out.slice(out.indexOf('{'), out.lastIndexOf('}') + 1)); } catch { return null; }
}

let chosen; // { key, bin, info }: la copia que se usa, para no volver a buscarla en cada petición
/** Puede haber varias copias (instalador, npm, la de la app, la del editor): se usa la que tenga la sesión iniciada. */
async function pick(cfg = {}, again = false) {
  const key = cfg.bin || '';
  if (!again && chosen?.key === key && fs.existsSync(chosen.bin)) return chosen;
  chosen = null;
  const found = await findAll('claude', cfg.bin);
  if (!found.length) return null;
  const infos = await Promise.all(found.slice(0, 6).map(ask));
  let i = infos.findIndex((x) => x?.loggedIn);
  if (i < 0) i = Math.max(0, infos.findIndex(Boolean));
  chosen = { key, bin: found[i], info: infos[i] };
  return chosen;
}

export async function status({ cfg = {} }) {
  const c = await pick(cfg, true);
  if (!c) return { ok: false, install: true, browse: true, detail: `No encuentro Claude Code en este PC. ${HINT}`, models: MODELS };
  const j = c.info;
  if (!j) return { ok: false, install: true, browse: true, bin: c.bin, detail: `He encontrado ${c.bin}, pero no contesta como Claude Code. Puede ser una versión antigua: instálalo de nuevo o elige otro archivo.`, models: MODELS };
  if (!j.loggedIn) return { ok: false, login: true, browse: true, bin: c.bin, detail: 'Claude Code está instalado, pero su sesión ha caducado o no se ha iniciado. La app de Claude lleva una sesión aparte, que aquí no sirve. Pulsa «Iniciar sesión»: se abre Claude Code y te lleva al navegador.', models: MODELS };
  const left = j.loginExpiresAt ? Math.ceil((new Date(j.loginExpiresAt) - Date.now()) / DAY) : null;
  return { ok: true, bin: c.bin, detail: `${j.subscriptionType ? `Plan ${j.subscriptionType}` : 'Sesión iniciada'}${left !== null && left <= 5 ? ` · la sesión caduca en ${Math.max(0, left)} días` : ''}`, login: left !== null && left <= 5, models: MODELS };
}

/** Abre el Claude Code del usuario, a la vista, para que inicie sesión en él. */
export async function login({ cfg = {} }) {
  const c = await pick(cfg);
  if (!c) throw new Error(`No encuentro Claude Code. ${HINT}`);
  await openConsole(c.bin, ['auth', 'login'], 'Claude Code');
}

/** Instalador oficial de Anthropic, en una ventana a la vista. Solo cuando el usuario pulsa el botón. */
export const install = () => openConsole('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', '"irm https://claude.ai/install.ps1 | iex"'], 'Instalar Claude Code');

export async function create({ cfg, tools, dir, mcp }) {
  const [c] = await Promise.all([pick(cfg), mcp.start()]);
  if (!c) throw new Error(`No encuentro Claude Code. ${HINT}`);
  const { bin } = c;
  let p;
  let turn;
  let n = 0;
  const files = [];
  const interrupt = () => {
    p.stdin.write(`${JSON.stringify({ type: 'control_request', request_id: `skydesk-${++n}`, request: { subtype: 'interrupt' } })}\n`);
    const mine = turn;
    setTimeout(() => mine?.resolve(), 4000).unref?.();
  };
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
      // Sin decirlo, estos modelos piensan con esfuerzo medio.
      args.push('--effort', (!cfg.quick && cfg.effort) || 'low');
      p = launch(bin, args, { cwd: dir, env: childEnv({ MCP_TOOL_TIMEOUT: '600000', CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC: '1', ...(cfg.quick ? { CLAUDE_CODE_DISABLE_THINKING: '1' } : {}) }) });
      const gone = () => { api.dead = true; turn?.reject(new Error(`Claude Code se cerró. ${p.log.slice(-400)}`)); };
      p.on('error', gone);
      p.on('exit', gone);
      readline.createInterface({ input: p.stdout }).on('line', (l) => {
        let m;
        try { m = JSON.parse(l); } catch { return; }
        if (!turn) return;
        if (m.type === 'stream_event') {
          const e = m.event;
          if (m.parent_tool_use_id) return;
          if (e.type === 'message_start') turn.first = true;
          if (e.type === 'content_block_start' && e.content_block?.type === 'tool_use') {
            const act = e.content_block.name === 'mcp__skydesk__act';
            if (act) turn.acts++;
            turn.block = act && turn.first ? e.index : -1; // solo se adelanta lo primero que pide: lo demás va detrás
            turn.first = false;
          }
          if (e.type === 'content_block_delta' && e.delta?.type === 'input_json_delta' && e.index === turn.block) turn.onAct?.(turn.acts, e.delta.partial_json);
          if (e.type === 'content_block_start' && e.content_block?.type === 'text' && turn.wrote) turn.onText('\n');
          if (e.type === 'content_block_delta' && e.delta?.type === 'text_delta') { turn.wrote = true; turn.onText(e.delta.text); }
        } else if (m.type === 'result') {
          if (m.is_error && !turn.signal.aborted && !turn.over) turn.reject(new Error(explain(String(m.result || (m.errors || []).join(' ') || m.subtype))));
          else turn.resolve();
        }
      });
    },
    /** Arranca el programa antes de la primera petición, para no pagar el arranque entonces. */
    warm() { if (!p) this.start(); },
    /** La petición ya está resuelta: no hace falta que el modelo añada nada. */
    finish() { if (turn) { turn.over = true; interrupt(); } },
    async run({ text, image }, h) {
      if (!p) this.start();
      const done = new Promise((resolve, reject) => { turn = { ...h, acts: 0, block: -1, resolve, reject }; });
      done.catch(() => {});
      const content = [{ type: 'text', text }];
      if (image) content.push({ type: 'image', source: { type: 'base64', media_type: 'image/jpeg', data: image.toString('base64') } });
      h.signal.addEventListener('abort', interrupt, { once: true });
      p.stdin.write(`${JSON.stringify({ type: 'user', message: { role: 'user', content }, parent_tool_use_id: null })}\n`);
      try { await done; } finally { turn = null; h.signal.removeEventListener('abort', interrupt); }
    },
    dispose() {
      killTree(p);
      for (const f of files) fs.rmSync(f, { force: true });
    },
  };
  return api;
}
