// Un modelo de mentira, gratis y en local: respeta duración, cortes, hoja y sonido para ensayar el montaje entero.
import { ffmpeg } from '../media/ff.js';
import { values } from './plantilla.js';

export const id = 'simulado', key = null, paid = false;
const COLORS = ['0x3a4f63', '0xb0563f', '0x5f7a52', '0xc79a3b', '0x6d5a86', '0x2f6f73', '0xa8455f', '0x74695b'];
const dims = (aspect, short) => { const { width, height } = values({ aspect, resolution: `${short}p`, medias: [], shots: [], request: 1 }, {}, {}); return [width, height]; };

export async function renderTake(take, out) {
  const [w, h] = dims(take.aspect, 360), head = take.opening === 'sheet' ? 0.45 : 0, end = take.request;
  const bits = [...(head ? [{ from: 0, to: head, c: '0xb9b2a6', sheet: true }] : []), ...take.shots.map((s, i) => ({ from: Math.max(s.from, head), to: s.to, c: COLORS[(s.n + i + take.id.length) % COLORS.length], n: s.n }))];
  const args = [], g = [];
  bits.forEach((b, i) => {
    const d = (b.to - b.from).toFixed(3), size = Math.round(h * 0.3);
    args.push('-f', 'lavfi', '-t', d, '-i', `color=${b.c}:s=${w}x${h}:r=24`, '-f', 'lavfi', '-t', d, '-i', `color=${b.sheet ? '0x4a453e' : '0xf2ead9'}:s=${size}x${size}:r=24`);
    g.push(b.sheet ? `[${2 * i}:v][${2 * i + 1}:v]overlay=${Math.round(w * 0.06)}:${Math.round(h * 0.2)},drawbox=x=${Math.round(w * 0.4)}:y=0:w=${w}:h=${h}:color=0x8a9a8c:t=fill[v${i}]` : `[${2 * i}:v][${2 * i + 1}:v]overlay=x='(W-w)*(0.15+0.7*t/${d})':y=${Math.round(h * (0.2 + 0.12 * (b.n % 4)))},format=yuv420p[v${i}]`);
  });
  const n = bits.length;
  if (take.sound) args.push('-f', 'lavfi', '-t', String(end), '-i', `aevalsrc='0.12*sin(2*PI*(180+60*floor(t))*t)*exp(-3*mod(t\\,1))':s=48000`);
  await ffmpeg([...args, '-filter_complex', `${g.join(';')};${bits.map((_, i) => `[v${i}]`).join('')}concat=n=${n}:v=1[v]`, '-map', '[v]', ...(take.sound ? ['-map', `${2 * n}:a`, '-c:a', 'aac'] : []), '-c:v', 'libx264', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', '-t', String(end), out]);
  return out;
}
export async function renderPicture(p, out) {
  const [w, h] = dims(p.aspect, 540), c = COLORS[[...p.id].reduce((a, x) => a + x.charCodeAt(0), 0) % COLORS.length];
  await ffmpeg(['-f', 'lavfi', '-i', `color=${c}:s=${w}x${h}`, '-vf', `drawbox=x=iw*0.1:y=ih*0.15:w=iw*0.25:h=ih*0.7:color=0xf2ead9:t=fill,drawbox=x=iw*0.45:y=ih*0.3:w=iw*0.45:h=ih*0.5:color=0x20242b@0.5:t=fill`, '-frames:v', '1', out]);
  return out;
}
