// Esqueleto compartido: el mismo vocabulario de poses sirve para el ciudadano y para el robot.
import { T, V, clamp, lerp } from './core.js';
export const B = { hips: 0, spine: 1, chest: 2, neck: 3, head: 4, clL: 5, uaL: 6, faL: 7, haL: 8, clR: 9, uaR: 10, faR: 11, haR: 12, thL: 13, shL: 14, ftL: 15, thR: 16, shR: 17, ftR: 18, t0: 19, t1: 20, t2: 21 };
export const NB = 22;
const base = {
  h: [0, 0, 0], r: [0, 0, 0], s: [0, 0, 0], hd: [0, 0, 0], sh: [0, 0], // sh: hombros arriba (L,R)
  aL: [.25, -.93, .08], aR: [.25, -.93, .08], eL: [.25, -.1, -1], eR: [.25, -.1, -1], wL: [0, 0, 0], wR: [0, 0, 0],
  lL: [.05, 0, 0], lR: [.05, 0, 0], kL: [.15, 0, 1], kR: [.15, 0, 1], fL: [0, .15], fR: [0, .15], air: [0],
};
export const pose = (o = {}, from = base) => ({ ...from, ...o });
export const mirror = p => { const q = { ...p }; for (const k of ['a', 'e', 'w', 'l', 'k', 'f']) { q[k + 'L'] = p[k + 'R']; q[k + 'R'] = p[k + 'L']; } for (const k of ['r', 's', 'hd']) q[k] = [p[k][0], -p[k][1], -p[k][2]]; q.h = [-p.h[0], p.h[1], p.h[2]]; q.sh = [p.sh[1], p.sh[0]]; return q; };
export const mix = (a, b, u) => { if (u <= 0) return a; if (u >= 1 && u <= 1) return b; const q = {}; for (const k in a) q[k] = a[k].map((x, i) => lerp(x, b[k][i], u)); return q; };
export const seq = (t, ks) => { if (t <= ks[0][0]) return ks[0][1]; for (let i = 1; i < ks.length; i++) if (t < ks[i][0]) { const u = (t - ks[i - 1][0]) / (ks[i][0] - ks[i - 1][0]); return mix(ks[i - 1][1], ks[i][1], (ks[i][2] || (x => x * x * (3 - 2 * x)))(u)); } return ks[ks.length - 1][1]; };

const _m = new T.Matrix4(), _e = new T.Euler(0, 0, 0, 'YXZ');
const rot = r => new T.Matrix4().makeRotationFromEuler(_e.set(r[0], r[1], r[2], 'YXZ'));
const tr = (x, y, z) => new T.Matrix4().makeTranslation(x, y, z);
const mul = (...m) => m.reduce((a, b) => a.multiply(b), new T.Matrix4());
const org = m => V().setFromMatrixPosition(m);
// base con -Y a lo largo del hueso y Z hacia el frente
function limb(o, d, front) { const y = d.clone().negate(), z = front.clone().addScaledVector(y, -front.dot(y)); if (z.lengthSq() < 1e-6) z.set(0, 0, 1).addScaledVector(y, -y.z); z.normalize(); const x = V().crossVectors(y, z); return new T.Matrix4().makeBasis(x, y, z).setPosition(o); }
function ik(a, tgt, l0, l1, pole) {
  const d = tgt.clone().sub(a); let L = d.length(); const max = (l0 + l1) * .999; if (L > max) { L = max; } if (L < Math.abs(l0 - l1) + .02) L = Math.abs(l0 - l1) + .02; d.normalize();
  const c = clamp((l0 * l0 + L * L - l1 * l1) / (2 * l0 * L), -1, 1), s = Math.sqrt(1 - c * c), p = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  const mid = a.clone().addScaledVector(d, c * l0).addScaledVector(p, s * l0), end = a.clone().addScaledVector(d, L); return { mid, end, p };
}
// D: medidas. st:{p:[x,y,z], yaw, pose, sc}
export function solve(D, st, tie) {
  const P = st.pose, W = [], LEG = D.th + D.sh, ARM = D.ua + D.fa;
  const root = mul(tr(...st.p), rot([0, st.yaw || 0, 0]), new T.Matrix4().makeScale(st.sc || 1, st.sc || 1, st.sc || 1));
  const half = P.s.map(x => x * .5);
  W[0] = mul(root, tr(P.h[0] * LEG, D.hip + P.h[1] * LEG, P.h[2] * LEG), rot(P.r));
  W[1] = mul(W[0], tr(0, D.spine - D.hip, 0), rot(half));
  W[2] = mul(W[1], tr(0, D.chest - D.spine, 0), rot(half));
  W[3] = mul(W[2], tr(0, D.neck - D.chest, D.neckz || 0), rot(P.hd.map(x => x * .35)));
  W[4] = mul(W[3], tr(0, D.head - D.neck - (st.bind ? 0 : D.hdn || 0), 0), rot(P.hd.map(x => x * .65)));
  if (!st.bind && D.hs) W[4].scale(V(D.hs, D.hs, D.hs));
  const dir = (m, v) => V(...v).transformDirection(m), sc = st.sc || 1;
  for (const [s, k, i, j] of [[1, 'L', 5, 13], [-1, 'R', 9, 16]]) {
    const cl = mul(W[2], tr(s * D.clx, D.shy - D.chest, 0), rot([0, 0, s * P.sh[s > 0 ? 0 : 1]])); W[i] = cl;
    const S = org(mul(cl, tr(s * (D.shx - D.clx), 0, 0))), a = P['a' + k], e = P['e' + k];
    const tg = S.clone().add(V(s * a[0], a[1], a[2]).multiplyScalar(ARM * sc).applyMatrix4(_m.extractRotation(W[2])));
    const ht = st['hit' + k]; if (ht) tg.lerp(V(...ht), st['w' + k] ?? 1); // blanco en el mundo: el puño llega de verdad
    const r = ik(S, tg, D.ua * sc, D.fa * sc, dir(W[2], [s * e[0], e[1], e[2]])), fr = r.p.clone().negate();
    W[i + 1] = limb(S, r.mid.clone().sub(S).normalize(), fr); W[i + 2] = limb(r.mid, r.end.clone().sub(r.mid).normalize(), fr);
    const w = P['w' + k]; W[i + 3] = mul(W[i + 2], tr(0, -D.fa * sc, 0), rot([w[0], s * w[1], s * w[2]]));
    // piernas
    const Hj = org(mul(W[0], tr(s * D.hx, D.hy - D.hip, 0))), l = P['l' + k], kn = P['k' + k];
    const g = V(s * D.hx + s * l[0] * LEG, D.ank + l[1] * LEG, l[2] * LEG).applyMatrix4(root);
    const f = V(s * D.hx + s * l[0] * LEG, D.hy - D.hip + (l[1] - 1) * LEG, l[2] * LEG).applyMatrix4(W[0]);
    g.lerp(f, P.air[0]);
    const pm = dir(root, [s * kn[0], kn[1], kn[2]]).lerp(dir(W[0], [s * kn[0], kn[1], kn[2]]), P.air[0]);
    const q = ik(Hj, g, D.th * sc, D.sh * sc, pm);
    W[j] = limb(Hj, q.mid.clone().sub(Hj).normalize(), q.p); W[j + 1] = limb(q.mid, q.end.clone().sub(q.mid).normalize(), q.p);
    const F = P['f' + k], gr = mul(root, rot([F[0], s * F[1], 0])).setPosition(q.end), ar = mul(W[j + 1], rot([F[0], s * F[1], 0])).setPosition(q.end);
    if (P.air[0] < .5) W[j + 2] = gr; else W[j + 2] = ar;
    if (sc !== 1) for (const m of [i + 1, i + 2, j, j + 1]) W[m].scale(V(sc, sc, sc));
    if (sc !== 1 && P.air[0] < .5 === false) W[j + 2].scale(V(1, 1, 1));
  }
  // corbata: tres eslabones que siguen gravedad, viento e inercia
  if (tie) {
    let o = V(...D.tie).applyMatrix4(mul(W[2], tr(0, -D.chest, 0))), fr = dir(W[2], [0, 0, 1]);
    const down = dir(W[2], [0, -1, .12]);
    for (let i = 0; i < 3; i++) { const g = tie[i], d = V(g[0], g[1], g[2]).addScaledVector(down, i ? .35 : .9).normalize(); const into = d.dot(fr); if (into < .06) d.addScaledVector(fr, .06 - into).normalize(); W[19 + i] = limb(o, d, fr); o = o.clone().addScaledVector(d, D.tieL); }
  } else for (let i = 0; i < 3; i++) W[19 + i] = W[2].clone();
  return W;
}
export class Rig {
  constructor(D) { this.D = D; const W = solve(D, { bind: 1, p: [0, 0, 0], yaw: 0, pose: D.bind }, D.tie && [[0, -1, 0], [0, -1, 0], [0, -1, 0]]); this.bind = W; this.inv = W.map(m => m.clone().invert()); this.cur = new Float32Array(NB * 12); this.prev = new Float32Array(NB * 12); }
  write(W, out) { for (let i = 0; i < NB; i++) { const e = _m.multiplyMatrices(W[i], this.inv[i]).elements, o = i * 12; for (let r = 0; r < 3; r++) for (let c = 0; c < 4; c++) out[o + r * 4 + c] = e[c * 4 + r]; } }
}
