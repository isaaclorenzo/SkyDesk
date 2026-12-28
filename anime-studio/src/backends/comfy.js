// ComfyUI en tu propio equipo: el flujo se exporta en formato API con «{prompt}», «{start}»… donde toque.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { request, mime } from './http.js';

export const id = 'comfy', key = null, paid = false;
const host = (env) => (env.COMFYUI_URL || 'http://127.0.0.1:8188').replace(/\/$/, '');

export async function upload(file, env) {
  const f = new FormData();
  f.append('image', new Blob([fs.readFileSync(file)], { type: mime(file) }), path.basename(file));
  f.append('overwrite', 'true');
  const j = await (await request(`${host(env)}/upload/image`, { method: 'POST', raw: f }, 'ComfyUI')).json();
  return j.subfolder ? `${j.subfolder}/${j.name}` : j.name;
}
export async function send(_, workflow, env) {
  const j = await (await request(`${host(env)}/prompt`, { body: { prompt: workflow, client_id: crypto.randomUUID() } }, 'ComfyUI')).json();
  if (Object.keys(j.node_errors || {}).length) throw new Error(`ComfyUI no acepta el flujo: ${JSON.stringify(j.node_errors).slice(0, 300)}`);
  return { id: j.prompt_id };
}
export async function check(job, env) {
  const h = (await (await request(`${host(env)}/history/${job.id}`, {}, 'ComfyUI')).json())[job.id];
  if (!h) return { status: 'enviada' };
  if (h.status?.status_str === 'error') return { status: 'fallida', error: JSON.stringify(h.status.messages?.at(-1) || 'ComfyUI ha fallado').slice(0, 300) };
  const files = Object.values(h.outputs || {}).flatMap((o) => Object.values(o).filter(Array.isArray).flat()).filter((f) => f?.filename);
  const f = files.find((x) => /\.(mp4|webm|mov|mkv)$/i.test(x.filename)) || files.find((x) => x.type === 'output') || files[0];
  if (!f) return { status: 'fallida', error: 'El flujo no guarda ningún archivo: añade un nodo que guarde el vídeo' };
  return { status: 'hecha', url: `${host(env)}/view?${new URLSearchParams({ filename: f.filename, subfolder: f.subfolder || '', type: f.type || 'output' })}`, name: f.filename };
}
