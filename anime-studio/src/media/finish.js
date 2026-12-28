// Limpiar una toma: quitar la hoja del principio, fijar los dibujos por segundo y comprobar lo que llegó.
import fs from 'node:fs';
import { ffmpeg, probe, cuts, tiny, diff } from './ff.js';

const X264 = ['-c:v', 'libx264', '-crf', '16', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-movflags', '+faststart'];

/** Segundo en que la hoja deja paso a la película; null si no se ve un corte claro. */
export async function sheetCut(file, limit = 2.2) {
  const found = await cuts(file, { to: limit });
  return found[0]?.at ?? null;
}

/**
 * opt: cutSheet  busca y quita la hoja · at  segundo exacto si ya se sabe · drawings  8, 12, 16 o 24 dibujos por segundo
 *      mute  sin sonido · still  ruta donde guardar el primer fotograma ya limpio
 */
export async function finish(file, out, opt = {}) {
  const info = await probe(file);
  if (!info.video) throw new Error(`${file} no contiene vídeo`);
  const warn = [];
  let from = opt.at ?? 0;
  if (opt.at == null && opt.cutSheet) {
    from = await sheetCut(file);
    if (from == null) { warn.push('No veo el corte de la hoja en los primeros 2 s: mírala y dime el segundo con --corte'); from = 0; }
  }
  const fps = Math.round(info.fps) || 24;
  const vf = [opt.drawings && opt.drawings < fps ? `fps=${opt.drawings},fps=${fps}` : null].filter(Boolean);
  await ffmpeg([...(from ? ['-ss', String(from)] : []), '-i', file, ...(vf.length ? ['-vf', vf.join(',')] : []), ...X264, ...(opt.mute || !info.audio ? ['-an'] : ['-c:a', 'aac', '-b:a', '256k']), out]);
  if (opt.still) await ffmpeg(['-i', out, '-frames:v', '1', '-q:v', '2', opt.still]);
  const end = await probe(out);
  // Algunos cortes llegan fundidos: el primer fotograma aún lleva restos de la hoja.
  if (from) { const [a, b] = await tiny(out, { to: 0.2 }); if (a && b && diff(a, b) > 6) warn.push('El primer fotograma cambia mucho respecto al segundo: puede quedar un resto de la hoja'); }
  return { file: out, cut: from, duration: end.duration, width: end.width, height: end.height, audio: end.audio, warn };
}

/** Compara lo recibido con lo pedido: duración, formato, sonido y cortes. */
export async function inspect(file, take, offset = 0) {
  const info = await probe(file), warn = [];
  const need = take.windows.at(-1)[1] / 1000;
  if (info.duration + 0.05 < need) warn.push(`Dura ${info.duration.toFixed(2)} s y el montaje necesita ${need.toFixed(2)}`);
  if (take.sound && !info.audio) warn.push('Se pidió con sonido y llega sin él');
  const [w, h] = take.aspect.split(':').map(Number);
  if (Math.abs(info.width / info.height / (w / h) - 1) > 0.03) warn.push(`Llega en ${info.width}×${info.height}, que no es ${take.aspect}`);
  const planned = take.shots.slice(1).map((s) => s.from - offset);
  const seen = (await cuts(file)).map((c) => c.at);
  if (planned.length !== seen.length) warn.push(`Se pidieron ${planned.length} cortes y se ven ${seen.length}`);
  const pairs = planned.map((p) => { const s = seen.reduce((a, x) => (Math.abs(x - p) < Math.abs(a - p) ? x : a), Infinity); return { planned: Math.round(p * 1000), seen: Number.isFinite(s) ? Math.round(s * 1000) : null }; });
  const off = pairs.filter((x) => x.seen == null || Math.abs(x.seen - x.planned) > 600).length;
  if (off && planned.length === seen.length) warn.push(`${off} corte${off > 1 ? 's caen' : ' cae'} a más de 0,6 s de lo previsto`);
  return { ...info, cuts: pairs, seen, warn };
}

/** El último fotograma útil de una toma, para continuarla sin corte. */
export async function lastFrame(file, out, atMs) {
  const info = await probe(file), t = Math.max(0, Math.min(atMs != null ? atMs / 1000 : Infinity, info.duration) - 1.5 / (info.fps || 24));
  await ffmpeg(['-ss', t.toFixed(3), '-i', file, '-frames:v', '1', '-q:v', '1', out]);
  if (!fs.existsSync(out)) throw new Error('No he podido leer el último fotograma');
  return out;
}
