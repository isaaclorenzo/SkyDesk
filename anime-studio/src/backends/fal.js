// fal.ai: cola con direcciones propias para consultar y recoger. Clave en FAL_KEY.
import fs from 'node:fs';
import path from 'node:path';
import { request, mime } from './http.js';

export const id = 'fal', key = 'FAL_KEY', paid = true;
const auth = (env) => { if (!env.FAL_KEY) throw new Error('Falta la clave de fal: define FAL_KEY'); return { Authorization: `Key ${env.FAL_KEY}` }; };
const host = (env) => env.FAL_QUEUE_URL || 'https://queue.fal.run', rest = (env) => env.FAL_REST_URL || 'https://rest.fal.ai';

/** Sube una imagen y devuelve su dirección pública. */
export async function upload(file, env) {
  const type = mime(file);
  const { upload_url: put, file_url: url } = await (await request(`${rest(env)}/storage/upload/initiate?storage_type=fal-cdn-v3`, { headers: auth(env), body: { content_type: type, file_name: path.basename(file) } }, 'fal')).json();
  await request(put, { method: 'PUT', raw: fs.readFileSync(file), headers: { 'Content-Type': type }, timeout: 300000 }, 'fal');
  return url;
}
export async function send(endpoint, input, env) {
  const j = await (await request(`${host(env)}/${endpoint}`, { headers: auth(env), body: input }, 'fal')).json();
  return { id: j.request_id, status: j.status_url, result: j.response_url, cancel: j.cancel_url };
}
export async function check(job, env) {
  const s = await (await request(job.status, { headers: auth(env) }, 'fal')).json();
  if (s.error) return { status: 'fallida', error: String(s.error.message || s.error) };
  if (s.status !== 'COMPLETED') return { status: 'enviada', queue: s.queue_position };
  const r = await (await request(job.result, { headers: auth(env) }, 'fal')).json();
  const url = r.video?.url || r.videos?.[0]?.url || r.image?.url || r.images?.[0]?.url;
  return url ? { status: 'hecha', url } : { status: 'fallida', error: 'fal ha terminado sin devolver ningún archivo' };
}
