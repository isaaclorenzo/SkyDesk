// Localizar y lanzar los programas oficiales que ya tiene instalados el usuario.
import { spawn, execFile } from 'node:child_process';
import { promisify } from 'node:util';
import fs from 'node:fs';
import path from 'node:path';

const run = promisify(execFile);
const env = process.env;
const ls = (d) => { try { return fs.readdirSync(d); } catch { return []; } };
const isFile = (f) => {
  try { return fs.statSync(f).isFile(); } catch {
    // Los atajos de WindowsApps no se dejan abrir, pero sí se pueden ejecutar.
    try { return /WindowsApps/i.test(f) && !!fs.lstatSync(f); } catch { return false; }
  }
};
const age = (f) => { try { return fs.statSync(f).mtimeMs; } catch { return 0; } };
const newest = (files) => files.filter(isFile).sort((a, b) => age(b) - age(a));

/** El PATH guardado en Windows. El del proceso es el de cuando se inició sesión: no incluye lo que se instaló después. */
async function savedPath() {
  const read = async (key) => {
    try {
      const { stdout } = await run('reg.exe', ['query', key, '/v', 'Path'], { windowsHide: true, timeout: 5000 });
      return /REG_(?:EXPAND_)?SZ\s+(.*)/.exec(stdout)?.[1].trim() || '';
    } catch { return ''; }
  };
  const all = await Promise.all([read('HKCU\\Environment'), read('HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment')]);
  return all.join(';').replace(/%([^%;]+)%/g, (m, k) => env[k] || env[k.toUpperCase()] || m);
}

// La app de escritorio de Claude también se llama Claude.exe y a veces se cuela en el PATH: abrirla no sirve de nada aquí.
const IMPOSTOR = { claude: /[\\/](WindowsApps|AnthropicClaude)[\\/]/i };

/** Un .cmd de npm que solo llama a un .exe se sustituye por ese .exe: arranca antes y se cierra mejor. */
function unwrap(file) {
  if (!/\.cmd$/i.test(file)) return file;
  try {
    const rel = /"%(?:~dp0|dp0%)\\?([^"%]+\.exe)"/i.exec(fs.readFileSync(file, 'utf8'))?.[1];
    const exe = rel && path.join(path.dirname(file), ...rel.split('\\'));
    return exe && !/node\.exe$/i.test(exe) && isFile(exe) ? exe : file;
  } catch { return file; }
}

/** Sitios donde los instaladores dejan cada programa, además del PATH. Lo más fiable va primero. */
export function places(name, e = env) {
  const home = e.USERPROFILE || '';
  const local = e.LOCALAPPDATA || path.join(home, 'AppData', 'Local');
  const roaming = e.APPDATA || path.join(home, 'AppData', 'Roaming');
  const both = (d) => [path.join(d, `${name}.exe`), path.join(d, `${name}.cmd`)];
  const out = [
    path.join(home, '.local', 'bin', `${name}.exe`),
    path.join(home, `.${name}`, 'bin', `${name}.exe`),
    ...[path.join(local, 'Microsoft', 'WinGet', 'Links'), path.join(roaming, 'npm'), e.PNPM_HOME || path.join(local, 'pnpm'), path.join(home, '.bun', 'bin'), path.join(home, 'scoop', 'shims'), path.join(local, 'Volta', 'bin'), path.join(e.ProgramFiles || 'C:\\Program Files', 'nodejs'), e.NVM_SYMLINK].filter(Boolean).flatMap(both),
  ];
  const pkgs = path.join(local, 'Microsoft', 'WinGet', 'Packages');
  if (name === 'codex') {
    const base = path.join(local, 'OpenAI', 'Codex', 'bin');
    out.push(...newest(ls(base).map((d) => path.join(base, d, 'codex.exe'))));
  }
  if (name === 'claude') {
    out.push(path.join(home, '.claude', 'local', 'claude.cmd'), path.join(home, '.claude', 'local', 'node_modules', '.bin', 'claude.cmd'));
    out.push(...ls(pkgs).filter((d) => /^Anthropic\.ClaudeCode/i.test(d)).map((d) => path.join(pkgs, d, 'claude.exe')));
    // La app de escritorio y las extensiones de los editores llevan su propia copia de Claude Code.
    const store = path.join(local, 'Packages');
    const roots = [path.join(roaming, 'Claude', 'claude-code'), ...ls(store).filter((d) => /^(Anthropic\.)?Claude_/i.test(d)).map((d) => path.join(store, d, 'LocalCache', 'Roaming', 'Claude', 'claude-code'))];
    out.push(...newest(roots.flatMap((r) => ls(r).map((v) => path.join(r, v, 'claude.exe')))));
    const exts = ['.vscode', '.vscode-insiders', '.cursor', '.windsurf'].map((d) => path.join(home, d, 'extensions'));
    out.push(...newest(exts.flatMap((x) => ls(x).filter((d) => /^anthropic\.claude-code-/i.test(d)).map((d) => path.join(x, d, 'resources', 'native-binary', 'claude.exe')))));
  }
  return out;
}

/** Todas las copias utilizables del programa, sin repetir y en orden de preferencia. */
export async function findAll(name, custom, { e = env, saved = savedPath } = {}) {
  const dirs = `${e.PATH || e.Path || ''};${await saved()}`.split(';').map((d) => d.trim().replace(/^"|"$/g, '')).filter(Boolean);
  const inPath = (ext) => dirs.map((d) => path.join(d, `${name}${ext}`));
  const list = [...inPath('.exe'), ...places(name, e).filter((f) => /\.exe$/i.test(f)), ...inPath('.cmd'), ...places(name, e)];
  const seen = new Set();
  return [custom, ...list].filter((f) => f && isFile(f) && (f === custom || !IMPOSTOR[name]?.test(f))).map(unwrap).filter((f) => {
    const k = f.toLowerCase();
    return !seen.has(k) && seen.add(k);
  });
}

export const findBin = async (name, custom) => (await findAll(name, custom))[0] || null;

/** Ejecuta un programa y devuelve lo que escribe, aunque termine con error. */
export function output(bin, args, timeout = 30000) {
  const cmd = /\.cmd$/i.test(bin);
  return new Promise((r) => {
    const p = execFile(cmd ? `"${bin}"` : bin, args, { windowsHide: true, timeout, env: childEnv(), shell: cmd }, (_e, so) => r(so || ''));
    p.stdin?.end(); // que nunca se quede esperando a que alguien escriba
  });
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
    const p = spawn(/powershell/i.test(bin) ? `start "${title}" /wait ${bin} ${args.join(' ')}` : `start "${title}" /wait cmd /d /c ""${bin}" ${args.join(' ')}"`, { shell: true, windowsHide: true, stdio: 'ignore', env: childEnv() });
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
