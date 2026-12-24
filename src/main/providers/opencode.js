// OpenCode v2 mediante su servidor local. Usa los proveedores que el usuario ya tenga configurados en OpenCode.
import { randomBytes } from 'node:crypto';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import { findBin, launch, killTree, childEnv, safeModel } from './proc.js';

const HINT = 'Instala OpenCode 2 (opencode.ai) y ábrelo una vez para configurarlo.';
const freePort = () => new Promise((ok, ko) => { const s = net.createServer(); s.on('error', ko); s.listen(0, '127.0.0.1', () => { const { port } = s.address(); s.close(() => ok(port)); }); });

async function serve({ cfg = {}, dir, env = {} }) {
  const bin = await findBin('opencode', cfg.bin);
  if (!bin) throw new Error(`No encuentro OpenCode. ${HINT}`);
  const port = await freePort();
  const password = randomBytes(24).toString('hex');
  const p = launch(bin, ['serve', '--hostname', '127.0.0.1', '--port', String(port)], { cwd: dir, env: childEnv({ OPENCODE_PASSWORD: password, ...env }) });
  p.stdout.on('data', (d) => { p.log = (p.log + d).slice(-3000); });
  const auth = `Basic ${Buffer.from(`opencode:${password}`).toString('base64')}`;
  const base = `http://127.0.0.1:${port}`;
  const api = async (method, route, body, signal) => {
    const r = await fetch(base + route, { method, signal, headers: { Authorization: auth, 'Content-Type': 'application/json' }, body: body ? JSON.stringify(body) : undefined });
    if (!r.ok) {
      const t = await r.text();
      let msg = t;
      try { const j = JSON.parse(t); msg = j.message || j.data?.message || t; } catch { /* texto */ }
      throw new Error(`OpenCode: ${msg.slice(0, 300) || r.status}`);
    }
    return r.status === 204 ? null : r.json();
  };
  const loc = `location[directory]=${encodeURIComponent(dir)}`;
  const until = Date.now() + 25000;
  for (;;) {
    if (p.exitCode !== null) throw new Error(`OpenCode no arrancó. ${p.log.slice(-300)}`);
    try { await api('GET', `/api/model?${loc}`, null, AbortSignal.timeout(8000)); break; } catch (e) {
      if (Date.now() > until) { killTree(p); throw e; }
      await new Promise((r) => setTimeout(r, 200));
    }
  }
  return { p, api, base, auth, loc, kill: () => killTree(p) };
}

const listModels = (r) => r.data.map((m) => ({
  id: `${m.providerID}/${m.id}`,
  name: `${m.name || m.id} · ${m.providerID}`,
  vision: (m.capabilities?.input || []).includes?.('image') ?? !!m.capabilities?.input?.image,
  tools: m.capabilities?.tools ?? true,
  free: /free$/.test(m.id) || (m.providerID === 'opencode' && /^big-pickle$/.test(m.id)),
  efforts: (m.variants || []).map((v) => v.id),
}));

export async function status(o) {
  const s = await serve(o);
  try {
    // Los catálogos se cargan en segundo plano: se espera a que la lista deje de crecer.
    let models = [];
    for (let i = 0; i < 12; i++) {
      const now = listModels(await s.api('GET', `/api/model?${s.loc}`));
      if (now.length && now.length === models.length) break;
      models = now;
      await new Promise((r) => setTimeout(r, 500));
    }
    models = models.filter((m) => m.tools !== false).sort((a, b) => (b.free - a.free) || (b.vision - a.vision) || a.id.localeCompare(b.id));
    return models.length ? { ok: true, detail: `${models.length} modelos, ${models.filter((m) => m.free).length} gratuitos`, models } : { ok: false, detail: 'OpenCode no tiene ningún modelo disponible.' };
  } finally { s.kill(); }
}

export async function create({ cfg, dir, mcp }) {
  await mcp.start();
  const home = path.join(dir, 'opencode');
  fs.mkdirSync(path.join(home, '.opencode'), { recursive: true });
  let s;
  let opening;
  let session;
  let turn;
  const interrupt = () => { const mine = turn; s.api('POST', `/api/session/${session}/interrupt`).catch(() => {}); setTimeout(() => mine?.resolve(), 4000).unref?.(); };
  const abort = new AbortController();
  const [full, variant] = safeModel(cfg.model).split('#');
  const cut = full.indexOf('/');
  const model = { providerID: full.slice(0, cut), id: full.slice(cut + 1), ...(variant || cfg.effort ? { variant: variant || cfg.effort } : {}) };

  const onEvent = (e) => {
    if (!turn || e.data?.sessionID !== session) return;
    if (e.type === 'session.text.started' && turn.wrote) turn.onText('\n');
    else if (e.type === 'session.text.delta') { turn.wrote = true; turn.onText(e.data.delta); }
    else if (e.type === 'session.execution.succeeded' || e.type === 'session.execution.interrupted') turn.resolve();
    else if (e.type === 'session.execution.failed') turn.reject(new Error(e.data.error?.message || 'El modelo falló'));
    else if (e.type === 'permission.asked') s.api('POST', `/api/session/${session}/permission/${e.data.id}/reply`, { decision: 'reject' }).catch(() => {});
  };
  const listen = async () => {
    const r = await fetch(`${s.base}/api/event`, { headers: { Authorization: s.auth }, signal: abort.signal });
    const go = (async () => {
      const dec = new TextDecoder();
      let buf = '';
      for await (const c of r.body) {
        buf += dec.decode(c, { stream: true });
        const parts = buf.split(/\r?\n\r?\n/);
        buf = parts.pop();
        for (const part of parts) {
          const data = part.split(/\r?\n/).filter((l) => l.startsWith('data:')).map((l) => l.slice(5)).join('\n');
          if (data) try { onEvent(JSON.parse(data)); } catch { /* evento ajeno */ }
        }
      }
    })();
    go.catch(() => {}).finally(() => { out.dead = true; turn?.reject(new Error('Se perdió la conexión con OpenCode')); });
  };

  const out = {
    coords: 'px',
    vision: cfg.vision !== false,
    dead: false,
    async start() {
      const deny = [{ action: '*', resource: '*', effect: 'deny' }, { action: 'skydesk_*', resource: '*', effect: 'allow' }];
      fs.writeFileSync(path.join(home, '.opencode', 'opencode.json'), JSON.stringify({
        $schema: 'https://opencode.ai/config.json',
        default_agent: 'skydesk',
        agents: { skydesk: { description: 'SkyDesk', mode: 'primary', system: this.system, permissions: deny } },
        mcp: { servers: { skydesk: { type: 'remote', url: mcp.url, oauth: false, codemode: false, headers: { Authorization: 'Bearer {env:SKYDESK_MCP_TOKEN}' }, timeout: { execution: 600000 } } } },
      }, null, 2));
      s = await serve({ cfg, dir: home, env: { SKYDESK_MCP_TOKEN: mcp.token } });
      await listen();
      if (cfg.quick) {
        const { efforts = [] } = listModels(await s.api('GET', `/api/model?${s.loc}`)).find((m) => m.id === full) || {};
        const v = ['low', 'minimal', 'none'].find((x) => efforts.includes(x));
        if (v) model.variant = v;
      }
      const r = await s.api('POST', '/api/session', { title: 'SkyDesk', agent: 'skydesk', model, location: { directory: home }, permissions: deny });
      session = (r.data || r).id;
      // Sin esta espera el primer mensaje podría salir sin las herramientas.
      for (let i = 0; i < 40; i++) {
        const m = JSON.stringify(await s.api('GET', `/api/mcp?${s.loc}`).catch(() => ''));
        if (/skydesk/.test(m) && /"connected"/.test(m)) break;
        await new Promise((k) => setTimeout(k, 150));
      }
    },
    warm() { return (opening ??= this.start().catch((e) => { opening = null; s?.kill(); throw e; })); },
    finish: () => { if (turn) interrupt(); },
    async run({ text, image }, h) {
      await this.warm();
      const done = new Promise((resolve, reject) => { turn = { ...h, resolve, reject }; });
      done.catch(() => {});
      h.signal.addEventListener('abort', interrupt, { once: true });
      try {
        await s.api('POST', `/api/session/${session}/prompt`, { text, ...(image ? { files: [{ uri: `data:image/jpeg;base64,${image.toString('base64')}`, name: 'pantalla.jpg' }] } : {}) });
        await done;
      } finally { turn = null; h.signal.removeEventListener('abort', interrupt); }
    },
    dispose() { abort.abort(); s?.kill(); fs.rmSync(path.join(home, '.opencode', 'opencode.json'), { force: true }); },
  };
  return out;
}
