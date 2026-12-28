// Hoja de contactos: ver una toma entera de un vistazo, con el segundo de cada fotograma.
import { ffmpeg, probe } from './ff.js';

export async function contact(file, out, { every, cols, width = 320 } = {}) {
  const info = await probe(file), step = every || Math.max(0.25, info.duration / 24), n = Math.max(1, Math.ceil(info.duration / step - 1e-6)), c = cols || Math.min(6, Math.ceil(Math.sqrt(n * 1.4)));
  const draw = `drawtext=text='%{pts\\:hms}':x=8:y=h-th-8:fontsize=16:fontcolor=white:box=1:boxcolor=black@0.65:boxborderw=5`;
  // Se elige el primer fotograma de cada tramo y se rotula con su propio tiempo: el filtro fps rotulaba antes de hora.
  const vf = (label) => `select='gte(t,selected_n*${step})',scale=${width}:-2${label ? `,${draw}` : ''},tile=${c}x${Math.ceil(n / c)}:padding=6:margin=6:color=0x20242b`;
  // Sin fuentes instaladas drawtext falla: la hoja sale igual, sin números.
  try { await ffmpeg(['-i', file, '-frames:v', '1', '-vf', vf(true), '-fps_mode', 'passthrough', '-q:v', '3', out]); } catch { await ffmpeg(['-i', file, '-frames:v', '1', '-vf', vf(false), '-fps_mode', 'passthrough', '-q:v', '3', out]); }
  return { file: out, frames: n, every: step };
}
