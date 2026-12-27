// Cruce de barrio al atardecer: edificios, postes, cables, letreros, máquinas expendedoras.
import { T, V, Geo, TR, rng, hash, lerp } from './core.js';
const q = (o, k) => ({ line: .42, ...o, kind: k });
export const SIGNS = ['居酒屋', '電気', '喫茶店', '本', '薬', '質屋', 'カラオケ', '歯科', '銭湯', '中華そば', '不動産', '写真館', '寿司', '酒', '雷門通り', '止まれ'];
export function signAtlas() {
  const c = document.createElement('canvas'); c.width = c.height = 2048; const g = c.getContext('2d');
  const bg = ['#d8323a', '#f3ead2', '#2f4a8c', '#e9a93a', '#2a7a6d', '#f3ead2', '#c0396e', '#f7f4ee', '#3a68a8', '#d8323a', '#f3ead2', '#30304c', '#f0b440', '#7d2230', '#2c5a48', '#c62b34'];
  SIGNS.forEach((s, i) => { const x = i % 8 * 256, y = (i >> 3) * 1024; g.fillStyle = bg[i]; g.fillRect(x, y, 256, 1024); const dark = [1, 3, 5, 7, 10, 12].includes(i); g.strokeStyle = g.fillStyle = dark ? '#2b2038' : '#fff6e2'; g.lineWidth = 10; g.strokeRect(x + 16, y + 16, 224, 992); g.textAlign = 'center'; g.textBaseline = 'middle'; const n = s.length, h = Math.min(210, 940 / n); g.font = `${h * .92}px "Dela Gothic One","Reggae One",sans-serif`; [...s].forEach((ch, k) => { g.save(); g.translate(x + 128, y + 512 + (k - (n - 1) / 2) * h); if (ch === 'ー') g.rotate(Math.PI / 2); g.fillText(ch, 0, 0); g.restore(); }); });
  return c;
}
export function buildCity() {
  const G = new Geo(), r = rng(9); let id = 300; const nid = () => id = 300 + (id - 299) % 1200;
  const quad = (a, b, c, d, n, o, uv) => { G.raw([...a, ...b, ...c, ...d], [...n, ...n, ...n, ...n], [0, 1, 2, 0, 2, 3], { ...o, uv: (p, m, i) => uv[i] }); };
  const box = (x, y, z, w, h, d, c, e = {}) => G.block(w, d, w, d, h, .001, { c, id: nid(), line: .42, ...e }, TR(x, y, z, 0, e.ry || 0, 0));
  const sign = (x, y, z, w, h, k, ry, glow = .35) => { // letrero de dos caras
    const u0 = (k % 8) / 8, v0 = (k >> 3) / 2, c = Math.cos(ry), s = Math.sin(ry); box(x, y, z, w + .08, h + .08, .16, 0x4a4560, { ry });
    for (const f of [1, -1]) { const p = (a, b) => [x + (a * c * f) + s * f * .09, y + .04 + b, z - a * s * f + c * f * .09]; quad(p(-w / 2, 0), p(w / 2, 0), p(w / 2, h), p(-w / 2, h), [s * f, 0, c * f], { c: 0xffffff, id: id + .3, kind: 7, glow, line: .3 }, [[u0, v0 + .5, 0], [u0 + .125, v0 + .5, 0], [u0 + .125, v0, 0], [u0, v0, 0]]); } };
  const pal = [0xd9c3b0, 0xb9a6b4, 0xe3d2bd, 0x9d90ab, 0xc99f8e, 0xcbbfc4, 0x8f8aa6, 0xd6b18f];
  // un edificio con fachadas parametrizadas
  const bld = (x0, z0, x1, z1, h, style, col, sd) => {
    const o = { c: col, id: nid(), kind: 2, line: .42 };
    const F = [[[x0, z1], [x1, z1], [0, 0, 1]], [[x1, z1], [x1, z0], [1, 0, 0]], [[x1, z0], [x0, z0], [0, 0, -1]], [[x0, z0], [x0, z1], [-1, 0, 0]]];
    for (const [a, b, n] of F) { const L = Math.hypot(a[0] - b[0], a[1] - b[1]), k = style + sd * .01 + .002; id += .3; quad([a[0], 0, a[1]], [b[0], 0, b[1]], [b[0], h, b[1]], [a[0], h, a[1]], n, { ...o, id }, [[0, 0, k], [L, 0, k], [L, h, k], [0, h, k]]); }
    quad([x0, h, z1], [x1, h, z1], [x1, h, z0], [x0, h, z0], [0, 1, 0], { c: 0x8a7d92, id: nid() }, [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]);
    const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, w = x1 - x0, d = z1 - z0;
    for (const [a, b, c, e] of [[cx, z1 - .1, w, .2], [cx, z0 + .1, w, .2], [x0 + .1, cz, .2, d], [x1 - .1, cz, .2, d]]) box(a, h, b, c + .1, .7, e + .1, col);
    if (h > 9) { box(cx + r(-2, 2), h, cz + r(-2, 2), 3, 2.4, 3, 0xa79aab); if (r() < .6) { const tx = cx + r(-3, 3), tz = cz + r(-3, 3); G.cyl(.9, .9, 1.7, 12, { c: 0xc9b9b6, id: nid(), line: .4 }, TR(tx, h + 2.2, tz)); for (const [i, j] of [[.6, .6], [-.6, .6], [.6, -.6], [-.6, -.6]]) box(tx + i, h, tz + j, .1, 1.4, .1, 0x5c556c); } if (r() < .5) G.cyl(.04, .02, 5, 5, { c: 0x5c556c, id: nid(), line: .3 }, TR(cx, h + 4.4, cz)); }
  };
  // cuatro manzanas alrededor del cruce (calles de 12 m)
  const S = 8.2; let sd = 0;
  for (const sx of [1, -1]) for (const sz of [1, -1]) {
    let z = S; for (let i = 0; i < 9; i++) { const d = r(8, 13), w = r(9, 13), h = i === 0 ? [19, 13, 24, 16][sd % 4] : r(8, 27); const st = Math.floor(r(0, 3)); const a = [sx * S, sx * (S + w)].sort((p, k) => p - k), b = [sz * z, sz * (z + d - .4)].sort((p, k) => p - k); bld(a[0], b[0], a[1], b[1], h, st, pal[sd % 8], sd); 
      if (i < 6) { const k = Math.floor(r(0, 15)); sign(sx * (S - .55), r(3.6, 5), sz * (z + d * .3), .95, 3.8, k, 0); if (r() < .7) sign(sx * (S - .5), r(9, 10), sz * (z + d * .7), .85, 3.4, (k + 5) % 15, 0);
        const xs = sx * (S - .55); for (let j = 0; j < 3; j++) if (r() < .7) { const y = 3.6 + 3 * Math.floor(r(0, Math.max(1, h / 3 - 2))); box(xs + sx * .3, y, sz * (z + r(1, d - 1.5)), .35, .62, .9, 0xe6dfdc); }
        const aw = d * .55; G.block(1.3, aw, .1, aw, .55, .01, { c: [0xc8434a, 0x3f5b8e, 0xe0b04c, 0x3f7a6a][Math.floor(r(0, 4))], id: nid(), line: .5, kind: 8, uv: p => [p.z, p.y, 0] }, TR(sx * (S - .62), 2.75, sz * (z + d / 2)), [sx * .6, 0]); }
      z += d; sd++; }
    let x = S + r(12, 14); for (let i = 0; i < 6; i++) { const w = r(9, 14), d = r(9, 12), h = r(8, 26); const a = [sx * x, sx * (x + w - .4)].sort((p, k) => p - k), b = [sz * S, sz * (S + d)].sort((p, k) => p - k); bld(a[0], b[0], a[1], b[1], h, Math.floor(r(0, 3)), pal[(sd + 3) % 8], sd); if (i < 4) sign(sx * (x + w * .4), r(3.6, 6), sz * (S - .55), .95, 3.8, Math.floor(r(0, 15)), Math.PI / 2); x += w; sd++; }
  }
  // horizonte lejano de torres
  for (let i = 0; i < 90; i++) { const a = r(0, 6.283), R = r(150, 420), w = r(14, 34), h = r(20, 95) * (R > 260 ? 1.4 : .8); const x = Math.sin(a) * R, z = Math.cos(a) * R; if (Math.abs(x) < 34 && z > 0) continue; const c = 0x9a8fb0; const o = { c, id: 1600 + i % 100, line: .15, kind: 2 }; G.block(w, w, w, w, h, .01, { ...o, uv: p => [p.x + p.z, p.y, 1.5] }, TR(x, 0, z)); }
  // manzanas interiores (se ven desde el cielo)
  for (const sx of [1, -1]) for (const sz of [1, -1]) for (let i = 0; i < 13; i++) for (let j = 0; j < 13; j++) { const x = 32 + i * 17 + r(-1, 1), z = 32 + j * 17 + r(-1, 1); if (Math.hypot(x, z) > 235) continue; const h = r(5, 20) * (r() < .12 ? 1.8 : 1), w = r(10, 14), d = r(10, 14), c = [0xb09aa8, 0xc7a795, 0x8f86a6, 0xd3bca6, 0x7f86a8, 0xb5705f][Math.floor(r(0, 6))]; const o = { c, id: 1600 + (i * 13 + j) % 180, line: .3, kind: 2 }; G.block(w, d, w, d, h, .01, { ...o, uv: (p, n) => [Math.abs(n.x) > .5 ? p.z : p.x, Math.abs(n.y) > .5 ? -50 : p.y + 4, 1.03 + (i % 5) * .1 * .1] }, TR(sx * x, 0, sz * z)); if (r() < .5) box(sx * (x + r(-3, 3)), h, sz * (z + r(-3, 3)), 2.6, 1.8, 2.6, 0xa79aab); }
  // aceras
  for (const sx of [1, -1]) for (const sz of [1, -1]) { G.block(94, 94, 94, 94, .16, .01, { c: 0xb3a3ad, id: nid(), kind: 9, line: .5 }, TR(sx * (6 + 47), 0, sz * (6 + 47)));
    for (let i = 0; i < 9; i++) { if (sx > 0 && sz > 0 && (i === 1 || i === 2)) continue; const z = 9.5 + i * 3.4; for (const y of [.42, .74]) box(sx * 6.35, y, sz * z, .07, .12, 3, 0xe9e2e0, { line: .5 }); for (const k of [-1.3, 1.3]) box(sx * 6.35, .1, sz * (z + k), .1, .78, .1, 0xe9e2e0, { line: .5 }); } }
  // postes y cables
  const P = []; for (const sx of [1, -1]) for (let i = -4; i <= 4; i++) { if (!i) continue; const x = sx * 6.9, z = i * 17 + (sx > 0 ? -8 : 5); P.push([x, z, sx]); G.cyl(.17, .12, 10.5, 8, { c: 0x8f8496, id: nid(), line: .6 }, TR(x, 5.25, z)); for (const y of [8.6, 9.6]) box(x, y, z, 2.1, .12, .12, 0x6a6076, { line: .5 }); G.cyl(.3, .3, .85, 10, { c: 0xa79ba8, id: nid(), line: .5 }, TR(x + sx * -.42, 7.7, z)); for (let k = 0; k < 6; k++) G.cyl(.05, .05, .2, 6, { c: 0xe8e0e0, id: nid(), line: .2 }, TR(x + (k % 3 - 1) * .85, k < 3 ? 8.82 : 9.82, z)); }
  const wire = (a, b, sag, w = .022) => { const n = 12, c = new T.CatmullRomCurve3([...Array(n + 1)].map((_, i) => { const u = i / n; return V(lerp(a[0], b[0], u), lerp(a[1], b[1], u) - sag * 4 * u * (1 - u), lerp(a[2], b[2], u)); })); G.geo(new T.TubeGeometry(c, n, w, 4), { c: 0x2c2540, id: nid(), line: 0 }); };
  for (const s of [1, -1]) { const L = P.filter(p => p[2] === s).sort((a, b) => a[1] - b[1]); for (let i = 1; i < L.length; i++) for (let k = 0; k < 6; k++) { const o = (k % 3 - 1) * .85, y = k < 3 ? 8.92 : 9.92; wire([L[i - 1][0] + o, y, L[i - 1][1]], [L[i][0] + o, y, L[i][1]], .55 + k * .05); } }
  for (const [z, k] of [[-22, 0], [12, .6], [-39, .3], [29, .1]]) for (let j = 0; j < 3; j++) wire([6.9, 7.9 + j * .3 + k, z], [-6.9, 8.1 + j * .3, z + 10 - k * 3], .5 + j * .12);
  // semáforos
  for (const [x, z, s] of [[6.6, 6.8, -1], [-6.6, -6.8, 1]]) { G.cyl(.1, .09, 6.2, 8, { c: 0x8f8496, id: nid(), line: .6 }, TR(x, 3.1, z)); box(x + s * 1.8, 5.9, z, 3.6, .1, .1, 0x8f8496); box(x + s * 3, 5.62, z, 1.35, .45, .28, 0x3a3450, { line: .6 }); [0x3a8a78, 0x8a7a3a, 0xff4a3a].forEach((c, i) => { for (const f of [1, -1]) G.cyl(.15, .15, .06, 12, { c, id: nid(), line: .4, glow: i === 2 ? .9 : 0 }, TR(x + s * 3 + (i - 1) * .42, 5.84, z + f * .15, Math.PI / 2)); }); }
  // conos, buzón, cajas
  for (const [x, z] of [[7.2, -12], [7.5, -12.7], [-7.4, 9.4]]) { G.cyl(.2, .04, .65, 10, { c: 0xff6a35, id: nid(), line: .8 }, TR(x, .48, z)); G.cyl(.14, .1, .14, 10, { c: 0xfff4e6, id: nid(), line: .4 }, TR(x, .5, z)); }
  box(-7.2, .16, -9.6, .55, 1.25, .5, 0xd8323a, { line: .8 }); box(-7.2, 1.0, -9.34, .34, .05, .04, 0x2b2038);
  return { geo: G.build() };
}
// máquina expendedora (se rompe en el primer impacto)
export function buildVending(col = 0x3f7fc4) {
  const G = new Geo(), b = (x, y, z, w, h, d, c, e) => G.block(w, d, w, d, h, .03, { c, id: 60 + G.p.length % 37, line: .9, ...e }, TR(x, y, z));
  b(0, 0, 0, 1.05, 1.9, .7, col); b(0, .82, .33, .92, .95, .06, 0x25233a); for (let r = 0; r < 3; r++) for (let i = 0; i < 6; i++) b(-.36 + i * .145, .87 + r * .3, .36, .085, .2, .05, [0xff5d4d, 0xffd45c, 0x62c7ff, 0xf7f3ee, 0x7de08c, 0xff9b3d][(i + r * 2) % 6], { glow: .55, line: .4 }); b(-.12, .12, .34, .6, .26, .05, 0x1c1a2c); b(.36, .3, .34, .16, .42, .05, 0xe8e3e0); b(0, 1.78, .34, .92, .1, .05, 0xfff4e6, { glow: .8 });
  return G.build();
}
