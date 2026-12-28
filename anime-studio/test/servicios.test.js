import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { Project } from '../src/project.js';
import { ffmpeg } from '../src/media/ff.js';
import { videoRequests } from '../src/backends/higgsfield.js';
import { writeJson, pickWriter } from '../src/llm.js';
import { request } from '../src/backends/http.js';
import { faro, temp, fake, png } from './ayuda.js';

const clip = async (dir, s = 13) => { const f = path.join(dir, 'clip.mp4'); await ffmpeg(['-y', '-f', 'lavfi', '-i', `testsrc2=s=320x180:r=24:d=${s}`, '-f', 'lavfi', '-i', `sine=d=${s}`, '-shortest', '-c:v', 'libx264', '-preset', 'ultrafast', '-pix_fmt', 'yuv420p', f]); return fs.readFileSync(f); };
/** Proyecto con una sola escena y un modelo propio conectado al servicio que se prueba. */
function set(t, via, env, more = {}) {
  const dir = path.join(temp(t), 'obra'), d = faro(); d.scenes.length = 1; d.settings = { ...d.settings, model: 'mio', designs: false, ...more };
  Project.create(dir, d); const p = new Project(dir, { env });
  p.addModel('mio', { name: 'Mío', dialect: 'generico', dur: { min: 3, max: 15 }, aspects: ['16:9'], res: ['720p', '1080p'], start: true, audio: true, cuts: 'paced', maxShots: 6, minShot: 1, opening: ['start'], via });
  const f = path.join(dir, 'x.png'); fs.writeFileSync(f, png); for (const x of p.compile().pictures) p.setImage(x.id, { file: f });
  return p;
}

test('fal: sube la imagen, pide confirmación, envía una sola vez y recoge', async (t) => {
  const dir = temp(t), video = await clip(dir); let asked = 0;
  const s = await fake(t, (r, me) => {
    if (r.url.startsWith('/storage')) return { upload_url: `${me}/put`, file_url: 'https://cdn.example/clave.png' };
    if (r.url === '/put') return {}; if (r.url === '/casa/modelo') return { request_id: 'r1', status_url: `${me}/estado`, response_url: `${me}/fin`, cancel_url: `${me}/no` };
    if (r.url === '/estado') return { status: asked++ ? 'COMPLETED' : 'IN_QUEUE', queue_position: 2 }; if (r.url === '/fin') return { video: { url: `${me}/v.mp4` } }; if (r.url === '/v.mp4') return video;
  });
  const p = set(t, { backend: 'fal', endpoint: 'casa/modelo', input: { prompt: '{prompt}', image_url: '{start}', duration: '{duration|texto}', resolution: '{resolution}', nada: '{end}' } }, { FAL_KEY: 'clave-de-prueba', FAL_QUEUE_URL: s.url, FAL_REST_URL: s.url });
  const ask = await p.sendTakes(); assert.equal(ask.confirm, true); assert.equal(s.log.length, 0, 'sin permiso no sale nada');
  const r = await p.sendTakes([], { yes: true }); assert.equal(r.sent.length, 1);
  const put = s.log.find((x) => x.url === '/put'), sent = s.log.filter((x) => x.url === '/casa/modelo');
  assert.deepEqual(put.raw, png); assert.equal(put.headers.authorization, undefined, 'la clave no viaja al almacén'); assert.equal(sent.length, 1); assert.equal(sent[0].headers.authorization, 'Key clave-de-prueba');
  assert.equal(sent[0].body.image_url, 'https://cdn.example/clave.png'); assert.equal(typeof sent[0].body.duration, 'string'); assert.ok(!('nada' in sent[0].body));
  assert.equal((await p.poll()).open, 1); const got = await p.poll(); assert.equal(got.open, 0); assert.equal(got.news[0].status, 'hecha');
  assert.ok(!fs.readFileSync(p.stateFile, 'utf8').includes('clave-de-prueba'), 'la clave no se guarda');
  assert.deepEqual((await p.sendTakes([], { yes: true })).sent, []);
});
test('un envío cortado queda dudoso y no se repite solo', async (t) => {
  const s = await fake(t, () => ({})); const p = set(t, { backend: 'fal', endpoint: 'casa/modelo', input: { prompt: '{prompt}' } }, { FAL_KEY: 'x', FAL_QUEUE_URL: 'http://127.0.0.1:9', FAL_REST_URL: s.url });
  p.mutate((x) => { for (const k in x.images) x.images[k].url = 'https://cdn.example/a.png'; });
  await assert.rejects(p.sendTakes([], { yes: true })); assert.equal(Object.values(p.state.takes)[0].status, 'dudosa'); assert.deepEqual((await p.sendTakes([], { yes: true })).sent, []);
});
test('replicate: predicción, espera y fallo con su motivo', async (t) => {
  let n = 0; const s = await fake(t, (r, me) => (r.method === 'POST' ? { id: 'p1', urls: { get: `${me}/p1`, cancel: `${me}/c` } } : n++ ? { status: 'failed', error: 'contenido no admitido' } : { status: 'processing' }));
  const p = set(t, { backend: 'replicate', endpoint: 'casa/modelo', input: { prompt: '{prompt}', image: '{start}' } }, { REPLICATE_API_TOKEN: 'x', REPLICATE_URL: s.url });
  await p.sendTakes([], { yes: true }); assert.equal(s.log[0].url, '/v1/models/casa/modelo/predictions'); assert.match(s.log[0].body.input.image, /^data:image\/png;base64,/);
  assert.equal((await p.poll()).open, 1); const r = await p.poll(); assert.equal(r.news[0].status, 'fallida'); assert.match(r.news[0].error, /contenido no admitido/);
});
test('comfyui: rellena el flujo propio, no pide permiso porque no cuesta y recoge el vídeo', async (t) => {
  const video = await clip(temp(t)), s = await fake(t, (r) => {
    if (r.url === '/upload/image') return { name: 'x.png', subfolder: '', type: 'input' }; if (r.url === '/prompt') return { prompt_id: 'c1', number: 1, node_errors: {} };
    if (r.url === '/history/c1') return { c1: { status: { status_str: 'success', completed: true, messages: [] }, outputs: { 9: { images: [{ filename: 'a.mp4', subfolder: 'video', type: 'output' }] } } } }; if (r.url.startsWith('/view?')) return video;
  });
  const p = set(t, { backend: 'comfy', workflow: 'flujo.json', fps: 16 }, { COMFYUI_URL: s.url });
  fs.writeFileSync(p.at('flujo.json'), JSON.stringify({ 1: { class_type: 'CLIPTextEncode', inputs: { text: '{prompt}' } }, 2: { class_type: 'LoadImage', inputs: { image: '{start}' } }, 3: { class_type: 'X', inputs: { length: '{frames}', clip: ['1', 0] } } }));
  assert.equal((await p.sendTakes()).sent.length, 1); const w = s.log.find((x) => x.url === '/prompt').body.prompt;
  assert.ok(w[1].inputs.text.length > 100); assert.equal(w[2].inputs.image, 'x.png'); assert.equal(typeof w[3].inputs.length, 'number'); assert.deepEqual(w[3].inputs.clip, ['1', 0]);
  assert.equal((await p.poll()).news[0].status, 'hecha'); assert.ok(s.log.some((x) => x.url === '/view?filename=a.mp4&subfolder=video&type=output'));
});
test('higgsfield: prepara lotes de 12 con identificadores y avisa de lo que falta', (t) => {
  const dir = path.join(temp(t), 'obra'), p = Project.create(dir, faro()), c = p.compile();
  const r = videoRequests(c.takes, p.state); assert.equal(r.tool, 'generate_video_batch'); assert.deepEqual(r.missing.sort(), ['hoja_apagon', 'hoja_luz']);
  p.setImage('hoja_apagon', { id: 'medio-1' }); p.setImage('hoja_luz', { id: 'medio-2' });
  const q = videoRequests(p.compile().takes, p.state); assert.deepEqual(q.missing, []); assert.deepEqual(q.requests[0].params.medias, [{ role: 'start_image', value: 'medio-1' }]); assert.equal(q.requests[0].params.prompt_mode, 'director'); assert.equal(q.requests[0].params.model, 'kling_4_5_preview');
});
test('un servidor caído no repite un POST; una consulta sí se reintenta', async (t) => {
  let n = 0; const s = await fake(t, () => (n++ < 1 ? { status: 503, body: { detail: 'lleno' } } : { ok: 1 }));
  await assert.rejects(request(`${s.url}/a`, { body: {} }, 'Prueba')); assert.equal(s.log.length, 1); n = 0; assert.equal((await (await request(`${s.url}/b`, {}, 'Prueba')).json()).ok, 1);
});
test('el guionista: tu Claude Code sin herramientas, o un servidor compatible', async (t) => {
  assert.equal(pickWriter({}), 'claude'); assert.equal(pickWriter({ ANTHROPIC_API_KEY: 'x' }), 'anthropic'); assert.equal(pickWriter({ ANIME_LLM_URL: 'http://x' }), 'compatible');
  const dir = temp(t), bin = path.join(dir, 'claude'), log = path.join(dir, 'log.json');
  fs.writeFileSync(bin, `#!/usr/bin/env node\nlet s='';process.stdin.on('data',d=>s+=d).on('end',()=>{require('fs').writeFileSync(${JSON.stringify(log)},JSON.stringify({args:process.argv.slice(2),s}));console.log(JSON.stringify({is_error:false,result:'Aquí está: {"title":"Sí"}'}))})`, { mode: 0o755 });
  if (process.platform !== 'win32') { assert.deepEqual(await writeJson({ system: 'S', messages: [{ role: 'user', content: 'hola "mundo"' }], env: { PATH: process.env.PATH, CLAUDE_BIN: bin } }), { title: 'Sí' }); const l = JSON.parse(fs.readFileSync(log)); assert.equal(l.args[l.args.indexOf('--tools') + 1], ''); assert.equal(l.s, 'hola "mundo"'); }
  const s = await fake(t, () => ({ choices: [{ message: { content: '```json\n{"title":"Local"}\n```' } }] }));
  assert.deepEqual(await writeJson({ system: 'S', messages: [{ role: 'user', content: 'x' }], schema: {}, env: { ANIME_LLM_URL: `${s.url}/v1`, ANIME_LLM_MODEL: 'qwen' } }), { title: 'Local' }); assert.equal(s.log[0].url, '/v1/chat/completions');
});
