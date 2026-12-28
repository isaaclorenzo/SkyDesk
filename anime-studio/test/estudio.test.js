import test, { describe } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { Project } from '../src/project.js';
import { createStudio } from '../src/server.js';
import { direct, toProject, fromProject, SCHEMA } from '../src/director.js';
import { catalog } from '../src/models.js';
import { probe } from '../src/media/ff.js';
import { srt } from '../src/media/edit.js';
import { faro, temp, png } from './ayuda.js';

const run = async (t, model, change = () => {}) => { const dir = path.join(temp(t), 'obra'), d = faro(); d.settings.model = model; change(d); Project.create(dir, d); const p = new Project(dir, { rehearsal: true }); for (let i = 0; i < 2; i++) await p.sendPictures(); for (let i = 0; i < 9 && (await p.sendTakes()).sent.length; i++); return p; };
// Casi todo el tiempo es de ffmpeg: van de tres en tres.
describe('ensayo sin gasto', { concurrency: 3 }, () => {
for (const model of ['kling_4_5_preview', 'veo3_1', 'minimax_hailuo']) test(`ensayo completo con ${model}: dura lo dirigido y suena a −16 LUFS`, async (t) => {
  const p = await run(t, model), c = p.compile(), s = p.state;
  assert.ok(c.takes.every((x) => x.status === 'hecha')); if (model.startsWith('kling')) for (const x of c.takes) assert.ok(Math.abs(s.takes[x.id].cut - 0.5) < 0.09, `la hoja se corta en ${s.takes[x.id].cut}`);
  const r = await p.edit(), i = await probe(r.file); assert.ok(Math.abs(i.duration - 21) < 0.06, `${i.duration} s`);
  if (model !== 'minimax_hailuo') assert.ok(Math.abs(r.loudness + 16) < 1, `${r.loudness} LUFS`); else assert.equal(r.warn.length, 3);
  assert.match(fs.readFileSync(r.subtitles, 'utf8'), /Quédate atrás/); assert.ok(fs.existsSync(r.contact)); assert.ok(!fs.existsSync(p.at('estado.json')), 'el ensayo no toca lo real');
});
test('una toma sin la hoja esperada se queda para revisar y se arregla a mano', async (t) => {
  const p = await run(t, 'wan2_6'), file = p.state.takes.apagon.raw, dir = path.join(temp(t), 'obra'); Project.create(dir, faro()); const q = new Project(dir);
  assert.equal((await q.receive('apagon', file)).status, 'revisar'); assert.equal((await q.clean('apagon', { at: 0.5 })).status, 'hecha'); assert.throws(() => q.plan().missing.length && q.take('nada')); await assert.rejects(q.edit(), /Faltan tomas/);
});
test('el estado sobrevive a un cierre y las versiones anteriores se conservan', async (t) => {
  const p = await run(t, 'kling_4_5_preview', (d) => { d.scenes.length = 1; }); p.redo('apagon'); await p.sendTakes();
  assert.equal(new Project(p.dir, { rehearsal: true }).state.takes.apagon.version, 2); assert.ok(fs.existsSync(path.join(p.out, 'Tomas/apagon/v1.mp4')));
});
});
test('los nombres de imagen no pueden salir de su carpeta', (t) => { const p = Project.create(path.join(temp(t), 'o'), faro()); fs.writeFileSync(p.at('a.png'), png); assert.throws(() => p.setImage('../fuera', { file: 'a.png' })); assert.throws(() => p.setImage('x', { url: 'http://sin-cifrar/a.png' })); });
test('los subtítulos usan el formato SRT', () => assert.match(srt([{ from: 1500, to: 3725, text: 'Hola' }]), /1\r?\n00:00:01,500 --> 00:00:03,725\r?\nHola/));

/** Lo que devolvería el guionista, en su formato de listas. */
const written = () => { const p = faro(), f = fromProject(p); return { ...f, brief: 'Una tormenta apaga el faro.', settings: { look: 'retro90', palette: 'nostalgia', tempo: 'auto', direction: 'auto', language: 'ja', aspect: '16:9' }, note: 'He elegido un faro.' }; };
test('el director corrige lo que marca el revisor y no pierde ajustes', async () => {
  const seen = [], broken = written(); broken.scenes = structuredClone(broken.scenes); broken.scenes[0].shots[1].size = 'BONITO';
  const r = await direct({ request: 'un faro en la tormenta', project: { settings: { model: 'veo3_1', resolution: '720p' } }, models: catalog(), write: async ({ messages, schema }) => { assert.equal(schema, SCHEMA); seen.push(messages.length); return messages.length === 1 ? broken : written(); } });
  assert.deepEqual(seen, [1, 3]); assert.equal(r.rounds, 2); assert.equal(r.project.settings.model, 'veo3_1'); assert.equal(r.project.settings.resolution, '720p'); assert.equal(r.project.scenes[0].exit.lampara, 'parada'); assert.equal(r.note, 'He elegido un faro.');
});
test('ida y vuelta: el proyecto pasa por el formato del guionista sin perder la dirección', () => {
  const a = faro(), b = toProject({ ...fromProject(a), settings: a.settings }, a); assert.deepEqual(b.cast, a.cast); assert.deepEqual(b.places, a.places); assert.deepEqual(b.scenes.map((s) => s.shots), a.scenes.map((s) => s.shots)); assert.match(b.scenes[0].light, /amber lamp/);
});
test('el estudio web: solo páginas propias, archivos dentro del proyecto y dirección en vivo', async (t) => {
  const root = temp(t), s = createStudio({ root, env: {}, write: async () => written() }); await new Promise((r) => s.listen(0, '127.0.0.1', r)); t.after(() => { s.closeAllConnections(); s.close(); });
  const B = `http://127.0.0.1:${s.address().port}`, post = (u, body, h = {}) => fetch(B + u, { method: 'POST', headers: { Origin: B, 'x-anime': '1', ...h }, body: typeof body === 'string' || Buffer.isBuffer(body) ? body : JSON.stringify(body) });
  assert.equal((await post('/api/proyectos', {}, { Origin: 'http://mala.example' })).status, 403); assert.equal((await fetch(`${B}/api/proyectos`, { method: 'POST', headers: { Origin: B }, body: '{}' })).status, 403);
  const { id } = await (await post('/api/proyectos', { title: 'Faro', look: 'film' })).json(); assert.equal(id, 'faro');
  assert.equal((await (await fetch(`${B}/api/proyectos/faro`)).json()).data.settings.look, 'film');
  const lines = (await (await post('/api/proyectos/faro/dirigir', { request: 'un faro' })).text()).trim().split('\n').map(JSON.parse); assert.ok(lines.at(-1).done, JSON.stringify(lines));
  const v = await (await fetch(`${B}/api/proyectos/faro?modelo=veo3_1`)).json(); assert.equal(v.compiled.takes.length, 4);
  assert.equal((await post('/api/proyectos/faro/imagen?nombre=diseno_nao&archivo=a.png', png)).status, 200); assert.equal((await post('/api/proyectos/faro/imagen?nombre=x&archivo=a.exe', png)).status, 400);
  assert.equal((await fetch(`${B}/api/proyectos/faro/archivo?ruta=Disenos/diseno_nao.png`)).headers.get('content-type'), 'image/png');
  fs.writeFileSync(path.join(root, 'secreto.txt'), 'no'); fs.symlinkSync(path.join(root, 'secreto.txt'), path.join(root, 'faro', 'enlace.txt'));
  for (const r of ['../secreto.txt', '/etc/passwd', 'enlace.txt']) assert.equal((await fetch(`${B}/api/proyectos/faro/archivo?ruta=${encodeURIComponent(r)}`)).status, 403, r);
  const part = await fetch(`${B}/api/proyectos/faro/archivo?ruta=proyecto.json`, { headers: { Range: 'bytes=0-3' } }); assert.equal(part.status, 206); assert.equal((await part.text()).length, 4);
  const web = await fetch(B); assert.match(web.headers.get('content-security-policy'), /default-src 'self'/); assert.equal((await fetch(`${B}/..%2fpackage.json`)).status, 403);
});
