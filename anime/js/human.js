// El ciudadano: oficinista de camisa blanca y corbata roja. Todo se esculpe con funciones de distancia.
import { T, V, Geo, sd, segDist, TR, lerp, clamp, ss, hash, rng } from './core.js';
import { Rig, B, pose } from './rig.js';
const { ell, cone, box, u } = sd;
export const HD = { hip: .93, spine: 1.05, chest: 1.2, neck: 1.43, head: 1.52, neckz: 0, hs: 1.16, hdn: .03, clx: .04, shx: .175, shy: 1.405, ua: .27, fa: .25, hx: .088, hy: .9, th: .42, sh: .41, ank: .075, tie: [0, 1.392, .118], tieL: .125,
  bind: pose({ aL: [.72, -.66, .02], aR: [.72, -.66, .02], eL: [.1, -.1, -1], eR: [.1, -.1, -1], lL: [.04, 0, 0], lR: [.04, 0, 0] }) };
const C = { skin: 0xf6cfae, shirt: 0xf4f1ea, pants: 0x3a3f5c, shoe: 0x2a2230, hair: 0x23263f, tie: 0xd3202f, belt: 0x33222a, sole: 0x8a7466 };

export function buildHuman() {
  const rig = new Rig(HD), W = rig.bind, G = new Geo(), o = i => V().setFromMatrixPosition(W[i]).toArray();
  const seg = { [B.hips]: [[-.07, .9, 0], [.07, .9, 0]], [B.spine]: [[0, 1.0, 0], [0, 1.12, 0]], [B.chest]: [[-.09, 1.3, 0], [.09, 1.3, 0]], [B.uaL]: [o(6), o(7)], [B.faL]: [o(7), o(8)], [B.uaR]: [o(10), o(11)], [B.faR]: [o(11), o(12)], [B.thL]: [o(13), o(14)], [B.shL]: [o(14), o(15)], [B.thR]: [o(16), o(17)], [B.shR]: [o(17), o(18)] };
  const rad = { 0: .09, 1: .1, 2: .1 };
  const skin = (list, pw = 4) => p => { const r = list.map(b => [b, 1 / (Math.max(0, segDist(p, ...seg[b]) - (rad[b] || .04)) + .012) ** pw]).sort((a, b) => b[1] - a[1]).slice(0, 4), s = r.reduce((a, b) => a + b[1], 0); return r.map(q => [q[0], q[1] / s]); };
  const dirF = (a, b, k) => a.map((x, i) => lerp(x, b[i], k));
  // pliegues de tela
  const fold = (x, y, z) => { const d = Math.abs(x); return .0045 * Math.sin(38 * (y - d * .9) + 9 * z + Math.sin(d * 20) * 1.3) * ss(.02, .1, d) + .004 * Math.sin(52 * (y + x * .5) + 12 * z) * (1 - ss(.98, 1.1, y)); };
  const L6 = o(6), L7 = o(7), L8 = o(8), cuff = dirF(L7, L8, .22);
  const shirt = (x, y, z) => {
    let d = ell(x, y, z, [0, 1.275, .004], [.166, .19, .108]); d = u(d, ell(x, y, z, [0, 1.05, 0], [.142, .2, .1]), .09);
    d = u(d, cone(x, y, z, [-.02, .93, 0], [.02, .93, 0], .12, .12) + .0, .06); d = u(d, cone(x, y, z, [0, 1.40, -.005], [0, 1.45, -.002], .068, .058), .05);
    const ax = Math.abs(x); d = u(d, cone(ax, y, z, [.05, 1.4, -.004], [L6[0], L6[1] - .004, 0], .055, .062), .05);
    let s = cone(ax, y, z, L6, L7, .064, .056); s = u(s, cone(ax, y, z, L7, cuff, .056, .054), .02); d = u(d, s, .035);
    d = u(d, cone(ax, y, z, dirF(L7, L8, .16), dirF(L7, L8, .28), .058, .06), .006);
    const t = dirF(L7, L8, .3), n = [L8[0] - L7[0], L8[1] - L7[1]], q = ((ax - t[0]) * n[0] + (y - t[1]) * n[1]) / Math.hypot(...n);
    return Math.max(d + fold(x, y, z), .875 + .012 * Math.sin(x * 22) - y, q, y - 1.462);
  };
  G.sdf(shirt, [-.62, .84, -.17], [.62, 1.5, .17], .0135, { c: C.shirt, id: 1, skin: skin([0, 1, 2, 6, 7, 10, 11]), uv: p => [0, 0, ss(1.02, .88, p.y) * .5], kind: 3 });
  // tapeta, cuello
  G.sdf((x, y, z) => Math.max(Math.abs(shirt(x, y, z) - .001) - .004, Math.abs(x) - .013, -z, y - 1.4), [-.03, .87, .03], [.03, 1.42, .14], .007, { c: 0xffffff, id: 1.5, line: .5, skin: skin([0, 1, 2]) });
  G.sdf((x, y, z) => { const yy = y - 1.44 - z * -.35; const d = Math.hypot(x, (z + .004) * 1.02) - lerp(.066, .054, clamp((yy + .03) / .06)); return Math.max(Math.abs(d) - .0045, Math.abs(yy) - .03, z > 0 ? .02 * clamp((.03 - yy) / .06) - Math.abs(x) + .001 : -1); }, [-.1, 1.36, -.1], [.1, 1.52, .1], .0075, { c: 0xffffff, id: 3, bone: B.chest });
  for (const s of [1, -1]) G.plate([[.0, .0], [.03, -.062], [.07, -.018], [.05, .016]].map(p => [p[0] * s, p[1]]), .005, .002, { c: 0xffffff, id: 3.4 + s * .3, bone: B.chest }, TR(s * .003, 1.418, .092, -.5, s * .42, 0));
  // cuello y antebrazos
  G.sdf((x, y, z) => cone(x, y, z, [0, 1.38, -.006], [0, 1.57, -.006], .046, .041), [-.08, 1.34, -.08], [.08, 1.6, .08], .012, { c: C.skin, id: 4, skin: p => { const k = ss(1.42, 1.52, p[1]); return [[B.neck, 1 - k], [B.head, k]]; } });
  const fore = (x, y, z) => u(cone(Math.abs(x), y, z, dirF(L7, L8, .1), dirF(L7, L8, .55), .04, .036), cone(Math.abs(x), y, z, dirF(L7, L8, .5), dirF(L7, L8, 1.05), .036, .027), .02);
  G.sdf(fore, [-.62, .98, -.07], [.62, 1.3, .07], .011, { c: C.skin, id: 5, skin: p => [[p[0] > 0 ? B.faL : B.faR, 1]] });
  // pantalón
  const T0 = o(13), T1 = o(14), T2 = o(15);
  const pants = (x, y, z) => {
    const ax = Math.abs(x); let d = ell(x, y, z, [0, .925, -.004], [.138, .12, .1]); d = u(d, ell(ax, y, z, [.06, .87, -.03], [.075, .09, .085]), .05);
    let l = cone(ax, y, z, [T0[0], T0[1] - .02, 0], T1, .082, .06); l = u(l, cone(ax, y, z, T1, [T2[0], .06, -.004], .06, .061), .02); d = u(d, l, .03);
    return Math.max(d + .004 * Math.sin(48 * y + 16 * z + x * 20) * (ss(.62, .5, y) * ss(.38, .5, y) + ss(.2, .06, y) + ss(.78, .88, y) * .7), .045 - y, y - 1.0);
  };
  G.sdf(pants, [-.24, .02, -.15], [.24, 1.02, .15], .0135, { c: C.pants, id: 6, skin: skin([0, 13, 14, 16, 17], 5), kind: 3, idf: p => p.y < .8 ? (p.x > 0 ? 6 : 6.4) : 6.2 });
  G.sdf((x, y, z) => Math.max(Math.abs(pants(x, y, z) - .003) - .006, Math.abs(y - .965) - .016), [-.18, .93, -.13], [.18, 1.0, .13], .009, { c: C.belt, id: 7, bone: 0 });
  // zapatos
  for (const s of [1, -1]) {
    const x0 = s * T2[0], f = (x, y, z) => { x -= x0; let d = cone(x, y, z, [0, .075, -.02], [0, .055, .06], .046, .042); d = u(d, ell(x, y, z, [s * .004, .038, .13], [.046, .036, .075]), .04); return Math.max(d, .006 - y); };
    G.sdf(f, [x0 - .09, -.01, -.1], [x0 + .09, .15, .24], .01, { c: C.shoe, id: 8, spec: .5, bone: s > 0 ? B.ftL : B.ftR });
    G.sdf((x, y, z) => Math.max(f(x, Math.max(y, .03), z) - .004, Math.abs(y - .008) - .011), [x0 - .09, -.02, -.1], [x0 + .09, .04, .24], .01, { c: C.sole, id: 8.5, bone: s > 0 ? B.ftL : B.ftR });
  }
  // cabeza
  const head = (x, y, z) => {
    const ax = Math.abs(x);
    let d = ell(x, y, z, [0, 1.683, -.012], [.088, .094, .102]); d = u(d, ell(x, y, z, [0, 1.625, .018], [.072, .085, .076]), .05);
    d = u(d, cone(ax, y, z, [.0, 1.553, .06], [.05, 1.592, .012], .014, .022), .035); d = u(d, ell(ax, y, z, [.034, 1.607, .058], [.028, .026, .026]), .03);
    d = u(d, cone(x, y, z, [0, 1.632, .086], [0, 1.604, .101], .004, .0054), .016);
    return u(d, ell(ax, y, z, [.083, 1.632, -.008], [.011, .03, .019]), .008);
  };
  G.sdf(head, [-.12, 1.5, -.14], [.12, 1.8, .14], .0075, { c: C.skin, id: 10, bone: B.head, kind: 1, line: 1,
    uv: (p, n) => { const fr = ss(.0, .045, p.z) * ss(-.15, .15, n.z); const e = V(p.x / .8, (p.y - 1.63) * .8, p.z + .05).normalize(); const k = p.z > .03 && Math.abs(p.x) < .075 ? .88 : .3; const yy = p.y; n.lerp(e, k).normalize(); return [p.x, yy, fr]; } });
  // pelo: casquete y mechones
  const cap = (x, y, z) => { const d = ell(x, y, z, [0, 1.688, -.02], [.099, .104, .112]); const face = z > -.02 ? 1.7 + .03 * ss(.09, .03, z) - y : 1.6 - y; return Math.max(d, face * .7, 1.585 - y); };
  const hp = { c: C.hair, id: 20, kind: 4, bone: B.head, spec: 1 };
  G.sdf(cap, [-.13, 1.55, -.16], [.13, 1.82, .12], .011, hp);
  const r = rng(4), sp = (a, b, c, w, i) => { const nrm = V(a[0], a[1] - 1.66, a[2] + .01).normalize(); G.spike(a, b, c, w, .42, { ...hp, id: 20 + (i % 9) * .5 }, nrm.toArray()); };
  let i = 0;
  // flequillo: mechones marcados, raya a un lado
  for (const [x, tx, ty, w] of [[-.074, -.094, 1.632, .021], [-.05, -.07, 1.65, .024], [-.026, -.042, 1.642, .023], [-.004, -.012, 1.655, .022], [.016, .022, 1.636, .025], [.038, .056, 1.652, .023], [.06, .083, 1.64, .022], [.078, .096, 1.612, .019]]) sp([x * .75, 1.775 - Math.abs(x) * .25, .03], [x * 1.12, 1.768 - Math.abs(x) * .3, .128 - Math.abs(x) * .35], [tx, ty, .108 - Math.abs(tx) * .45], w, i++);
  // patillas y laterales
  for (const s of [1, -1]) for (const [y, z, ty, tz, w] of [[1.73, .035, 1.6, .045, .017], [1.735, .0, 1.592, .0, .024], [1.73, -.045, 1.585, -.055, .028], [1.72, -.085, 1.575, -.1, .028]]) sp([s * .06, y + .03, z], [s * .128, y - .01, z - .005], [s * .1, ty, tz], w, i++);
  // coronilla y nuca rebeldes
  const lock = (az, el, len, w, back, lift) => { const n = V(Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)), c0 = V(0, 1.69, -.02), down = V(0, -1, 0).addScaledVector(n, n.y), sw = down.multiplyScalar(.75).add(V(0, 0, -back)).normalize(); const A = c0.clone().addScaledVector(n, .08), Bb = c0.clone().addScaledVector(n, .122 + lift * .6).addScaledVector(sw, len * .35), Cc = c0.clone().addScaledVector(n, .112 + lift).addScaledVector(sw, len); G.spike(A.toArray(), Bb.toArray(), Cc.toArray(), w, .5, { ...hp, id: 20 + (i++ % 9) * .5 }, n.toArray()); };
  for (let k = 0; k < 11; k++) { const az = -2.75 + k * .55; lock(az + r(-.1, .1), .72 + r(-.08, .08), r(.085, .115), r(.03, .038), .35, r(.004, .03)); }
  for (let k = 0; k < 8; k++) lock(k * .785 + r(-.15, .15), 1.12, r(.085, .11), r(.03, .036), .6, r(.012, .034));
  for (let k = 0; k < 9; k++) lock(Math.PI + (k - 4) * .33, .15 + r(-.08, .05), r(.1, .13), .032, 0, r(.0, .014));
  lock(.5, 1.3, .1, .02, .9, .045); lock(-.6, 1.25, .1, .02, .5, .04);
  // corbata
  G.block(.02, .012, .034, .02, .032, .006, { c: C.tie, id: 30, bone: B.chest }, TR(0, 1.386, .112, -.28));
  for (let k = 0; k < 3; k++) { const y0 = HD.tie[1] - .008 - k * HD.tieL, w0 = [.026, .042, .058][k], w1 = [.042, .058, .066][k], d = .004, z = HD.tie[2];
    const pts = k < 2 ? [[-w0 / 2, .01], [w0 / 2, .01], [w1 / 2, -HD.tieL - .004], [-w1 / 2, -HD.tieL - .004]] : [[-w0 / 2, .01], [w0 / 2, .01], [w1 / 2, -.085], [0, -.122], [-w1 / 2, -.085]];
    G.plate(pts.reverse(), d, .001, { c: C.tie, id: 30.5, kind: 5, uv: p => [p.x, p.y, 0], skin: p => { const f = clamp((y0 + .02 - p[1]) / .04); return k ? [[B.t0 + k, .5 + .5 * f], [B.t0 + k - 1, .5 - .5 * f]] : [[B.t0, 1]]; } }, TR(0, y0, z)); }
  const body = G.build();
  // manos: dos dibujos intercambiables (puño y mano abierta)
  const hands = {};
  for (const [name, f] of Object.entries({
    fist: [(x, y, z) => u(box(x, y, z, [.004, -.042, 0], [.021, .036, .037], .014), cone(x, y, z, [0, .02, 0], [0, -.02, 0], .026, .027), .02),
      ...[0, 1, 2, 3].map(i => (x, y, z) => { const c = .0295 - i * .0195, r = [0, .003, .001, -.004][i]; return u(box(x, y, z, [.004, -.081 - r, c], [.023, .0125, .0098], .008), box(x, y, z, [-.022, -.066 - r, c], [.0115, .023, .0096], .008), .006); }),
      (x, y, z) => u(cone(x, y, z, [.006, -.03, .036], [-.022, -.05, .042], .0125, .0115), cone(x, y, z, [-.022, -.05, .042], [-.037, -.064, .012], .0115, .0095), .006)],
    open: [(x, y, z) => { let d = box(x, y, z, [0, -.045, 0], [.014, .036, .034], .012); for (let i = 0; i < 4; i++) { const a = (i - 1.5) * -.17, l = [.062, .072, .068, .052][i], z0 = .026 - i * .0175; d = u(d, cone(x, y, z, [0, -.075, z0], [.006 + .008, -.075 - Math.cos(a) * l, z0 + Math.sin(-a) * l * -1], .0095, .007), .006); } d = u(d, cone(x, y, z, [.004, -.03, .03], [.012, -.07, .068], .012, .008), .012); return u(d, cone(x, y, z, [0, .02, 0], [0, -.02, 0], .025, .024), .02); }],
  })) {
    const a = new Geo(); f.forEach((q, i) => a.sdf(q, [-.06, -.17, -.07], [.06, .03, .09], .0055, { c: C.skin, id: i ? 40 + i : 5, bone: 0 }));
    for (const [s, b] of [['L', B.haL], ['R', B.haR]]) { const h = new Geo(), M = W[b].clone().multiply(new T.Matrix4().makeScale(s === 'L' ? -1 : 1, 1, 1)); let k = 0; h.raw(a.p, a.n, a.i, { c: C.skin, idf: () => a.m[4 * k++], bone: b }, M); hands[name + s] = h.build(); }
  }
  return { rig, body, hands };
}

// ---------- Rostro: dibujado a mano en un lienzo, con expresiones ----------
// e: {eye:0..1, iris:1, look:[x,y], brow:[alto,ángulo], m:'flat|grit|yell|oh|smile|pain', dmg:0..1, sweat, shut, white}
export function faceCanvas() {
  const c = document.createElement('canvas'); c.width = c.height = 1024; const g = c.getContext('2d'); let last = '';
  // lienzo: x∈[-.09,.09], y∈[1.53,1.71]
  const X = x => (x / .18 + .5) * 1024, Y = y => (1 - (y - 1.53) / .18) * 1024, S = 1024 / .18;
  const path = (pts, close) => { g.beginPath(); g.moveTo(X(pts[0][0]), Y(pts[0][1])); for (let i = 1; i < pts.length; i++) { const p = pts[i]; p.length === 4 ? g.quadraticCurveTo(X(p[0]), Y(p[1]), X(p[2]), Y(p[3])) : g.lineTo(X(p[0]), Y(p[1])); } if (close) g.closePath(); };
  const ink = '#2a1a2c';
  return { canvas: c, draw(e) {
    const key = JSON.stringify(e); if (key === last) return false; last = key;
    g.clearRect(0, 0, 1024, 1024); g.lineCap = g.lineJoin = 'round';
    const op = e.shut ? 0 : e.eye ?? .8, d = e.dmg || 0;
    if (d > .15) { g.globalAlpha = .5; g.fillStyle = '#c2566a'; g.beginPath(); g.ellipse(X(.047), Y(1.604), 62 * d + 24, 40 * d + 12, .2, 0, 7); g.fill(); if (d > .5) { g.fillStyle = '#7a4a86'; g.beginPath(); g.ellipse(X(-.038), Y(1.655), 74, 36, -.2, 0, 7); g.fill(); } g.globalAlpha = 1; }
    for (const s of [1, -1]) {
      const x0 = .0355 * s, y0 = 1.634, w = .0195, bad = d > .75 && s < 0 ? .45 : 1, h = .0135 * op * bad;
      if (op * bad < .12) { path([[x0 - w * s * .95, y0 - .002], [x0, y0 - .0085, x0 + w * s * 1.1, y0 - .001]]); g.lineWidth = 15; g.strokeStyle = ink; g.stroke(); path([[x0 + w * s * .7, y0 - .004], [x0 + w * s * 1.35, y0 - .007]]); g.lineWidth = 9; g.stroke(); }
      else {
        const inn = [x0 - w * s, y0 - .002], out = [x0 + w * s * 1.05, y0 + .0015], top = [x0 + .002 * s, y0 + h * 1.65], bot = [x0 + .003 * s, y0 - h * 1.1];
        path([inn, [...top, ...out], [...bot, ...inn]], true); g.fillStyle = e.white ? '#fff' : '#fbf8f4'; g.fill(); g.save(); g.clip();
        const L = e.look || [0, 0], ix = X(x0 + L[0] * .009 - .0015 * s), iy = Y(y0 + .0015 + L[1] * .006), k = e.iris ?? 1, R = .0092 * S * k;
        g.fillStyle = '#54283a'; g.beginPath(); g.ellipse(ix, iy, R, R * 1.25, 0, 0, 7); g.fill();
        const gr = g.createLinearGradient(0, iy - R, 0, iy + R * 1.2); gr.addColorStop(0, '#6b2f2c'); gr.addColorStop(.55, '#b8582f'); gr.addColorStop(1, '#ffb45c'); g.fillStyle = gr; g.beginPath(); g.ellipse(ix, iy, R * .82, R * 1.06, 0, 0, 7); g.fill();
        g.fillStyle = '#1d0f1e'; g.beginPath(); g.ellipse(ix, iy, R * .4, R * .55, 0, 0, 7); g.fill();
        g.fillStyle = 'rgba(70,40,80,.42)'; g.fillRect(X(x0 - .03), Y(y0 + h * 1.4), .06 * S, h * .75 * S);
        g.fillStyle = '#fff'; g.beginPath(); g.ellipse(ix - R * .36, iy - R * .5, R * .3, R * .34, 0, 0, 7); g.fill(); g.beginPath(); g.arc(ix + R * .4, iy + R * .55, R * .14, 0, 7); g.fill(); g.restore();
        // pestaña superior gruesa con remate
        path([[inn[0] - .001 * s, inn[1] - .001], [top[0], top[1] + .001, out[0] + .003 * s, out[1] - .001], [out[0] - .002 * s, out[1] + .004, out[0] - .004 * s, out[1] + .0025], [top[0], top[1] - .0035, inn[0], inn[1] + .0005]], true); g.fillStyle = ink; g.fill(); g.strokeStyle = ink; g.lineWidth = 7; g.stroke();
        path([[x0 - w * s * .3, y0 - h * .62 - .0015], [x0 + .004 * s, bot[1] + h * .3 - .001, x0 + w * s * .75, y0 - h * .4]]); g.lineWidth = 5; g.stroke();
        path([[x0 - w * s * .6, y0 + h * .95 + .004], [x0, top[1] - h * .55 + .0055, x0 + w * s * .9, y0 + h * .6 + .004]]); g.lineWidth = 4; g.globalAlpha = .55; g.stroke(); g.globalAlpha = 1;
      }
      const b = e.brow || [0, 0], by = 1.6585 + b[0] * .008, an = b[1] * .011;
      path([[x0 - w * s * 1.05, by - an], [x0 + .003 * s, by + .006 - an * .1, x0 + w * s * 1.35, by + an * .75], [x0 + .003 * s, by + .0005 - an * .1, x0 - w * s * 1.0, by - an - .0058]], true); g.fillStyle = '#262339'; g.fill(); g.strokeStyle = '#262339'; g.lineWidth = 4; g.stroke();
      if (b[1] > .7) { path([[.0045 * s, 1.653], [.0035 * s, 1.648, .0065 * s, 1.643]]); g.lineWidth = 5; g.strokeStyle = '#9a5a55'; g.stroke(); }
    }
    // nariz
    path([[.0035, 1.6], [.008, 1.5985, .0065, 1.6035]]); g.lineWidth = 6; g.strokeStyle = '#8c4a48'; g.stroke();
    // boca
    const m = e.m || 'flat', my = 1.5745; g.strokeStyle = ink; g.lineWidth = 7;
    if (m === 'flat') { path([[-.013, my], [0, my - .0018, .014, my + .0008]]); g.stroke(); path([[-.004, my - .0075], [0, my - .0085, .004, my - .0075]]); g.lineWidth = 4; g.strokeStyle = '#a05a55'; g.stroke(); }
    else if (m === 'smile') { path([[-.014, my - .001], [.004, my - .006, .017, my + .004]]); g.stroke(); }
    else if (m === 'pain') { path([[-.016, my - .003], [-.008, my + .004, 0, my], [.008, my - .005, .016, my + .001]]); g.lineWidth = 9; g.stroke(); }
    else if (m === 'grit') { path([[-.019, my + .005], [0, my + .003, .02, my + .007], [.021, my - .004, .014, my - .0065], [0, my - .009, -.014, my - .0065], [-.021, my - .002, -.019, my + .005]], true); g.fillStyle = '#fff'; g.fill(); g.stroke(); g.lineWidth = 4; path([[-.018, my - .0015], [0, my - .003, .019, my - .0005]]); g.stroke(); for (let i = -2; i < 3; i++) { path([[i * .0062, my + .004], [i * .006, my - .0075]]); g.lineWidth = 3; g.globalAlpha = .6; g.stroke(); g.globalAlpha = 1; } }
    else { const y = m === 'yell', w = y ? .021 : .0105, t = y ? .0125 : .007, bt = y ? .0215 : .012; path([[-w, my + t * .6], [0, my + t * 1.25, w, my + t * .6], [w * 1.05, my - bt, 0, my - bt], [-w * 1.05, my - bt, -w, my + t * .6]], true); g.fillStyle = '#5a1626'; g.fill(); g.save(); g.clip(); g.fillStyle = '#d8596a'; g.beginPath(); g.ellipse(X(0), Y(my - bt * .95), w * S * .75, bt * S * .5, 0, 0, 7); g.fill(); if (y) { g.fillStyle = '#fff'; g.fillRect(X(-w), Y(my + t * 1.2), 2 * w * S, .0052 * S); } g.restore(); g.stroke(); }
    // heridas y sudor
    if (d > .3) { g.strokeStyle = '#a3283a'; g.lineWidth = 7; path([[.052, 1.617], [.06, 1.607]]); g.stroke(); path([[.047, 1.612], [.056, 1.601]]); g.lineWidth = 5; g.stroke(); path([[-.02, my - .002], [-.0215, my - .012, -.0195, my - .017 - d * .004]]); g.lineWidth = 9; g.stroke(); }
    if (d > .6) { g.fillStyle = '#f3ead8'; g.strokeStyle = '#7a5a55'; g.lineWidth = 3; g.strokeStyle = '#a3283a'; g.lineWidth = 9; path([[-.03, 1.682], [-.036, 1.668, -.0345, 1.652], [-.036, 1.64, -.041, 1.625]]); g.stroke(); }
    if (e.sweat) for (const [x, y, k] of [[.066, 1.655, 1], [-.063, 1.63, .8], [.058, 1.585, .7]].slice(0, e.sweat)) { path([[x, y + .008 * k], [x + .006 * k, y - .003 * k, x, y - .0045 * k], [x - .006 * k, y - .003 * k, x, y + .008 * k]], true); g.fillStyle = 'rgba(225,244,255,.9)'; g.fill(); g.strokeStyle = '#5d7fa8'; g.lineWidth = 3.5; g.stroke(); }
    if (e.shade) { const gr = g.createLinearGradient(0, Y(1.71), 0, Y(1.6)); gr.addColorStop(0, 'rgba(40,28,78,.85)'); gr.addColorStop(.65, 'rgba(40,28,78,.6)'); gr.addColorStop(1, 'rgba(40,28,78,0)'); g.fillStyle = gr; g.globalAlpha = e.shade; g.fillRect(0, 0, 1024, Y(1.6)); g.globalAlpha = 1; }
    return true;
  } };
}
