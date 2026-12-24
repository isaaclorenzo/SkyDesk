import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { findAll } from '../../src/main/providers/proc.js';

/** Un usuario de Windows de mentira, con los archivos que se digan. */
function pc(...files) {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'skydesk-pc-'));
  const at = (f) => path.join(home, ...f.split('/'));
  for (const f of files) { fs.mkdirSync(path.dirname(at(f)), { recursive: true }); fs.writeFileSync(at(f), 'x'); }
  const e = { USERPROFILE: home, LOCALAPPDATA: at('AppData/Local'), APPDATA: at('AppData/Roaming'), ProgramFiles: at('Archivos') };
  const find = async (PATH = '', saved = '', name = 'claude') => (await findAll(name, undefined, { e: { ...e, PATH }, saved: async () => saved })).map((f) => path.relative(home, f).split(path.sep).join('/'));
  return { at, find, e };
}
test('Claude Code: se encuentra aunque no esté en el PATH, lo instale quien lo instale', async () => {
  for (const f of ['.local/bin/claude.exe', 'AppData/Roaming/npm/claude.cmd', 'AppData/Local/Microsoft/WinGet/Links/claude.exe', 'AppData/Local/Microsoft/WinGet/Packages/Anthropic.ClaudeCode_x/claude.exe', '.bun/bin/claude.exe', 'AppData/Roaming/Claude/claude-code/2.1.0/claude.exe', 'AppData/Local/Packages/Claude_pzs/LocalCache/Roaming/Claude/claude-code/2.1.0/claude.exe', '.vscode/extensions/anthropic.claude-code-2.1.0-win32-x64/resources/native-binary/claude.exe']) assert.deepEqual(await pc(f).find(), [f]);
  assert.deepEqual(await pc().find(), []);
});
test('Claude Code: la app de escritorio no se confunde con él, aunque salga antes en el PATH', async () => {
  const p = pc('AppData/Local/Microsoft/WindowsApps/Claude.exe', 'AppData/Local/Microsoft/WindowsApps/claude.exe', 'AppData/Local/AnthropicClaude/claude.exe', '.local/bin/claude.exe');
  assert.deepEqual(await p.find([p.at('AppData/Local/Microsoft/WindowsApps'), p.at('AppData/Local/AnthropicClaude')].join(';')), ['.local/bin/claude.exe']);
});
test('se mira el PATH guardado en Windows, no solo el de cuando se inició sesión', async () => {
  const p = pc('raro/claude.exe');
  assert.deepEqual(await p.find('', p.at('raro')), ['raro/claude.exe']);
});
test('un atajo de npm se sustituye por el programa al que llama, y no se repite', async () => {
  const p = pc('AppData/Roaming/npm/claude.cmd', 'AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/bin/claude.exe');
  fs.writeFileSync(p.at('AppData/Roaming/npm/claude.cmd'), '@ECHO off\r\n"%dp0%\\node_modules\\@anthropic-ai\\claude-code\\bin\\claude.exe"   %*\r\n');
  assert.deepEqual(await p.find(p.at('AppData/Roaming/npm')), ['AppData/Roaming/npm/node_modules/@anthropic-ai/claude-code/bin/claude.exe']);
});
test('el archivo que elige el usuario va primero, se llame como se llame', async () => {
  const p = pc('.local/bin/claude.exe', 'mio/otro.exe');
  assert.equal((await findAll('claude', p.at('mio/otro.exe'), { e: p.e, saved: async () => '' }))[0], p.at('mio/otro.exe'));
});
