// GŌRAI-09: máquina de combate con armadura samurái y máscara de oni.
import { T, V, Geo, TR } from './core.js';
import { Rig, B, pose } from './rig.js';
export const RD = { hip: 1.56, spine: 1.74, chest: 2.0, neck: 2.62, head: 2.7, neckz: .08, clx: .2, shx: .7, shy: 2.5, ua: .62, fa: .74, hx: .27, hy: 1.5, th: .7, sh: .74, ank: .1, bind: pose({ aL: [.0, -1, 0], aR: [.0, -1, 0] }) };
const N = 0x3b4272, N2 = 0x2b3056, W = 0xe9e2d4, R = 0xd9303a, F = 0x4a4b5c, D = 0x24222f, G = 0xf0b23c, HOT = 0xff3b2a;

export function buildRobot() {
  const rig = new Rig(RD), S = new Geo(); let id = 100; const w = rig.bind;
  const add = (b, side = 0) => { const M = side ? w[b].clone().multiply(new T.Matrix4().makeScale(side, 1, 1)) : w[b]; const m = t => M.clone().multiply(t);
    const o = (c, e) => ({ c, id: id += .5, bone: b, spec: c === F || c === D ? .35 : .6, ...e });
    return {
      bl: (x, y, z, a, c, h, col, { rx = 0, ry = 0, rz = 0, ch = .05, sh, ...e } = {}) => S.block(a[0], a[1], c[0], c[1], h, ch, o(col, e), m(TR(x, y, z, rx, ry, rz)), sh),
      cy: (x, y, z, r0, r1, h, col, { rx = 0, ry = 0, rz = 0, n = 14, ...e } = {}) => S.cyl(r0, r1, h, n, o(col, e), m(TR(x, y, z, rx, ry, rz))),
      pl: (x, y, z, pts, d, col, { rx = 0, ry = 0, rz = 0, bev = .012, ...e } = {}) => S.plate(pts, d, bev, o(col, e), m(TR(x, y, z, rx, ry, rz))),
    }; };
  const hot = { kind: 6, glow: 1, spec: 0, line: .5 };
  // cadera
  let a = add(B.hips);
  a.bl(0, -.17, 0, [.34, .34], [.52, .42], .3, N2); a.bl(0, -.3, .06, [.16, .28], [.26, .36], .3, R, { rx: .05 }); a.cy(0, .15, 0, .2, .2, .12, F);
  for (const s of [1, -1]) { a = add(B.hips, s); a.pl(.1, .06, .2, [[0, 0], [.2, .02], [.22, -.26], [.12, -.36], [.0, -.3]], .05, W, { rx: -.12 }); a.bl(.36, -.2, 0, [.06, .3], [.12, .4], .34, N, { rz: .16 }); a.pl(.04, .06, -.24, [[0, 0], [.26, 0], [.24, -.3], [.03, -.36]], .05, N, { rx: .12 }); a.cy(.27, -.06, 0, .11, .11, .2, D, { rz: Math.PI / 2 }); }
  // columna y abdomen
  a = add(B.spine); for (let i = 0; i < 3; i++) a.bl(0, -.03 + i * .1, .01, [.34 + i * .03, .28], [.36 + i * .03, .3], .085, i % 2 ? F : D, { ch: .06 });
  for (const s of [1, -1]) add(B.spine, s).cy(.2, .1, .08, .035, .035, .34, G, { rz: -.25, spec: 1 });
  // torso
  a = add(B.chest);
  a.bl(0, .0, -.02, [.5, .42], [.98, .6], .46, N, { ch: .12 }); a.bl(0, .44, -.05, [.94, .56], [.56, .4], .16, N2, { ch: .1 });
  a.bl(0, .02, .2, [.22, .12], [.34, .22], .4, D, { ch: .05 }); a.cy(0, .25, .335, .125, .125, .06, G, { rx: Math.PI / 2, n: 8 }); a.cy(0, .25, .36, .09, .09, .05, HOT, { rx: Math.PI / 2, n: 20, ...hot, uv: () => [1, 0, 0] });
  a.bl(0, .1, -.42, [.5, .22], [.62, .28], .5, F);
  for (const s of [1, -1]) {
    a = add(B.chest, s);
    a.pl(.14, .12, .25, [[0, -.02], [.3, .1], [.38, .34], [.05, .36], [.0, .24]], .1, W, { ry: .28, rx: -.1 }); a.pl(.2, .0, .22, [[0, 0], [.2, .1], [.18, .13], [-.03, .05]], .08, R, { ry: .3 });
    for (let i = 0; i < 3; i++) a.bl(.34, .2 + i * .06, .335, [.17, .03], [.17, .03], .03, D, { ry: .3, ch: .01 });
    a.bl(.17, .54, .1, [.12, .2], [.07, .16], .14, R, { rz: -.3 });
    // propulsores
    a.bl(.24, .12, -.62, [.26, .24], [.3, .3], .46, N, { rx: .16 }); a.cy(.24, .02, -.65, .17, .1, .22, F, { rx: .2, n: 12 }); a.cy(.24, -.085, -.672, .12, .13, .02, 0xffb25a, { rx: .2, ...hot, uv: () => [2, 0, 0] });
    a.pl(.3, .5, -.6, [[0, 0], [.34, .32], [.3, .1], [.12, -.16]], .05, R, { ry: .5 });
    a.cy(.46, .5, 0, .16, .16, .34, D, { rz: Math.PI / 2 });
  }
  // cabeza: casco kabuto, visor y mempo
  a = add(B.neck); a.cy(0, .04, 0, .11, .1, .2, D);
  a = add(B.head); a.bl(0, .02, .0, [.24, .28], [.3, .36], .2, N2, { ch: .07 }); a.bl(0, .19, -.02, [.36, .42], [.16, .22], .15, N, { ch: .1 }); a.bl(0, .3, -.03, [.07, .3], [.04, .16], .08, R, { ch: .015 });
  a.bl(0, .115, .15, [.25, .07], [.27, .07], .06, D, { ch: .02 }); a.bl(0, .125, .162, [.21, .06], [.22, .06], .032, HOT, { ch: .012, ...hot, uv: () => [1, 0, 0] });
  a.bl(0, -.05, .13, [.1, .1], [.2, .14], .15, W, { ch: .04 }); for (const y of [-.01, .025, .06]) a.bl(0, y, .19, [.1, .025], [.12, .025], .014, D, { ch: .004 });
  a.pl(0, .22, .17, [[0, -.05], [.04, .03], [0, .09], [-.04, .03]], .03, G, { rx: -.25 });
  for (const s of [1, -1]) { a = add(B.head, s); a.pl(.13, .06, .05, [[0, 0], [.1, -.05], [.14, .1], [.06, .17], [0, .14]], .1, N, { ry: .7 }); for (let i = 0; i < 2; i++) a.bl(.15 + i * .035, -.02 - i * .06, -.08, [.05, .3], [.04, .26], .12, i ? R : N2, { rz: .5 + i * .15 });
    // cuernos de oni
    const g = [[0, 0, 0], [.14, .1, .03], [.17, .36, .06]]; S.spike([g[0][0], g[0][1], g[0][2]], g[1], g[2], .052, .9, { c: G, id: id += .5, bone: B.head, spec: 1 }, [0, .1, 1]); const cnt = 8 * 6, st = S.p.length - cnt * 3, M = w[B.head].clone().multiply(new T.Matrix4().makeScale(s, 1, 1)).multiply(TR(.1, .22, .12)); const nm = new T.Matrix3().getNormalMatrix(M), v = V(); for (let i = st; i < S.p.length; i += 3) { v.fromArray(S.p, i).applyMatrix4(M).toArray(S.p, i); v.fromArray(S.n, i).applyMatrix3(nm).normalize().toArray(S.n, i); } }
  for (const [s, k] of [[1, 0], [-1, 4]]) {
    // hombrera (sode) de láminas
    a = add(B.uaL + k, s); a.cy(0, 0, 0, .19, .19, .34, F, { rz: Math.PI / 2, n: 12 }); a.bl(.04, -.06, 0, [.5, .62], [.3, .4], .34, N, { rz: -.22, ch: .12 }); a.bl(.16, -.2, 0, [.36, .58], [.42, .62], .15, W, { rz: -.26, ch: .06 }); a.bl(.2, -.33, 0, [.3, .52], [.34, .56], .13, R, { rz: -.28, ch: .06 }); a.bl(.215, -.45, 0, [.24, .46], [.28, .5], .12, N, { rz: -.3, ch: .05 });
    a.pl(.1, .18, -.05, [[0, 0], [.18, -.02], [.3, .24], [.1, .12]], .08, G, { ry: 0 });
    a.bl(0, -.56, 0, [.2, .22], [.24, .26], .42, D); a.cy(.0, -.38, .13, .04, .04, .3, G, { spec: 1 });
    // antebrazo: guantelete-ariete
    a = add(B.faL + k, s); a.cy(0, 0, 0, .15, .15, .26, F, { rz: Math.PI / 2 }); a.bl(0, -.24, 0, [.3, .32], [.24, .26], .2, D); a.bl(0, -.7, 0, [.42, .44], [.34, .36], .5, N, { ch: .1 }); a.bl(.03, -.6, .0, [.46, .3], [.4, .24], .36, W, { ch: .05 }); a.bl(0, -.74, 0, [.46, .48], [.46, .48], .09, R, { ch: .1 });
    a.bl(.2, -.42, -.1, [.14, .2], [.1, .12], .56, F, { rz: .05 }); a.cy(.21, .17, -.1, .05, .07, .1, D); a.bl(0, -.5, .2, [.12, .06], [.12, .06], .22, HOT, { ch: .01, ...hot, uv: () => [3, 0, 0] }); a.bl(0, -.5, -.21, [.12, .06], [.12, .06], .22, HOT, { ch: .01, ...hot, uv: () => [3, 0, 0] });
    // puño
    a = add(B.haL + k, s); a.bl(0, -.16, 0, [.28, .36], [.26, .32], .16, F, { ch: .05 }); for (let i = 0; i < 4; i++) { const z = .135 - i * .09; a.bl(-.0, -.32, z, [.26, .08], [.27, .082], .17, N2, { ch: .02 }); a.bl(.02, -.35, z, [.16, .07], [.2, .078], .05, G, { ch: .015 }); a.bl(-.13, -.28, z, [.08, .075], [.08, .075], .16, D, { ch: .02 }); } a.bl(-.13, -.24, .19, [.1, .1], [.12, .12], .2, F, { rx: -.3, ch: .03 });
    // pierna
    const q = s > 0 ? 0 : 3; a = add(B.thL + q, s); a.cy(0, 0, 0, .15, .15, .3, F, { rz: Math.PI / 2 }); a.bl(0, -.6, 0, [.24, .28], [.32, .38], .56, N2, { ch: .07 }); a.bl(.04, -.52, .05, [.28, .3], [.34, .34], .42, W, { ch: .06 }); a.bl(.05, -.2, .06, [.33, .31], [.35, .33], .06, R, { ch: .05 });
    a = add(B.shL + q, s); a.cy(0, 0, 0, .14, .14, .32, F, { rz: Math.PI / 2 }); a.bl(0, -.12, .12, [.2, .14], [.16, .1], .28, R, { ch: .04, rx: -.1 }); a.pl(-.05, .12, .2, [[0, 0], [.1, 0], [.05, .16]], .05, G); a.bl(0, -.66, -.01, [.4, .46], [.26, .32], .56, N, { ch: .09 }); a.bl(0, -.62, .13, [.24, .22], [.18, .14], .46, W, { ch: .05 }); a.bl(.19, -.56, -.05, [.1, .3], [.06, .2], .36, N2); a.bl(0, -.6, -.23, [.18, .12], [.14, .1], .4, F); a.bl(0, -.69, 0, [.42, .48], [.42, .48], .06, R, { ch: .1 });
    a = add(B.ftL + q, s); a.cy(0, 0, 0, .1, .1, .26, D, { rz: Math.PI / 2 }); a.bl(0, -.1, .06, [.36, .62], [.24, .34], .17, N, { ch: .07, sh: [0, -.06] }); for (const x of [-.1, .1]) a.bl(x, -.1, .38, [.15, .22], [.12, .12], .11, W, { ch: .03, sh: [0, -.04] }); a.bl(0, -.1, -.26, [.2, .16], [.16, .12], .12, R, { ch: .03 });
  }
  // antebrazo suelto para la ráfaga de puños (imágenes residuales)
  const g = new Geo(), inv = w[B.faL].clone().invert(), mp = new Map(), nm = new T.Matrix3().getNormalMatrix(inv), v = V();
  for (let i = 0; i < S.i.length; i += 3) { const t = [S.i[i], S.i[i + 1], S.i[i + 2]], b = S.si[t[0] * 4]; if (b !== B.faL && b !== B.haL) continue;
    for (const q of t) { if (!mp.has(q)) { mp.set(q, g.p.length / 3); g.p.push(...v.fromArray(S.p, q * 3).applyMatrix4(inv).toArray()); g.n.push(...v.fromArray(S.n, q * 3).applyMatrix3(nm).toArray()); g.c.push(...S.c.slice(q * 3, q * 3 + 3)); g.m.push(...S.m.slice(q * 4, q * 4 + 4)); g.x.push(...S.x.slice(q * 4, q * 4 + 4)); g.si.push(0, 0, 0, 0); g.sw.push(1, 0, 0, 0); } g.i.push(mp.get(q)); } }
  return { rig, body: S.build(true), arm: g.build() };
}
