// Las imágenes que hacen falta antes de rodar: diseños, hoja de referencia y fotogramas clave.
import { PALETTES } from './gramatica.js';
import { clip } from './dialects.js';

const tail = (s) => String(s || '').trim().replace(/[.\s]+$/, '');
const style = (scene) => {
  const p = scene.palette && PALETTES[scene.palette];
  return `Drawn as ${scene.look.medium || 'hand-drawn 2D anime'}: ${tail(scene.look.look)}.${p ? ` Palette: ${p.en} (${p.colors.join(', ')}).` : ''}`;
};
const CLEAN = 'No text, letters, labels, arrows, frames or watermark.';

export function castPrompt(c, scene) {
  return `Character model sheet of one person on a plain warm grey background. Left to right at the same scale and on the same ground line: full body from the front, full body from the back, and a large close-up of the face. Neutral standing pose, arms relaxed, whole body inside the picture. ${c.name || 'The character'}: ${tail(c.look)}. The face, hair, clothes and colours are identical in every view. ${style(scene)} Even studio light, no cast shadow on the background. ${CLEAN}`;
}
export function placePrompt(p, scene) {
  return `Empty location for an animated film, full picture, nobody present: ${tail(p.look)}. Eye level, deep space with a clear foreground, middle and background, room for figures to move from the back towards the camera. ${scene.light ? `${tail(scene.light)}. ` : ''}${style(scene)} ${CLEAN}`;
}
export function propPrompt(p, scene) {
  return `One single object centred on a plain warm grey background, shown whole from a three-quarter angle: ${tail(p.look)}. ${style(scene)} ${CLEAN}`;
}
/** Una foto, un 3D o un cuadro se redibujan antes: si no, el vídeo arrastra su textura. */
export function redrawPrompt(e, scene, kind) {
  const what = { photo: 'photograph', '3d': '3D render', cartoon: 'cartoon', painting: 'painting' }[kind] || 'picture';
  return `Redraw the ${what} in image 1 as hand-drawn animation. Keep the same subject, proportions, hairstyle, clothing and colours${e.look ? ` (${tail(clip(e.look, 25))})` : ''}; replace every photographic or rendered texture with drawn line and flat paint. ${style(scene)} Plain warm grey background, whole figure visible. ${CLEAN}`;
}

/** La hoja que abre el vídeo: diseños a un lado y el lugar vacío al otro, en el formato del vídeo. */
export function sheetPrompt(scene, refs) {
  const [w, h] = scene.aspect.split(':').map(Number), tall = h > w;
  const at = (e) => { const i = refs.findIndex((r) => r.key === e.key); return i < 0 ? '' : ` (image ${i + 1})`; };
  const n = scene.cast.length;
  const rows = scene.cast.map((c, i) => `${tall ? 'Column' : 'Row'} ${i + 1}, ${c.name || 'character'}${at(c)}: full body front, full body back, face close-up.`).join(' ');
  const props = scene.props.length ? ` Below them, small: ${scene.props.map((p) => `${p.name || 'object'}${at(p)}`).join(', ')}.` : '';
  const layout = n || scene.props.length
    ? `${tall ? 'The top 40% of the height' : 'The left 40% of the width'} is a plain warm grey panel with the designs. ${rows}${props} ${tall ? 'The bottom 60%' : 'The right 60%'} is the empty location, edge to edge, nobody in it`
    : 'The whole picture is the empty location, nobody in it';
  return {
    prompt: `One production reference sheet for an animated film. ${layout}${scene.place ? `${at(scene.place)}: ${tail(scene.place.look)}` : ''}. All figures share one scale and one ground line, in a neutral pose, copied exactly from their reference images: same face, hair, clothes and colours. ${scene.light ? `Location light: ${tail(scene.light)}. ` : ''}${style(scene)} The two areas touch with a straight clean edge. ${CLEAN}`,
    map: n ? `${scene.cast.map((c) => c.name).join(' and ')} in front, back and face views on the ${tall ? 'top' : 'left'}, the empty place on the ${tall ? 'bottom' : 'right'}` : '',
  };
}

/** El primer instante de un plano: el gesto ya está cargado, pero aún no ha ocurrido. */
export function seenIn(shot, list) {
  const text = `${shot.size} ${shot.action} ${shot.lines.map((l) => l.who).join(' ')}`.toUpperCase();
  return list.filter((c) => c.name && text.includes(c.name.toUpperCase()));
}
export function keyframePrompt(scene, shot, refs) {
  const at = (e) => { const i = refs.findIndex((r) => r.key === e.key); return i < 0 ? '' : ` (image ${i + 1})`; };
  const seen = seenIn(shot, scene.cast);
  return `One full-frame still from an animated film, the instant just before this action starts: ${tail(shot.action)}. Framing: ${shot.size.toLowerCase()}. ${seen.map((c) => `${c.name}${at(c)}: ${tail(c.look)}.`).join(' ')} ${scene.place ? `Location${at(scene.place)}: ${tail(scene.place.look)}.` : ''} ${scene.light} The pose already carries the tension of the movement, with nothing finished yet. Designs exactly as in the reference images. ${style(scene)} Single image, no panels. ${CLEAN}`.replace(/\s+/g, ' ');
}
