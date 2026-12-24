// Localizar y lanzar los programas oficiales que ya tiene instalados el usuario.
import { spawn, execFile } from 'node:child_process';
import { promisify } from 'node:util';
import fs from 'node:fs';
import path from 'node:path';

const run = promisify(execFile);
const env = process.env;

async function where(name) {
  try {
    const { stdout } = await run('where.exe', [name], { windowsHide: true });
    return stdout.split(/\r?\n/).map((s) => s.trim()).filter((s) => /\.(exe|cmd)$/i.test(s));
  } catch { return []; }
}

const newest = (files) => files.filter((f) => fs.existsSync(f)).map((f) => [fs.statSync(f).mtimeMs, f]).sort((a, b) => b[0] - a[0]).map((x) => x[1]);

export async function findBin(name, custom) {
  if (custom) {
    if (!fs.existsSync(custom)) throw new Error(`No existe ${custom}`);
    return custom;
  }
  const found = await where(name);
  const exe = found.find((f) => /\.exe$/i.test(f));
  if (exe) return exe;
  const extra = [];
  if (name === 'codex') {
    const base = path.join(env.LOCALAPPDATA || '', 'OpenAI', 'Codex', 'bin');
    try { for (const d of fs.readdirSync(base)) extra.push(path.join(base, d, 'codex.exe')); } catch { /* no instalado */ }
  }
  extra.push(path.join(env.USERPROFILE || '', '.local', 'bin', `${name}.exe`), path.join(env.USERPROFILE || '', `.${name}`, 'bin', `${name}.exe`));
  return newest(extra)[0] || found[0] || null;
}

export function launch(bin, args, opts = {}) {
  const o = { windowsHide: true, stdio: ['pipe', 'pipe', 'pipe'], ...opts };
  // Los .cmd de npm necesitan cmd.exe; los argumentos son fijos y se validan antes.
  const p = /\.cmd$/i.test(bin) ? spawn([bin, ...args].map((a) => `"${a}"`).join(' '), { ...o, shell: true }) : spawn(bin, args, o);
  p.stdin?.on('error', () => {});
  p.log = '';
  p.stderr?.on('data', (d) => { p.log = (p.log + d).slice(-3000); });
  return p;
}

/** Abre una consola a la vista con el programa oficial y espera a que se cierre. SkyDesk no lee nada de ella. */
export function openConsole(bin, args, title) {
  return new Promise((resolve, reject) => {
    const p = spawn(`start "${title}" /wait cmd /d /c ""${bin}" ${args.join(' ')}"`, { shell: true, windowsHide: true, stdio: 'ignore', env: childEnv() });
    p.on('error', reject);
    p.on('exit', resolve);
  });
}

export function killTree(p) {
  if (!p || p.exitCode !== null || !p.pid) return;
  execFile('taskkill.exe', ['/pid', String(p.pid), '/T', '/F'], { windowsHide: true }, () => {});
}

/** Entorno para los programas hijos, sin claves que cambien la forma de pago del usuario. */
export function childEnv(extra = {}) {
  const e = { ...env };
  for (const k of Object.keys(e)) if (/^(ANTHROPIC_|CLAUDE|OPENAI_API_KEY|CODEX_|ELECTRON_|OPENCODE)/i.test(k) && k !== 'CLAUDE_CONFIG_DIR' && k !== 'CLAUDE_CODE_OAUTH_TOKEN' && k !== 'CLAUDE_CODE_GIT_BASH_PATH' && k !== 'CODEX_HOME') delete e[k];
  return { ...e, ...extra };
}

export const safeModel = (m) => {
  if (!/^[\w.:/@~#-]{1,120}$/.test(m || '')) throw new Error('Elige un modelo en Ajustes');
  return m;
};
