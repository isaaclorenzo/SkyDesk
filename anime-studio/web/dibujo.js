// Dibujos propios: la miniatura de cada estilo con sus colores y la viñeta de cada plano según su encuadre.
const NS = 'http://www.w3.org/2000/svg';
let serial = 0;
const el = (tag, at = {}, ...kids) => { const n = document.createElementNS(NS, tag); for (const k in at) if (at[k] != null) n.setAttribute(k, at[k]); n.append(...kids.filter(Boolean)); return n; };
const lum = (h) => { const n = parseInt(h.slice(1), 16); return (0.3 * (n >> 16) + 0.59 * ((n >> 8) & 255) + 0.11 * (n & 255)) / 255; };
const mix = (a, b, t) => { const p = (h, s) => (parseInt(h.slice(1), 16) >> s) & 255; return `#${[16, 8, 0].map((s) => Math.round(p(a, s) + (p(b, s) - p(a, s)) * t).toString(16).padStart(2, '0')).join('')}`; };
const seed = (t) => { let h = 2166136261; for (const c of t) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return () => ((h = Math.imul(h ^ (h >>> 15), 2246822519) ^ (h >>> 13)) >>> 0) / 4294967296; };
/** Reparte los cinco colores por oficio: tinta, cielo, suelo, ropa y acento. */
function roles(colors) {
  const by = [...colors].sort((a, b) => lum(a) - lum(b)), sat = (h) => { const v = [16, 8, 0].map((s) => (parseInt(h.slice(1), 16) >> s) & 255); return Math.max(...v) - Math.min(...v); };
  const vivid = [...by.slice(1)].sort((a, b) => sat(b) - sat(a));
  return { ink: by[0], light: by.at(-1), sky: by[by.length - 2], ground: by[1], cloth: vivid[0], accent: vivid[1] || by[2], mid: by[2] || by[1] };
}
const TINT = { black: '#22222c', white: '#f1efe8', grey: '#8b8d94', gray: '#8b8d94', silver: '#b9bec8', red: '#c23a32', crimson: '#a3202e', orange: '#df7a2a', copper: '#b4633a', mustard: '#d3a02c', yellow: '#eac544', gold: '#d9ae45', blonde: '#e3c67c', brown: '#6d4a35', green: '#4d8b5b', olive: '#7a7c42', teal: '#2f7f82', blue: '#3f6ea8', navy: '#28385e', indigo: '#3d3f86', purple: '#6f4c97', violet: '#7a5cab', lilac: '#b39ad2', pink: '#e58fa9', cream: '#efe3c8', beige: '#d3bd99' };
/** Lee en la descripción el color del pelo y el de la ropa, para que el boceto se parezca a quien se ha descrito. */
function traits(look = '', c, i) {
  const list = look.toLowerCase().split(','), tint = (t) => { const m = t.match(new RegExp(`\\b(${Object.keys(TINT).join('|')})`)); return m && mix(TINT[m[1]], c.mid, 0.14); }, isHair = (t) => /hair|ponytail|braid|bob|bun|fringe|curls|mohawk/.test(t);
  const hair = list.find((t) => isHair(t) && tint(t)), wear = list.find((t) => !isHair(t) && !/eye|skin/.test(t) && tint(t));
  return { hair: /ponytail|braid|long/.test(look) ? 1 : i % 2 ? 2 : 0, tone: hair && tint(hair), cloth: (wear && tint(wear)) || [c.cloth, c.accent, c.mid][i % 3] };
}
const skin = (c) => mix(c.light, '#e9b48f', 0.55);

/** Una figura de animación limitada: masas planas y una sola sombra dura. (0,0) son los pies; mide 100. */
function figure(c, { hair = 0, tone, cloth, turn = 1, back = false, arm = 0 } = {}) {
  const g = el('g', { transform: `scale(${turn} 1)` }), s = skin(c), h = tone || [c.ink, mix(c.ink, c.accent, 0.45), mix(c.mid, c.ink, 0.35)][hair % 3], w = cloth || c.cloth, line = { stroke: c.ink, 'stroke-width': 1.3, 'stroke-linejoin': 'round' };
  g.append(
    el('path', { d: 'M-8-34-10-3l-3 3h10l3-29 3 29h10l-3-3-1-31z', fill: mix(c.ink, c.mid, 0.25), ...line }),
    el('path', { d: 'M-9-71C-17-64-19-44-18-29c9 5 27 5 36 0C19-44 17-64 9-71z', fill: w, ...line }),
    el('path', { d: 'M2-71c-1 14-6 30-15 43 10 3 23 2 31-1C19-44 17-64 9-71z', fill: mix(w, c.ink, 0.38) }),
    el('path', { d: 'M8-66c9 6 13 17 14 27l-6 2c-3-9-7-15-11-19z', fill: mix(w, c.ink, 0.12), transform: `rotate(${-arm} 9 -64)`, ...line }),
    el('path', { d: 'M-5-76h9l1 8c-4 4-8 4-11 0z', fill: mix(s, c.ink, 0.25) }),
  );
  if (back) g.append(el('path', { d: 'M-13-88c0-14 26-15 27 0 1 9-3 18-6 21l-5-4-4 5-4-5-4 3c-3-5-4-12-4-20z', fill: h, ...line }));
  else g.append(
    el('path', { d: 'M-11-90c0 9 3 15 11 19 8-4 11-10 11-19 0-13-22-13-22 0z', fill: s, ...line }),
    el('path', { d: 'M4-72c5-3 8-9 7-18l-4 1c0 7-1 12-6 18z', fill: mix(s, c.cloth, 0.35) }),
    el('path', { d: 'M-14-85c-3-17 11-22 18-19 9 1 13 9 10 21l-4-8-4 5-3-8-6 8-2-6-5 9z', fill: h, ...line }),
    el('path', { d: hair % 2 ? 'M11-94c10 4 12 18 7 28-1-8-4-14-9-17z' : 'M-13-86c-2 5-1 9 1 12l2-9z', fill: h, ...line }),
    el('path', { d: 'M-6.500-86.500l4-.6M3-87.100l4 .6', stroke: c.ink, 'stroke-width': 1.4, fill: 'none' }),
    el('ellipse', { cx: -4, cy: -83, rx: 1.5, ry: 2.3, fill: c.ink }), el('ellipse', { cx: 5, cy: -83, rx: 1.5, ry: 2.3, fill: c.ink }),
    el('path', { d: 'M-1-76.500h3', stroke: c.ink, 'stroke-width': 1 }),
  );
  return g;
}

/** Fondo en tres capas, con una luz y su trama según la técnica. */
function place(c, w, h, r, wide = 1) {
  const g = el('g'), y = h * 0.62, sx = w * (0.18 + r() * 0.64), n = 5 + Math.floor(r() * 3);
  g.append(el('rect', { width: w, height: h, fill: c.sky }), el('circle', { cx: sx, cy: h * (0.22 + r() * 0.2), r: h * (0.12 + r() * 0.12), fill: c.light }));
  let d = `M0 ${y}`;
  const city = r() > 0.5;
  for (let i = 0; i <= n; i++) { const x = (w / n) * i, k = y - h * (0.06 + r() * 0.24) * wide; d += city ? `V${k.toFixed(1)}h${(w / n).toFixed(1)}` : `Q${(x + w / n / 2).toFixed(1)} ${k.toFixed(1)} ${(x + w / n).toFixed(1)} ${(y - r() * h * 0.05).toFixed(1)}`; }
  g.append(el('path', { d: `${d}V${h}H0z`, fill: mix(c.mid, c.sky, 0.42) }), el('path', { d: `M0 ${h * 0.75}Q${w * 0.35} ${h * (0.6 + r() * 0.1)} ${w} ${h * 0.73}V${h}H0z`, fill: c.ground }), el('path', { d: `M${sx} ${h * 0.72}L${w * 1.05} ${h}H${w * 0.45}z`, fill: mix(c.ground, c.ink, 0.35) }));
  return g;
}
function texture(text, c, w, h) {
  const id = `t${++serial}`, p = (size, ...k) => [el('defs', {}, el('pattern', { id, width: size, height: size, patternUnits: 'userSpaceOnUse', patternTransform: 'rotate(38)' }, ...k)), el('rect', { width: w, height: h, fill: `url(#${id})` })];
  if (/hatch|pencil|engrav|etch|scratch/i.test(text)) return p(5, el('path', { d: 'M0 2.500h5', stroke: c.ink, 'stroke-width': 0.8, opacity: 0.45 }));
  if (/halftone|print|pop|comic|dot/i.test(text)) return p(6, el('circle', { cx: 3, cy: 3, r: 1.1, fill: c.ink, opacity: 0.4 }));
  if (/pixel|poly|geometric|flat|vector/i.test(text)) return [];
  if (/water|wash|gouache|paint/i.test(text)) return p(34, el('path', { d: 'M2 9q9-7 17 0t14 6-13 8-18-14z', fill: c.light, opacity: 0.12 }));
  if (/grain|film|paper|dust|vhs|noise/i.test(text)) return p(7, el('path', { d: 'M1 1h1M4 5h1.500', stroke: c.light, 'stroke-width': 1, opacity: 0.45 }));
  return [];
}
const canvas = (w, h, label) => el('svg', { viewBox: `0 0 ${w} ${h}`, role: 'img', 'aria-label': label, preserveAspectRatio: 'xMidYMid slice' });

export function miniatura(look, colors = look.colors) {
  const w = 160, h = 100, c = roles(colors), r = seed(look.id), s = canvas(w, h, look.name), text = `${look.medium || ''} ${look.look}`, k = 0.74 + r() * 0.5;
  const under = /water|wash|gouache|paint/i.test(text), tex = texture(text, c, w, h);
  s.append(place(c, w, h, r), ...(under ? tex : []));
  if (/chibi|round|cartoon/i.test(text)) s.append(el('g', { transform: `translate(${50 + r() * 60} 99) scale(1.05 .74)` }, figure(c, { hair: Math.floor(r() * 3), turn: r() > 0.5 ? 1 : -1 })));
  else s.append(el('g', { transform: `translate(${46 + r() * 66} ${94 + k * 14}) scale(${k})` }, figure(c, { hair: Math.floor(r() * 3), turn: r() > 0.5 ? 1 : -1, arm: r() * 70, back: r() > 0.86 })));
  if (!under) s.append(...tex);
  return s;
}

const RATIO = (a) => { const [x, y] = String(a || '16:9').split(':').map(Number); return x / y || 16 / 9; };
/** La viñeta: el mismo sitio visto desde donde pide el plano, con quien sale en él y la flecha de cámara. */
export function vineta(shot, { colors, aspect, cast = [], key = '' }) {
  const h = 100, w = Math.round(h * RATIO(aspect)), c = roles(colors), r = seed(key), s = canvas(w, h, `${shot.size}, ${shot.move}`), size = (shot.size || '').toUpperCase(), cx = w / 2;
  const seen = cast.map((p) => [`${shot.action}`.search(new RegExp(`\\b${p.name}\\b`)), p]).filter(([at]) => at >= 0).sort((a, b) => a[0] - b[0]).map(([, p]) => p), who = seen.length ? seen : /GEAR|HAND|WATER|DOOR|SKY/i.test(shot.action || '') ? [] : cast.slice(0, 1);
  const of = (i) => traits(who[i]?.look, c, Math.max(0, cast.indexOf(who[i])));
  const man = (i, x, y, k, o = {}) => el('g', { transform: `translate(${x} ${y}) scale(${k})` }, figure(c, { ...of(i), ...o }));
  const two = who.length > 1, g = el('g');
  const top = /TOP-DOWN|STEEP HIGH/.test(size), wide = /WIDE/.test(size), far = /EXTREME WIDE/.test(size);
  if (top) {
    g.append(el('rect', { width: w, height: h, fill: c.ground }), el('path', { d: `M${cx - 62} -4 ${cx + 62} -4 ${cx + 96} ${h + 4} ${cx - 96} ${h + 4}z`, fill: mix(c.ground, c.light, 0.3) }));
    for (let i = 0; i < 6; i++) g.append(el('path', { d: `M${cx - 62 + i * 25} 0L${cx - 96 + i * 38} ${h}`, stroke: c.ink, 'stroke-width': 0.6, opacity: 0.35 }));
    if (!seen.length) g.append(el('ellipse', { cx, cy: 50, rx: 40, ry: 24, fill: c.light, opacity: 0.55 }), el('path', { d: `M${cx - 14} 47h28l-6 10h-16z`, fill: c.ink }));
    seen.forEach((_, i, l) => { const x = cx + (l.length > 1 ? (i ? 27 : -25) : 3), y = 50 + (i ? -12 : 8); g.append(el('ellipse', { cx: x + 13, cy: y + 11, rx: 21, ry: 12, fill: c.ink, opacity: 0.35 }), el('ellipse', { cx: x, cy: y + 4, rx: 19, ry: 11, fill: of(i).cloth, stroke: c.ink, 'stroke-width': 1.3 }), el('circle', { cx: x, cy: y - 1, r: 9, fill: of(i).tone || c.ink })); });
  } else if (/EXTREME CLOSE/.test(size)) {
    g.append(el('rect', { width: w, height: h, fill: who.length ? skin(c) : c.mid }));
    if (who.length) g.append(el('path', { d: `M0 0H${w}V26Q${cx} 6 0 34z`, fill: c.ink }), el('path', { d: `M${cx - 44} 58q44-42 88 0-44 27-88 0z`, fill: c.light, stroke: c.ink, 'stroke-width': 3 }), el('circle', { cx, cy: 54, r: 17, fill: c.cloth }), el('circle', { cx, cy: 54, r: 8, fill: c.ink }), el('circle', { cx: cx + 7, cy: 47, r: 4.5, fill: '#fff' }));
    else { const t = Array.from({ length: 12 }, (_, i) => { const a = (i * Math.PI) / 6; return `${i ? 'L' : 'M'}${(cx + 46 * Math.cos(a - 0.14)).toFixed(1)} ${(56 + 46 * Math.sin(a - 0.14)).toFixed(1)}L${(cx + 46 * Math.cos(a + 0.14)).toFixed(1)} ${(56 + 46 * Math.sin(a + 0.14)).toFixed(1)}L${(cx + 35 * Math.cos(a + 0.22)).toFixed(1)} ${(56 + 35 * Math.sin(a + 0.22)).toFixed(1)}`; }).join(''); g.append(el('path', { d: `${t}z`, fill: c.accent, stroke: c.ink, 'stroke-width': 2 }), el('circle', { cx, cy: 56, r: 13, fill: c.ink }), el('path', { d: `M0 0H${w * 0.55}L0 ${h * 0.8}z`, fill: c.light, opacity: 0.35 })); }
  } else {
    g.append(place(c, w, h, r, wide ? 1.2 : 0.8));
    if (/FLOOR/.test(size)) { g.append(el('path', { d: `M0 78H${w}V${h}H0z`, fill: mix(c.ground, c.ink, 0.2) })); [0, 1].forEach((i) => g.append(el('path', { d: `M${cx - 58 + i * 62} -4h24l3 74 20 10v7h-46z`, fill: i ? c.accent : c.cloth, stroke: c.ink, 'stroke-width': 1.6 }))); }
    else if (/OVER-THE/.test(size)) g.append(man(0, cx + w * 0.16, 122, 0.98, { turn: -1 }), el('path', { d: `M-6 ${h + 4}V60Q8 44 24 42C16 14 60 6 62 34q0 12-6 19 22 8 26 51z`, fill: c.ink }));
    else if (/POV/.test(size)) g.append(who.length ? man(0, cx, 128, 0.95) : el('g'), el('path', { d: `M6 ${h + 2}Q24 66 46 70l10 12-20 22zM${w - 6} ${h + 2}q-18-36-40-32l-10 12 20 22z`, fill: skin(c), stroke: c.ink, 'stroke-width': 1.5 }));
    else if (/BODY/.test(size)) g.append(man(0, cx, 232, 2.1), el('path', { d: `M0 ${h}L18 84M${w} ${h}l-18-16M0 60l16 2M${w} 60l-16 2`, stroke: c.light, 'stroke-width': 2 }));
    else if (/FOREGROUND/.test(size)) g.append(man(0, cx + 8, 108, 0.8), el('path', { d: `M0 0H${w}V16H34Q26 60 30 ${h}H0zM${w - 20} 0h20v${h}h-12z`, fill: c.ink }));
    else if (/LOW ANGLE|LOW WIDE/.test(size)) { const k = /EXTREME/.test(size) ? 1.75 : wide ? 0.9 : 1.35; g.append(el('path', { d: `M0 0L${cx} -60 ${w} 0V9L${cx} -30 0 9z`, fill: c.mid }), el('g', { transform: `translate(${two ? cx - 24 : cx} ${h + (k - 0.7) * 34}) skewX(-3) scale(${k} ${k * 1.05})` }, figure(c, { ...of(0), arm: 30 }))); if (two) g.append(man(1, cx + 40, 112, k * 0.75, { turn: -1 })); }
    else if (far) g.append(man(0, cx - 10, 84, 0.2), two ? man(1, cx + 8, 85, 0.2, { turn: -1 }) : null);
    else if (wide || /HIGH ANGLE/.test(size)) g.append(man(0, cx - (two ? 30 : 0), 93, 0.56), two ? man(1, cx + 36, 81, 0.42, { turn: -1 }) : null);
    else if (/CLOSE/.test(size)) g.append(two && /TWO/.test(size) ? man(1, cx + 30, 232, 2, { turn: -1 }) : null, man(0, two && /TWO/.test(size) ? cx - 28 : cx, 266, 2.45));
    else g.append(two ? man(1, cx + 38, 142, 1.12, { turn: -1 }) : null, man(0, cx - (two ? 26 : 0), 152, 1.35));
  }
  if (/DUTCH/.test(size)) g.setAttribute('transform', `rotate(-9 ${cx} 50) translate(${-w * 0.11} -11) scale(1.22)`);
  s.append(g, flecha(shot.move, w, h));
  return s;
}
/** La cámara, como en un storyboard: marco que se cierra o se abre y flechas rojas de desplazamiento. */
function flecha(move = '', w, h) {
  const m = move.toUpperCase(), g = el('g', { fill: 'none', stroke: '#e23b30', 'stroke-width': 2.2, 'stroke-linecap': 'round', 'stroke-linejoin': 'round' }), arrow = (x1, y1, x2, y2) => { const a = Math.atan2(y2 - y1, x2 - x1), p = (d) => `${(x2 - 7 * Math.cos(a + d)).toFixed(1)} ${(y2 - 7 * Math.sin(a + d)).toFixed(1)}`; return el('path', { d: `M${x1} ${y1}L${x2} ${y2}M${p(0.6)}L${x2} ${y2}L${p(-0.6)}` }); };
  const corners = (out) => [[8, 8, 1, 1], [w - 8, 8, -1, 1], [8, h - 8, 1, -1], [w - 8, h - 8, -1, -1]].forEach(([x, y, i, j]) => g.append(out ? arrow(x + i * 15, y + j * 11, x, y) : arrow(x, y, x + i * 15, y + j * 11)));
  if (/PUSH-IN/.test(m)) corners(false); else if (/PULL-BACK/.test(m)) corners(true);
  else if (/PAN|TRACKING/.test(m)) g.append(arrow(w * 0.3, h - 9, w * 0.72, h - 9), /WHIP/.test(m) ? el('path', { d: `M${w * 0.2} ${h - 14}h14M${w * 0.16} ${h - 5}h16` }) : null || '');
  else if (/UP/.test(m)) g.append(arrow(w - 11, h * 0.75, w - 11, h * 0.25)); else if (/DOWN/.test(m)) g.append(arrow(w - 11, h * 0.25, w - 11, h * 0.75));
  else if (/ORBIT/.test(m)) g.append(el('path', { d: `M${w * 0.28} ${h - 14}Q${w / 2} ${h + 4} ${w * 0.7} ${h - 14}m-9 1 9-1-2 9` }));
  else if (/HANDHELD/.test(m)) g.append(el('path', { d: `M${w / 2 - 22} ${h - 9}l7-4 8 7 8-8 8 7 8-5` }));
  return g;
}
export function retrato(colors, i, name, look) { const c = roles(colors), s = canvas(160, 100, name); s.append(el('rect', { width: 160, height: 100, fill: mix(c.sky, c.light, 0.5) }), ...[[-46, false], [0, true], [46, false]].map(([x, back], j) => el('g', { transform: j === 2 ? 'translate(126 206) scale(1.9)' : `translate(${80 + x - 14} 95) scale(.82)` }, figure(c, { ...traits(look, c, i), back })))); return s; }
export function lugar(colors, key, name) { const s = canvas(160, 100, name); s.append(place(roles(colors), 160, 100, seed(key))); return s; }
export function objeto(colors, key, name) { const c = roles(colors), r = seed(key), s = canvas(160, 100, name), w = 34 + r() * 30; s.append(el('rect', { width: 160, height: 100, fill: mix(c.sky, c.light, 0.5) }), el('ellipse', { cx: 84, cy: 84, rx: w, ry: 7, fill: c.ink, opacity: 0.25 }), el('path', { d: `M${80 - w / 2} 82V${40 + r() * 14}Q80 ${14 + r() * 20} ${80 + w / 2} 42V82z`, fill: c.cloth, stroke: c.ink, 'stroke-width': 2 }), el('path', { d: `M${80 + w * 0.12} 82V32Q${80 + w / 2} 34 ${80 + w / 2} 42V82z`, fill: mix(c.cloth, c.ink, 0.35) }), el('circle', { cx: 74, cy: 56, r: 6, fill: c.accent, stroke: c.ink, 'stroke-width': 1.5 })); return s; }
