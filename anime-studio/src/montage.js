// De las tomas recibidas al plan de montaje: tramos útiles, voces, subtítulos y música.
import { speechSeconds } from './lint.js';

// En los modelos que reparten planos por segundos enteros, el tramo se ajusta al corte que de verdad se ve.
function snap(take, file) {
  const cuts = file.inspection?.cuts || [], len = Math.round((file.inspection?.duration || Infinity) * 1000);
  if (take.windows.length < 2) return take.windows.map(([a, b]) => [a, b > len && b - len <= 150 ? len : b]);
  const starts = take.windows.map(([a], i) => (i && cuts[i - 1]?.seen != null && Math.abs(cuts[i - 1].seen - cuts[i - 1].planned) <= 600 ? cuts[i - 1].seen : a));
  return take.windows.map(([a, b], i) => {
    const size = b - a, limit = starts[i + 1] ?? len;
    let from = starts[i], to = from + size;
    if (to > limit) { from = Math.max(i ? starts[i] : 0, from - (to - limit)); to = Math.min(limit, from + size); }
    return [from, to];
  });
}

export function editPlan(compiled, state, opt = {}) {
  const film = compiled.films.find((f) => f.id === (opt.episode || compiled.films[0].id));
  if (!film) throw new Error(`No existe el episodio «${opt.episode}»`);
  const parts = [], cues = [], subtitles = [], speech = [], missing = [], warn = [];
  let at = 0;
  for (const id of film.scenes) {
    const s = compiled.scenes.find((x) => x.id === id), join = film.joins.find((j) => j.to === id)?.kind === 'disolvencia' && parts.length ? 'dissolve' : 'cut';
    const start = at - (join === 'dissolve' ? 750 : 0);
    let first = true, t = start;
    for (const take of s.plan.takes) {
      const got = state.takes?.[take.id];
      if (!got?.file || !['hecha', 'aprobada'].includes(got.status)) { missing.push(take.id); continue; }
      for (const [a, b] of snap(take, got)) { parts.push({ id: take.id, file: got.file, in: a, out: b, join: first ? join : 'cut', mute: s.scene.silent }); first = false; t += b - a; }
    }
    const native = s.plan.audio.native;
    s.plan.audio.cues.forEach((c, i) => {
      const voice = state.voices?.[`${id}_${i + 1}`], from = start + c.at + 120, say = Math.min(c.to - c.at, speechSeconds(c.text, s.scene.language) * 1000);
      cues.push({ at: from, to: from + say });
      if (voice) { speech.push({ file: voice.file, at: from, gain: voice.gain }); if (native) warn.push(`${id}: la toma ya trae voz y además hay una doblada`); } else if (!native && !c.thought) warn.push(`${id}: falta la voz de ${c.who} («${c.text}»)`);
      const text = c.sub || (opt.original ? c.text : '');
      if (text) subtitles.push({ from, to: Math.min(start + c.to, from + Math.max(1100, say + 500)), text });
    });
    at = t;
  }
  return { episode: film.id, title: film.title, parts, cues, speech, subtitles, music: opt.music || null, burn: !!opt.burn, missing, warn, duration_ms: at };
}
