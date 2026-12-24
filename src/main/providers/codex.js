// Plan de ChatGPT mediante el app-server oficial de Codex. SkyDesk nunca ve las credenciales.
import readline from 'node:readline';
import { findBin, launch, killTree, childEnv, safeModel } from './proc.js';

class AppServer {
  constructor(bin, cwd) {
    this.p = launch(bin, ['app-server'], { cwd, env: childEnv() });
    this.wait = new Map();
    this.n = 0;
    this.onNote = () => {};
    this.onRequest = async () => ({ decision: 'decline' });
    const fail = (e) => { this.dead = true; for (const w of this.wait.values()) w.reject(e); this.wait.clear(); this.onExit?.(e); };
    this.p.on('error', fail);
    this.p.on('exit', () => fail(new Error(`Codex se cerró. ${this.p.log.slice(-300)}`)));
    readline.createInterface({ input: this.p.stdout }).on('line', (l) => {
      let m;
      try { m = JSON.parse(l); } catch { return; }
      if (m.method && m.id !== undefined) {
        this.onRequest(m.method, m.params).then((result) => this.write({ id: m.id, result }), (e) => this.write({ id: m.id, error: { code: -32000, message: e.message } }));
      } else if (m.method) this.onNote(m.method, m.params || {});
      else {
        const w = this.wait.get(m.id);
        this.wait.delete(m.id);
        if (m.error) w?.reject(new Error(m.error.message)); else w?.resolve(m.result);
      }
    });
  }

  write(m) { if (!this.dead) this.p.stdin.write(`${JSON.stringify(m)}\n`); }

  request(method, params = {}, ms = 30000) {
    if (this.dead) return Promise.reject(new Error('Codex no está en marcha'));
    const id = ++this.n;
    return new Promise((resolve, reject) => {
      const t = setTimeout(() => { this.wait.delete(id); reject(new Error(`Codex no respondió a ${method}`)); }, ms);
      this.wait.set(id, { resolve: (v) => { clearTimeout(t); resolve(v); }, reject: (e) => { clearTimeout(t); reject(e); } });
      this.write({ id, method, params });
    });
  }

  async init() {
    await this.request('initialize', { clientInfo: { name: 'skydesk', title: 'SkyDesk', version: '0.1.0' }, capabilities: { experimentalApi: true, requestAttestation: false } });
    this.write({ method: 'initialized' });
  }

  kill() { killTree(this.p); }
}

const HINT = 'Instala la app de ChatGPT o Codex (npm install -g @openai/codex).';

async function connect({ cfg = {}, dir }) {
  const bin = await findBin('codex', cfg.bin);
  if (!bin) throw new Error(`No encuentro Codex. ${HINT}`);
  const s = new AppServer(bin, dir);
  try { await s.init(); } catch (e) { s.kill(); throw e; }
  return s;
}

export async function status(o) {
  const s = await connect(o);
  try {
    const { account, requiresOpenaiAuth } = await s.request('account/read', {});
    if (!account && requiresOpenaiAuth !== false) return { ok: false, login: true, detail: 'Codex está instalado, pero sin sesión. Pulsa «Iniciar sesión»: se abre la página de ChatGPT en tu navegador.' };
    const r = await s.request('model/list', { limit: 100, includeHidden: false });
    return {
      ok: true,
      detail: account?.type === 'chatgpt' ? `Plan ${account.planType}` : 'Clave de API de OpenAI',
      models: r.data.map((m) => ({ id: m.id, name: m.displayName, vision: (m.inputModalities || []).includes('image'), efforts: (m.supportedReasoningEfforts || []).map((e) => e.reasoningEffort), fast: (m.serviceTiers || []).some((t) => t.id === 'priority') })),
    };
  } finally { s.kill(); }
}

/** El propio Codex abre la página de ChatGPT y guarda la sesión. */
export async function login({ cfg, dir, open }) {
  const s = await connect({ cfg, dir });
  let t;
  try {
    const done = new Promise((resolve, reject) => {
      s.onNote = (method, p) => { if (method === 'account/login/completed') { if (p.success) resolve(); else reject(new Error(p.error || 'No se completó el inicio de sesión')); } };
      s.onExit = reject;
      t = setTimeout(() => reject(new Error('Se agotó el tiempo para iniciar sesión')), 300000);
    });
    done.catch(() => {});
    const r = await s.request('account/login/start', { type: 'chatgpt' });
    await open(r.authUrl);
    await done;
  } finally { clearTimeout(t); s.kill(); }
}

// Con los modelos GPT-6, Codex mete las herramientas dentro de un intérprete de JavaScript y añade subagentes, habilidades y
// miles de palabras de instrucciones. Aquí solo estorban: el modelo debe llamar a act directamente.
const LEAN = {
  'agents.enabled': false, 'skills.include_instructions': false, 'features.multi_agent': false, 'features.goals': false, 'features.sleep_tool': false,
  'features.apps': false, 'features.plugins': false, 'features.hooks': false, 'features.code_mode.direct_only_tool_namespaces': ['functions'],
};

export async function create({ cfg, tools, dir }) {
  const s = await connect({ cfg, dir });
  const off = { web_search: 'disabled', model_verbosity: 'low' };
  try {
    const c = await s.request('config/read', { includeLayers: false });
    for (const name of Object.keys(c.config?.mcp_servers || {})) if (/^[\w-]+$/.test(name)) off[`mcp_servers.${name}.enabled`] = false;
  } catch { /* versión sin config/read */ }
  let thread;
  let opening;
  let turn;
  const interrupt = () => s.request('turn/interrupt', { threadId: thread, turnId: turn?.id }).catch(() => {});
  s.onNote = (method, p) => {
    if (!turn || (p.threadId && p.threadId !== thread)) return;
    if (method === 'item/agentMessage/delta') turn.onText(p.delta);
    else if (method === 'item/started' && p.item?.type === 'agentMessage' && turn.wrote) turn.onText('\n');
    else if (method === 'turn/completed') {
      if (p.turn.status === 'failed') turn.reject(new Error(p.turn.error?.message || 'El modelo falló'));
      else turn.resolve();
    }
    if (method === 'item/agentMessage/delta') turn.wrote = true;
  };
  s.onExit = (e) => turn?.reject(e);
  s.onRequest = async (method, p) => {
    if (method !== 'item/tool/call') return { decision: 'decline' }; // SkyDesk no concede órdenes de consola ni cambios de archivos
    const r = turn ? await turn.callTool(p.tool, p.arguments) : { text: 'Detenido', isError: true };
    const contentItems = [{ type: 'inputText', text: r.text }];
    if (r.image) contentItems.push({ type: 'inputImage', imageUrl: `data:image/jpeg;base64,${r.image.toString('base64')}` });
    return { contentItems, success: !r.isError };
  };
  return {
    coords: 'px',
    vision: cfg.vision !== false,
    get dead() { return s.dead; },
    /** Deja la conversación abierta antes de la primera petición, para no pagar el arranque entonces. */
    warm() {
      const start = (more, config) => s.request('thread/start', {
        model: safeModel(cfg.model), cwd: dir, approvalPolicy: 'never', sandbox: 'read-only', baseInstructions: this.system, ephemeral: true,
        environments: [], config, serviceTier: cfg.fast ? 'priority' : null, ...more,
        dynamicTools: tools.map((t) => ({ type: 'function', name: t.name, description: t.description, inputSchema: t.parameters })),
      });
      // Una versión de Codex que no conozca estas opciones se usa como antes.
      return (opening ??= start({ isolatedDynamicTools: true, developerInstructions: 'Usa directamente las herramientas de SkyDesk.' }, { ...off, ...LEAN })
        .catch(() => start({}, off))
        .then((r) => { thread = r.thread.id; }, (e) => { opening = null; throw e; }));
    },
    async run({ text, image }, h) {
      await this.warm();
      const done = new Promise((resolve, reject) => { turn = { ...h, resolve, reject }; });
      done.catch(() => {});
      const input = [{ type: 'text', text, text_elements: [] }];
      if (image) input.push({ type: 'image', url: `data:image/jpeg;base64,${image.toString('base64')}` });
      try {
        const r = await s.request('turn/start', { threadId: thread, input, effort: (!cfg.quick && cfg.effort) || 'low', summary: 'none' });
        if (turn) turn.id = r.turn.id;
        if (h.signal.aborted) interrupt();
        h.signal.addEventListener('abort', interrupt, { once: true });
        await done;
      } finally { turn = null; h.signal.removeEventListener('abort', interrupt); }
    },
    /** La petición ya está resuelta: no hace falta que el modelo añada nada. */
    finish: () => { if (turn?.id) interrupt(); },
    /** Corrige al modelo mientras piensa, sin esperar a que acabe. */
    async steer(text) {
      if (!turn?.id) return false;
      await s.request('turn/steer', { threadId: thread, expectedTurnId: turn.id, input: [{ type: 'text', text, text_elements: [] }] }, 4000);
      return true;
    },
    dispose: () => s.kill(),
  };
}
