// Rellena el cuerpo que espera cada servicio: «{prompt}» conserva el tipo; «{duration|texto}» lo pasa a texto; lo que falta se omite.
const text = (v) => (Array.isArray(v) ? v.map((x) => (x && typeof x === 'object' ? { ...x, duration: String(x.duration) } : String(x))) : String(v));

export function fill(tpl, vars) {
  if (typeof tpl === 'string') {
    const whole = tpl.match(/^\{(\w+)(\|texto)?\}$/);
    if (whole) { const v = vars[whole[1]]; return v == null ? undefined : whole[2] ? text(v) : v; }
    let gone = false;
    const s = tpl.replace(/\{(\w+)\}/g, (all, k) => { if (!(k in vars)) return all; if (vars[k] == null) gone = true; return vars[k] ?? ''; });
    return gone ? undefined : s;
  }
  if (Array.isArray(tpl)) return tpl.map((x) => fill(x, vars)).filter((x) => x !== undefined);
  if (tpl && typeof tpl === 'object') return Object.fromEntries(Object.entries(tpl).map(([k, v]) => [k, fill(v, vars)]).filter(([, v]) => v !== undefined));
  return tpl;
}

const SIZE = { '360p': 360, '480p': 480, '540p': 540, '580p': 580, '720p': 720, '768p': 768, '1080p': 1080, '1440p': 1440, '2k': 1440, '4k': 2160 };
/** Todo lo que una plantilla puede pedir de una toma. */
export function values(take, model, media) {
  const by = (role) => take.medias.filter((m) => m.role === role).map((m) => media[m.ref]);
  const [w, h] = (take.aspect || '16:9').split(':').map(Number), short = SIZE[String(take.resolution || '').toLowerCase()] || 720, even = (n) => Math.round(n / 16) * 16;
  return {
    prompt: take.prompt, prompt_solo: take.multi ? undefined : take.prompt, multi: take.multi || undefined, many: take.shots.length > 1, negative: take.negative,
    duration: take.request, frames: Math.round(take.request * (model.via?.fps || 16)) + 1, aspect: take.aspect, resolution: take.resolution || undefined, width: w >= h ? even((short * w) / h) : short, height: w >= h ? short : even((short * h) / w),
    sound: take.sound, seed: take.seed, start: by('start_image')[0], end: by('end_image')[0], refs: by('image_references').length ? by('image_references') : undefined, ref: by('image_references')[0],
  };
}
