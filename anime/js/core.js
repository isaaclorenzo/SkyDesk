// Utilidades: matemática, azar determinista, curvas de tiempo, malla por SDF y constructor de geometría.
import * as T from 'three';
export { T };
export const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z);
export const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
export const lerp = (a, b, t) => a + (b - a) * t;
export const ss = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
export const E = {
  l: x => x, i: x => x * x, o: x => 1 - (1 - x) ** 2, i3: x => x ** 3, o3: x => 1 - (1 - x) ** 3, i5: x => x ** 5, o5: x => 1 - (1 - x) ** 5,
  io: x => x * x * (3 - 2 * x), h: x => x < 1 ? 0 : 1, b: x => 1 + 2.7 * (x - 1) ** 3 + 1.7 * (x - 1) ** 2,
};
export const hash = n => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
export const rng = seed => { let i = seed * 101.3; return (a = 0, b = 1) => a + (b - a) * hash(i += 1.37); };
export const n1 = (t, s = 0) => { const i = Math.floor(t), f = t - i, u = f * f * (3 - 2 * f); return lerp(hash(i + s * 57.3), hash(i + 1 + s * 57.3), u) * 2 - 1; };
export const TAU = Math.PI * 2;
// clave a clave: K(t,[[t0,v],[t1,v,ease],...]) con v número o arreglo
export function K(t, ks) {
  if (t <= ks[0][0]) return ks[0][1];
  for (let i = 1; i < ks.length; i++) if (t < ks[i][0]) {
    const a = ks[i - 1], b = ks[i], u = (b[2] || E.io)((t - a[0]) / (b[0] - a[0]));
    return Array.isArray(a[1]) ? a[1].map((x, j) => lerp(x, b[1][j], u)) : lerp(a[1], b[1], u);
  }
  return ks[ks.length - 1][1];
}

// ---------- SDF ----------
export const sd = {
  ell: (x, y, z, c, r) => { const a = (x - c[0]) / r[0], b = (y - c[1]) / r[1], d = (z - c[2]) / r[2], k = Math.hypot(a, b, d), g = Math.hypot(a / r[0], b / r[1], d / r[2]); return k * (k - 1) / (g + 1e-6); },
  cone: (x, y, z, a, b, ra, rb) => { // cápsula de radio variable
    const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], px = x - a[0], py = y - a[1], pz = z - a[2];
    const h = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz));
    return Math.hypot(px - bx * h, py - by * h, pz - bz * h) - lerp(ra, rb, h);
  },
  box: (x, y, z, c, b, r) => { const a = Math.abs(x - c[0]) - b[0] + r, d = Math.abs(y - c[1]) - b[1] + r, e = Math.abs(z - c[2]) - b[2] + r; return Math.hypot(Math.max(a, 0), Math.max(d, 0), Math.max(e, 0)) + Math.min(Math.max(a, d, e), 0) - r; },
  u: (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; },
};
export function segDist(p, a, b) {
  const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], px = p[0] - a[0], py = p[1] - a[1], pz = p[2] - a[2];
  const h = clamp((px * bx + py * by + pz * bz) / (bx * bx + by * by + bz * bz + 1e-9));
  return Math.hypot(px - bx * h, py - by * h, pz - bz * h);
}
// Superficie por "surface nets" + proyección sobre el SDF: malla lisa y normales limpias.
export function mesh(f, lo, hi, c) {
  const n = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / c) + 1), [nx, ny, nz] = n, g = new Float32Array(nx * ny * nz);
  for (let k = 0, i = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let x = 0; x < nx; x++) g[i++] = f(lo[0] + x * c, lo[1] + j * c, lo[2] + k * c);
  const id = new Int32Array(nx * ny * nz).fill(-1), P = [], I = [], at = (x, y, z) => x + nx * (y + ny * z);
  const ed = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
  for (let z = 0; z < nz - 1; z++) for (let y = 0; y < ny - 1; y++) for (let x = 0; x < nx - 1; x++) {
    let m = 0; const v = [];
    for (let i = 0; i < 8; i++) { const q = g[at(x + (i & 1), y + (i >> 1 & 1), z + (i >> 2))]; v.push(q); if (q < 0) m++; }
    if (!m || m === 8) continue;
    let sx = 0, sy = 0, sz = 0, w = 0;
    for (const [a, b] of ed) if (v[a] < 0 !== v[b] < 0) { const t = v[a] / (v[a] - v[b]); sx += lerp(a & 1, b & 1, t); sy += lerp(a >> 1 & 1, b >> 1 & 1, t); sz += lerp(a >> 2, b >> 2, t); w++; }
    id[at(x, y, z)] = P.length / 3; P.push(lo[0] + (x + sx / w) * c, lo[1] + (y + sy / w) * c, lo[2] + (z + sz / w) * c);
  }
  for (let z = 1; z < nz - 1; z++) for (let y = 1; y < ny - 1; y++) for (let x = 1; x < nx - 1; x++) {
    const a = g[at(x, y, z)] < 0;
    const q = (b, i, j, k, l) => { if (a === b) return; a ? I.push(i, j, k, i, k, l) : I.push(i, k, j, i, l, k); };
    q(g[at(x + 1, y, z)] < 0, id[at(x, y - 1, z - 1)], id[at(x, y, z - 1)], id[at(x, y, z)], id[at(x, y - 1, z)]);
    q(g[at(x, y + 1, z)] < 0, id[at(x - 1, y, z - 1)], id[at(x - 1, y, z)], id[at(x, y, z)], id[at(x, y, z - 1)]);
    q(g[at(x, y, z + 1)] < 0, id[at(x - 1, y - 1, z)], id[at(x, y - 1, z)], id[at(x, y, z)], id[at(x - 1, y, z)]);
  }
  const N = new Float32Array(P.length), e = c * .35;
  for (let s = 0; s < 4; s++) for (let i = 0; i < P.length; i += 3) {
    const x = P[i], y = P[i + 1], z = P[i + 2];
    let a = f(x + e, y, z) - f(x - e, y, z), b = f(x, y + e, z) - f(x, y - e, z), d = f(x, y, z + e) - f(x, y, z - e);
    const L = Math.hypot(a, b, d) || 1; a /= L; b /= L; d /= L; N[i] = a; N[i + 1] = b; N[i + 2] = d;
    if (s < 3) { const q = clamp(f(x, y, z), -c * .5, c * .5) * .8; P[i] -= a * q; P[i + 1] -= b * q; P[i + 2] -= d * q; }
  }
  return { P, N, I };
}

// ---------- Constructor de geometría con todos los atributos del sombreador ----------
export const hex = h => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255];
export class Geo {
  constructor() { this.p = []; this.n = []; this.c = []; this.m = []; this.x = []; this.si = []; this.sw = []; this.i = []; }
  // o: {c:color, id, spec, glow, line, kind, uv(p,n)->[u,v,w], bone | skin(p)->[[i,w]..]}
  raw(P, N, I, o, M) {
    const b = this.p.length / 3, v = V(), w = V(), nm = M && new T.Matrix3().getNormalMatrix(M), c = hex(o.c ?? 0xffffff);
    for (let i = 0; i < P.length; i += 3) {
      v.set(P[i], P[i + 1], P[i + 2]); w.set(N[i], N[i + 1], N[i + 2]);
      if (M) { v.applyMatrix4(M); w.applyMatrix3(nm).normalize(); }
      this.p.push(v.x, v.y, v.z); this.n.push(w.x, w.y, w.z);
      const cc = o.cf ? o.cf(v, w) : c; this.c.push(cc[0], cc[1], cc[2]);
      this.m.push(o.idf ? o.idf(v, w) : o.id ?? 0, o.spec ?? 0, o.glow ?? 0, o.line ?? 1);
      const e = o.uv ? o.uv(v, w, i / 3) : [0, 0, 0]; this.x.push(o.kind ?? 0, e[0], e[1], e[2]);
      const s = o.skin ? o.skin([v.x, v.y, v.z]) : [[o.bone ?? 0, 1]];
      for (let k = 0; k < 4; k++) { this.si.push(s[k] ? s[k][0] : 0); this.sw.push(s[k] ? s[k][1] : 0); }
    }
    const flip = M && M.determinant() < 0;
    for (let i = 0; i < I.length; i += 3) flip ? this.i.push(I[i] + b, I[i + 2] + b, I[i + 1] + b) : this.i.push(I[i] + b, I[i + 1] + b, I[i + 2] + b);
    return this;
  }
  geo(g, o, M) { const n = g.attributes.position.count, I = g.index ? g.index.array : [...Array(n).keys()]; return this.raw(g.attributes.position.array, g.attributes.normal.array, I, o, M); }
  sdf(f, lo, hi, c, o, M) { const m = mesh(f, lo, hi, c); return this.raw(m.P, m.N, m.I, o, M); }
  // tronco octogonal de facetas planas: la pieza base del blindaje
  block(w0, d0, w1, d1, h, ch, o, M, sh = [0, 0]) {
    const ring = (w, d, y, sx, sz) => { const a = w / 2, b = d / 2, k = Math.min(ch, a * .9, b * .9); return [[a - k, b], [a, b - k], [a, -b + k], [a - k, -b], [-a + k, -b], [-a, -b + k], [-a, b - k], [-a + k, b]].map(q => [q[0] + sx, y, q[1] + sz]); };
    const e = Math.min(ch * .6, h * .2), R = [ring(w0 - e * 1.4, d0 - e * 1.4, 0, 0, 0), ring(w0, d0, e, 0, 0), ring(w1, d1, h - e, sh[0], sh[1]), ring(w1 - e * 1.4, d1 - e * 1.4, h, sh[0], sh[1])];
    const P = [], N = [], I = [], a = V(), b = V(), c = V();
    const face = q => { const s = P.length / 3; a.fromArray(q[0]); b.fromArray(q[1]).sub(a); c.fromArray(q[2]).sub(a); b.cross(c).normalize(); for (const p of q) { P.push(...p); N.push(b.x, b.y, b.z); } for (let i = 1; i < q.length - 1; i++) I.push(s, s + i, s + i + 1); };
    for (let r = 0; r < 3; r++) for (let i = 0; i < 8; i++) { const j = (i + 1) % 8; face([R[r][j], R[r][i], R[r + 1][i], R[r + 1][j]].reverse()); }
    face([...R[3]].reverse().reverse()); face([...R[0]].reverse());
    return this.raw(P, N, I, o, M);
  }
  cyl(r0, r1, h, seg, o, M) { const g = new T.CylinderGeometry(r1, r0, h, seg); return this.geo(g, o, M); }
  plate(pts, d, bev, o, M) { const s = new T.Shape(pts.map(p => new T.Vector2(p[0], p[1]))); const g = new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelSegments: 1, steps: 1 }); return this.geo(g, o, M); }
  // mechón: curva cuadrática con sección en rombo
  spike(a, b, c, w, th, o, nrm) {
    const P = [], N = [], I = [], S = 7, q = 6, t = V(), s = V(), u = V(), p = V(), A = V(...a), B = V(...b), C = V(...c), out = V(...nrm);
    for (let i = 0; i <= S; i++) {
      const k = i / S; p.copy(A).multiplyScalar((1 - k) ** 2).addScaledVector(B, 2 * k * (1 - k)).addScaledVector(C, k * k);
      t.copy(B).sub(A).multiplyScalar(1 - k).addScaledVector(V().copy(C).sub(B), k).normalize(); s.crossVectors(t, out).normalize(); u.crossVectors(s, t).normalize();
      const r = Math.max(.0004, (k < .3 ? lerp(.75, 1, k / .3) : 1 - ((k - .3) / .7) ** 1.35) * w);
      for (let j = 0; j < q; j++) { const g = j / q * TAU, x = Math.cos(g), y = Math.sin(g); P.push(p.x + s.x * x * r + u.x * y * r * th, p.y + s.y * x * r + u.y * y * r * th, p.z + s.z * x * r + u.z * y * r * th); const m = V(s.x * x + u.x * y, s.y * x + u.y * y, s.z * x + u.z * y).addScaledVector(out, .5).normalize(); N.push(m.x, m.y, m.z); }
    }
    for (let i = 0; i < S; i++) for (let j = 0; j < q; j++) { const k = (j + 1) % q, a = i * q + j, b = i * q + k, c = a + q, d = b + q; I.push(a, b, c, b, d, c); }
    return this.raw(P, N, I, { ...o, uv: (v, n, i) => [Math.floor(i / q) / S, 0, 0] });
  }
  build(smooth) {
    if (smooth) { // normal suavizada por posición: el "smear" estira la pieza sin abrir sus aristas
      const m = new Map(), k = i => Math.round(this.p[i] * 4e3) + ',' + Math.round(this.p[i + 1] * 4e3) + ',' + Math.round(this.p[i + 2] * 4e3) + ',' + this.m[i / 3 * 4]; for (let i = 0; i < this.p.length; i += 3) { const q = k(i), a = m.get(q) || [0, 0, 0]; a[0] += this.n[i]; a[1] += this.n[i + 1]; a[2] += this.n[i + 2]; m.set(q, a); }
      this.sn = []; for (let i = 0; i < this.p.length; i += 3) { const a = m.get(k(i)), L = Math.hypot(...a) || 1; this.sn.push(a[0] / L, a[1] / L, a[2] / L); }
    }
    const g = new T.BufferGeometry(), f = (n, a, k) => g.setAttribute(n, new T.BufferAttribute(new Float32Array(a), k));
    f('position', this.p, 3); f('normal', this.n, 3); f('aCol', this.c, 3); f('aMat', this.m, 4); f('aExt', this.x, 4); f('aSI', this.si, 4); f('aSW', this.sw, 4); f('aSN', this.sn || this.n, 3);
    g.setIndex(new T.BufferAttribute(new Uint32Array(this.i), 1)); return g;
  }
}
export const TR = (x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = sx, sz = sx) => new T.Matrix4().compose(V(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz, 'YXZ')), V(sx, sy, sz));
