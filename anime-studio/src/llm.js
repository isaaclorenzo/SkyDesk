// Quién escribe el guion: tu Claude Code, el SDK oficial de Anthropic si está instalado, o cualquier servidor compatible con OpenAI.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { request } from './backends/http.js';

const MODEL = 'claude-opus-5-6';
const parse = (t) => {
  const a = t.indexOf('{'), b = t.lastIndexOf('}');
  try { return JSON.parse(t.slice(a, b + 1)); } catch { throw new Error('El guionista no ha devuelto un guion legible. Prueba otra vez'); }
};

export function pickWriter(env = process.env) {
  if (env.ANIME_LLM) return env.ANIME_LLM;
  if (env.ANIME_LLM_URL) return 'compatible';
  return env.ANTHROPIC_API_KEY || env.ANTHROPIC_AUTH_TOKEN ? 'anthropic' : 'claude';
}

/** messages: [{role, content}] → objeto que cumple el esquema (el director lo vuelve a comprobar todo). */
export async function writeJson({ system, messages, schema, env = process.env, signal }) {
  const who = pickWriter(env);
  if (who === 'claude') return cli({ system, messages, env, signal });
  if (who === 'anthropic') return sdk({ system, messages, schema, env, signal });
  if (who === 'compatible') return compatible({ system, messages, schema, env, signal });
  throw new Error(`ANIME_LLM=${who} no existe. Vale claude, anthropic o compatible`);
}

/** El Claude Code del usuario, sin herramientas ni acceso a archivos: solo escribe. */
async function cli({ system, messages, env, signal }) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'anime-')), sys = path.join(dir, 'director.txt');
  fs.writeFileSync(sys, system);
  const win = process.platform === 'win32', bin = env.CLAUDE_BIN || 'claude';
  const args = ['-p', '--output-format', 'json', '--model', env.ANIME_LLM_MODEL || MODEL, '--system-prompt-file', sys, '--tools', '', '--setting-sources', '', '--strict-mcp-config', '--no-session-persistence', '--effort', env.ANIME_LLM_EFFORT || 'medium'];
  try {
    const out = await new Promise((ok, bad) => {
      const p = win ? spawn([bin, ...args].map((a) => `"${a}"`).join(' '), { shell: true, cwd: dir, env, signal, windowsHide: true }) : spawn(bin, args, { cwd: dir, env, signal });
      let o = '', e = '';
      p.stdout.on('data', (d) => (o += d)); p.stderr.on('data', (d) => (e += d)); p.stdin.on('error', () => {});
      p.on('error', (x) => bad(x.code === 'ENOENT' ? new Error('No encuentro Claude Code (claude.com/claude-code). También puedes usar ANTHROPIC_API_KEY o ANIME_LLM_URL') : x));
      p.on('close', (c) => (c && !o ? bad(new Error(`Claude Code: ${e.trim().slice(-300) || `código ${c}`}`)) : ok(o)));
      p.stdin.end(messages.map((m) => (m.role === 'user' ? m.content : `<tu_respuesta_anterior>\n${m.content}\n</tu_respuesta_anterior>`)).join('\n\n'));
    });
    const j = JSON.parse(out);
    if (j.is_error) throw new Error(`Claude Code: ${String(j.result || j.subtype).slice(0, 300)}`);
    return parse(j.result);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
}

/** SDK oficial, opcional: npm i @anthropic-ai/sdk. */
async function sdk({ system, messages, schema, env, signal }) {
  let Anthropic, helper;
  try { ({ default: Anthropic } = await import('@anthropic-ai/sdk')); ({ jsonSchemaOutputFormat: helper } = await import('@anthropic-ai/sdk/helpers/json-schema')); } catch { throw new Error('Para usar la API de Anthropic instala su SDK: npm i @anthropic-ai/sdk'); }
  const client = new Anthropic();
  for (let i = 0; ; i++) {
    const r = await client.beta.messages.stream({ model: env.ANIME_LLM_MODEL || MODEL, max_tokens: 64000, betas: ['server-side-fallback-2026-07-01'], fallbacks: 'default', system, messages, output_config: { effort: env.ANIME_LLM_EFFORT || 'medium', format: helper(schema) } }, { signal }).finalMessage();
    if (r.stop_reason === 'schema_enforcement_failed' && !i) continue;
    if (r.stop_reason === 'refusal') throw new Error(`Claude no puede escribir esto${r.stop_details?.explanation ? `: ${r.stop_details.explanation}` : ''}`);
    if (r.stop_reason !== 'end_turn') throw new Error(`El guion ha llegado incompleto (${r.stop_reason})`);
    return parse(r.content.filter((b) => b.type === 'text').at(-1)?.text || '');
  }
}

/** Ollama, LM Studio, OpenRouter… cualquier servidor con /chat/completions. */
async function compatible({ system, messages, schema, env, signal }) {
  if (!env.ANIME_LLM_URL || !env.ANIME_LLM_MODEL) throw new Error('Define ANIME_LLM_URL (…/v1) y ANIME_LLM_MODEL');
  const r = await request(`${env.ANIME_LLM_URL.replace(/\/$/, '')}/chat/completions`, { signal, timeout: 600000, headers: env.ANIME_LLM_KEY ? { Authorization: `Bearer ${env.ANIME_LLM_KEY}` } : {}, body: { model: env.ANIME_LLM_MODEL, messages: [{ role: 'system', content: `${system}\n\nReply with one JSON object that follows this JSON Schema:\n${JSON.stringify(schema)}` }, ...messages], response_format: { type: 'json_object' } } }, 'El guionista');
  const j = await r.json();
  return parse(j.choices?.[0]?.message?.content || '');
}
