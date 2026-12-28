// Replicate: predicciones que se consultan hasta que terminan. Clave en REPLICATE_API_TOKEN.
import fs from 'node:fs';
import { request, mime } from './http.js';

export const id = 'replicate', key = 'REPLICATE_API_TOKEN', paid = true;
const auth = (env) => { if (!env.REPLICATE_API_TOKEN) throw new Error('Falta la clave de Replicate: define REPLICATE_API_TOKEN'); return { Authorization: `Bearer ${env.REPLICATE_API_TOKEN}` }; };
const host = (env) => env.REPLICATE_URL || 'https://api.replicate.com';

/** Su documentación solo admite direcciones públicas o archivos pequeños incrustados. */
export async function upload(file) {
  const b = fs.readFileSync(file);
  if (b.length > 256 * 1024) throw new Error(`${file} pesa ${Math.round(b.length / 1024)} KB y Replicate solo admite incrustar hasta 256: usa una dirección pública (anime imagen <nombre> https://…) o un JPEG más ligero`);
  return `data:${mime(file)};base64,${b.toString('base64')}`;
}
export async function send(endpoint, input, env) {
  const j = await (await request(`${host(env)}/v1/models/${endpoint}/predictions`, { headers: auth(env), body: { input } }, 'Replicate')).json();
  return { id: j.id, status: j.urls.get, cancel: j.urls.cancel };
}
export async function check(job, env) {
  const j = await (await request(job.status, { headers: auth(env) }, 'Replicate')).json();
  if (['failed', 'canceled', 'aborted'].includes(j.status)) return { status: 'fallida', error: String(j.error || j.status) };
  if (j.status !== 'succeeded') return { status: 'enviada' };
  const o = j.output, url = typeof o === 'string' ? o : Array.isArray(o) ? o.at(-1) : o?.video || o?.url;
  return typeof url === 'string' ? { status: 'hecha', url, headers: new URL(url).host.endsWith('replicate.com') ? auth(env) : {} } : { status: 'fallida', error: 'Replicate ha terminado sin devolver ningún archivo' };
}
