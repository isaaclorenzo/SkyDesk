// Lo mínimo sobre ffmpeg: ejecutar, medir y leer fotogramas pequeños en gris.
import { spawn } from 'node:child_process';

const bin = (n) => process.env[n.toUpperCase()] || n;

export function run(cmd, args, { input, binary = false, signal } = {}) {
  return new Promise((ok, bad) => {
    const p = spawn(bin(cmd), args, { stdio: [input ? 'pipe' : 'ignore', 'pipe', 'pipe'], signal, windowsHide: true });
    const out = [], err = [];
    p.stdout.on('data', (d) => out.push(d));
    p.stderr.on('data', (d) => { err.push(d); if (err.length > 400) err.splice(0, 200); });
    p.on('error', (e) => bad(e.code === 'ENOENT' ? new Error(`Falta ${cmd}. Instálalo (https://ffmpeg.org) o indica su ruta en la variable ${cmd.toUpperCase()}`) : e));
    p.on('close', (code) => {
      const o = Buffer.concat(out), e = Buffer.concat(err).toString();
      if (code) bad(new Error(`${cmd} terminó con error: ${e.trim().split('\n').slice(-4).join(' · ')}`)); else ok({ out: binary ? o : o.toString(), err: e });
    });
    if (input) p.stdin.end(input);
  });
}
export const ffmpeg = (args, o) => run('ffmpeg', ['-hide_banner', '-nostdin', '-y', ...args], o);

export async function probe(file) {
  const { out } = await run('ffprobe', ['-v', 'error', '-show_streams', '-show_format', '-of', 'json', file]);
  const j = JSON.parse(out), v = j.streams.find((s) => s.codec_type === 'video'), a = j.streams.find((s) => s.codec_type === 'audio');
  const [n, d] = (v?.avg_frame_rate || '0/1').split('/').map(Number);
  return { duration: +(v?.duration || j.format.duration || 0), width: v?.width || 0, height: v?.height || 0, fps: d ? n / d : 0, video: !!v, audio: !!a, frames: +(v?.nb_frames || 0) };
}

/** Fotogramas de 48×27 en gris, para comparar sin gastar memoria. */
export async function tiny(file, { from = 0, to, fps } = {}) {
  const W = 48, H = 27;
  const { out } = await ffmpeg(['-ss', String(from), ...(to ? ['-t', String(to - from)] : []), '-i', file, '-an', '-vf', `${fps ? `fps=${fps},` : ''}scale=${W}:${H}:flags=area,format=gray`, '-f', 'rawvideo', '-'], { binary: true });
  const n = Math.floor(out.length / (W * H));
  return Array.from({ length: n }, (_, i) => out.subarray(i * W * H, (i + 1) * W * H));
}
export const diff = (a, b) => { let s = 0; for (let i = 0; i < a.length; i++) s += Math.abs(a[i] - b[i]); return s / a.length; };

/** Cortes de una toma: saltos entre fotogramas que destacan frente al movimiento de alrededor. */
export async function cuts(file, { from = 0, to, fps } = {}) {
  const info = await probe(file), rate = fps || Math.min(30, info.fps || 24);
  const f = await tiny(file, { from, to, fps: rate });
  const d = f.slice(1).map((x, i) => diff(f[i], x));
  const out = [];
  d.forEach((v, i) => {
    const near = [...d.slice(Math.max(0, i - 6), i), ...d.slice(i + 1, i + 7)].sort((a, b) => a - b), mid = near[Math.floor(near.length / 2)] || 0;
    if (v > 8 && v > mid * 3 + 4 && v >= Math.max(0, ...d.slice(Math.max(0, i - 3), i + 4))) out.push({ at: Math.round((from + (i + 1) / rate) * 1000) / 1000, force: Math.round(v * 10) / 10 });
  });
  return out;
}
