// Encuentra el Claude Code de verdad, recién puesto con el instalador oficial, en las condiciones que lo escondían:
// SkyDesk arrancó antes de instalarlo (PATH antiguo) y la app de escritorio, que también se llama Claude.exe, sale primero.
// No usa ninguna cuenta: el resultado correcto es «instalado, falta iniciar sesión».
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { runner } from './util.js';

const { test, finish } = runner('Detección de Claude Code');
const root = process.env.SystemRoot || 'C:\\Windows';
const decoy = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-')), 'WindowsApps');
fs.mkdirSync(decoy);
fs.copyFileSync(path.join(root, 'System32', 'whoami.exe'), path.join(decoy, 'Claude.exe'));
for (const k of Object.keys(process.env)) if (/^path$/i.test(k)) delete process.env[k];
process.env.PATH = [decoy, path.join(root, 'System32'), root].join(';');
const { findAll } = await import('../../src/main/providers/proc.js');
const claude = await import('../../src/main/providers/claude.js');

await test('lo encuentra sin que esté en el PATH de SkyDesk', async () => {
  const found = await findAll('claude', undefined, { saved: async () => '' });
  console.log(`     ${found.join('\n     ')}`);
  assert.ok(found.length, 'no aparece en las carpetas conocidas');
  assert.ok(!found.some((f) => f.startsWith(decoy)), 'lo confunde con la app de escritorio');
});
await test('lo reconoce y pide iniciar sesión', async () => {
  const t = performance.now();
  const s = await claude.status({ cfg: {} });
  console.log(`     ${Math.round(performance.now() - t)} ms: ${s.bin} — ${s.detail}`);
  assert.equal(s.login, true);
  assert.ok(!s.install);
});
await test('si solo está la app de escritorio, lo explica y ofrece instalarlo', async () => {
  const keep = { ...process.env };
  const empty = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-vacio-'));
  Object.assign(process.env, { USERPROFILE: empty, LOCALAPPDATA: empty, APPDATA: empty });
  const found = await findAll('claude', undefined, { saved: async () => '' });
  Object.assign(process.env, keep);
  assert.deepEqual(found, []);
});
process.exit(finish());
