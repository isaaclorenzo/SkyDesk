// La sala de montaje: une tomas por sus tramos útiles, mezcla voces y música, iguala el volumen y pone subtítulos.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { ffmpeg, probe } from './ff.js';

const s3 = (ms) => (ms / 1000).toFixed(3);
const DISSOLVE = 750; // 18 dibujos a 24
const stamp = (ms) => { const z = (n, w = 2) => String(Math.floor(n)).padStart(w, '0'); return `${z(ms / 3600000)}:${z((ms / 60000) % 60)}:${z((ms / 1000) % 60)},${z(ms % 1000, 3)}`; };
export const srt = (subs) => subs.map((s, i) => `${i + 1}\n${stamp(s.from)} --> ${stamp(s.to)}\n${s.text}\n`).join('\n');

/** Un tramo normalizado: mismo tamaño, mismos fotogramas y pista de sonido siempre presente. Se guarda para no repetirlo. */
async function segment(p, { width, height, fps }, cache) {
  const st = fs.statSync(p.file), info = await probe(p.file), len = p.out - p.in;
  if (p.in < 0 || len <= 0) throw new Error(`El tramo ${p.id || p.file} no es válido (${p.in}–${p.out} ms)`);
  if (p.out / 1000 > info.duration + 0.12) throw new Error(`«${p.id || path.basename(p.file)}» dura ${info.duration.toFixed(2)} s y el montaje pide hasta ${s3(p.out)}`);
  const key = crypto.createHash('sha1').update(JSON.stringify([p.file, st.size, st.mtimeMs, p.in, p.out, !!p.mute, width, height, fps])).digest('hex').slice(0, 20), out = path.join(cache, `${key}.mkv`);
  if (fs.existsSync(out)) return out;
  const sound = info.audio && !p.mute, frames = Math.round((len / 1000) * fps);
  const v = `[0:v]setpts=PTS-STARTPTS,scale=${width}:${height}:force_original_aspect_ratio=increase:flags=lanczos,crop=${width}:${height},setsar=1,fps=${fps},tpad=stop_mode=clone:stop_duration=1,format=yuv420p[v]`;
  // 8 ms de entrada y salida: sin ellos cada corte hace «clic».
  const a = `${sound ? '[0:a]' : '[1:a]'}asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:${s3(len)},afade=t=in:d=0.008,afade=t=out:st=${(len / 1000 - 0.008).toFixed(3)}:d=0.008[a]`;
  const tmp = `${out}.parte.mkv`;
  await ffmpeg(['-ss', s3(p.in), '-t', s3(len), '-i', p.file, ...(sound ? [] : ['-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo']), '-filter_complex', `${v};${a}`, '-map', '[v]', '-map', '[a]', '-frames:v', String(frames), '-c:v', 'libx264', '-crf', '14', '-preset', 'veryfast', '-c:a', 'pcm_s16le', '-t', s3(len), tmp]);
  fs.renameSync(tmp, out);
  return out;
}

/** Posición de cada tramo en la película: cada disolvencia monta un tramo sobre el anterior. */
export function timeline(parts) {
  let t = 0;
  return parts.map((p, i) => { if (i && p.join === 'dissolve') t -= DISSOLVE; const at = t; t += p.out - p.in; return { ...p, at, end: t }; });
}

/**
 * plan: { width, height, fps, parts: [{id,file,in,out,join,mute}], speech: [{file,at,gain}], cues: [{at,to}],
 *         music: {file,gain,from}, subtitles: [{from,to,text}], burn, loudness }
 */
export async function assemble(plan, out, work) {
  if (!plan.parts?.length) throw new Error('No hay ninguna toma que montar');
  fs.mkdirSync(work, { recursive: true });
  const canvas = { width: plan.width || 1920, height: plan.height || 1080, fps: plan.fps || 24 };
  const line = timeline(plan.parts), total = line.at(-1).end;
  const segs = [];
  for (const p of line) segs.push(await segment(p, canvas, work));

  // 1. Unión de imagen y sonido directo.
  const base = path.join(work, 'base.mkv');
  if (line.every((p, i) => !i || p.join !== 'dissolve')) {
    const list = path.join(work, 'lista.txt');
    fs.writeFileSync(list, segs.map((f) => `file '${path.resolve(f).replace(/\\/g, '/').replaceAll("'", "'\\''")}'`).join('\n'));
    await ffmpeg(['-f', 'concat', '-safe', '0', '-i', list, '-c', 'copy', base]);
  } else {
    const g = segs.map((_, i) => `[${i}:v]settb=AVTB,setpts=PTS-STARTPTS[v${i}];[${i}:a]asetpts=PTS-STARTPTS[a${i}]`);
    let v = 'v0', a = 'a0';
    for (let i = 1; i < segs.length; i++) {
      const p = line[i];
      if (p.join === 'dissolve') g.push(`[${v}][v${i}]xfade=transition=fade:duration=${s3(DISSOLVE)}:offset=${s3(p.at)},settb=AVTB[x${i}]`, `[${a}][a${i}]acrossfade=d=${s3(DISSOLVE)}:c1=tri:c2=tri[y${i}]`);
      else g.push(`[${v}][${a}][v${i}][a${i}]concat=n=2:v=1:a=1[x${i}t][y${i}]`, `[x${i}t]fps=${canvas.fps},settb=AVTB[x${i}]`);
      v = `x${i}`; a = `y${i}`;
    }
    await ffmpeg([...segs.flatMap((f) => ['-i', f]), '-filter_complex', g.join(';'), '-map', `[${v}]`, '-map', `[${a}]`, '-r', String(canvas.fps), '-c:v', 'libx264', '-crf', '14', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', '-c:a', 'pcm_s16le', base]);
  }

  // 2. Voces dobladas y música, que baja 12 dB mientras alguien habla.
  const speech = plan.speech || [], inputs = ['-i', base], g = ['[0:a]anull[m0]'], mix = ['[m0]'];
  const talk = [...(plan.cues || [])];
  for (const [i, x] of speech.entries()) {
    const d = await probeAudio(x.file);
    inputs.push('-i', x.file);
    g.push(`[${i + 1}:a]aresample=48000,aformat=channel_layouts=stereo,volume=${x.gain ?? 0}dB,adelay=${Math.round(x.at)}:all=1[s${i}]`);
    mix.push(`[s${i}]`);
    talk.push({ at: x.at, to: x.at + d * 1000 });
    if (x.at + d * 1000 > total) throw new Error(`La voz ${path.basename(x.file)} termina después de la película`);
  }
  if (plan.music?.file) {
    const n = speech.length + 1;
    inputs.push('-stream_loop', '-1', ...(plan.music.from ? ['-ss', s3(plan.music.from)] : []), '-i', plan.music.file);
    const duck = talk.length ? `*(1-0.75*min(1,${talk.map((c) => `clip(min((t-${s3(c.at - 250)})/0.25,(${s3(c.to + 350)}-t)/0.35),0,1)`).join('+')}))` : '';
    g.push(`[${n}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:${s3(total)},asetpts=PTS-STARTPTS,volume=${plan.music.gain ?? -14}dB,volume='1${duck}':eval=frame,afade=t=in:d=0.6,afade=t=out:st=${s3(Math.max(0, total - 1500))}:d=1.5[mu]`);
    mix.push('[mu]');
  }
  g.push(`${mix.join('')}amix=inputs=${mix.length}:normalize=0:duration=first[mix]`);
  const wav = path.join(work, 'mezcla.wav');
  await ffmpeg([...inputs, '-filter_complex', g.join(';'), '-map', '[mix]', '-t', s3(total), '-c:a', 'pcm_s24le', wav]);

  // 3. Volumen final en dos pasadas: −16 LUFS y nunca por encima de −1 dBTP.
  const I = plan.loudness ?? -16, m = await loudness(wav, I);
  const norm = m ? `loudnorm=I=${I}:TP=-1:LRA=11:measured_I=${m.input_i}:measured_TP=${m.input_tp}:measured_LRA=${m.input_lra}:measured_thresh=${m.input_thresh}:offset=${m.target_offset}:linear=true,aresample=48000` : 'anull';
  const subs = plan.subtitles || [], file = path.resolve(out).replace(/\.mp4$/i, '') + '.srt';
  if (subs.length) fs.writeFileSync(file, srt(subs)); else fs.rmSync(file, { force: true });
  const soft = subs.length && !plan.burn;
  const burn = subs.length && plan.burn ? ['-vf', `subtitles='${file.replace(/\\/g, '/').replace(/([:'\[\],])/g, '\\$1')}':force_style='Fontsize=20,Outline=1.4,Shadow=0,MarginV=26'`] : [];
  await ffmpeg(['-i', base, '-i', wav, ...(soft ? ['-i', file] : []), '-map', '0:v', '-map', '1:a', ...(soft ? ['-map', '2', '-c:s', 'mov_text', '-metadata:s:s:0', `language=${plan.subLanguage || 'spa'}`] : []), ...burn,
    '-af', norm, '-c:v', 'libx264', '-crf', '17', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-t', s3(total), out]);
  const end = await probe(out), loud = await loudness(out, I);
  return { file: out, duration_ms: Math.round(end.duration * 1000), planned_ms: total, loudness: loud ? +loud.input_i : null, peak: loud ? +loud.input_tp : null, subtitles: subs.length ? file : null, timeline: line.map(({ id, at, end: e, join }) => ({ id, at, end: e, join })) };
}

async function probeAudio(file) { const { duration, audio } = await probe(file); if (!audio) throw new Error(`${file} no tiene sonido`); return duration; }
async function loudness(file, I) {
  const { err } = await ffmpeg(['-i', file, '-vn', '-af', `loudnorm=I=${I}:TP=-1:LRA=11:print_format=json`, '-f', 'null', '-']);
  const j = JSON.parse(err.slice(err.lastIndexOf('{'), err.lastIndexOf('}') + 1));
  return Number.isFinite(+j.input_i) && +j.input_i > -70 ? j : null;
}
